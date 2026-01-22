import 'dart:convert';
import 'dart:typed_data';
import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:elite_services_hub/models/transaction_model.dart';
import 'package:elite_services_hub/models/feedback.dart';
import 'package:elite_services_hub/models/service_model.dart';
import 'package:elite_services_hub/models/chat.dart';
import 'package:elite_services_hub/models/message.dart';
import 'package:flutter/material.dart';
import 'package:flutter/foundation.dart';

class FirestoreService {
  final FirebaseFirestore _firestore = FirebaseFirestore.instance;
  final FirebaseAuth _auth = FirebaseAuth.instance;
  
  String getCurrentUserId() => _auth.currentUser?.uid ?? '';
  
  /// Find Admin UID (Assuming admin@gmail.com or role 'Admin')
  Future<String?> getAdminUid() async {
    try {
      // Try by role first
      final query = await _firestore.collection('users').where('role', isEqualTo: 'Admin').limit(1).get();
      if (query.docs.isNotEmpty) return query.docs.first.id;
      
      // Try by email as fallback
      final queryEmail = await _firestore.collection('users').where('email', isEqualTo: 'admin@gmail.com').limit(1).get();
      if (queryEmail.docs.isNotEmpty) return queryEmail.docs.first.id;
      
      return null;
    } catch (e) {
      debugPrint("Error finding Admin UID: $e");
      return null;
    }
  }

  // --- COLLECTION NAMES ---
  static const String servicesCollection = 'Services';

  // --- SERVICE OPERATIONS ---

  /// Add a new service to Firestore with base64 image (NO Storage needed!)
  Future<void> addService(ServiceModel service, Uint8List? imageBytes) async {
    try {
      String? base64Image;

      // 1. Convert image to base64 if provided (stored in Firestore, no Storage!)
      if (imageBytes != null) {
        debugPrint("📤 Converting image to base64 for Firestore storage...");
        debugPrint("🖼️ Image size: ${imageBytes.lengthInBytes} bytes (${imageBytes.lengthInBytes / 1024} KB)");
        
        // Warning if image is large
        if (imageBytes.lengthInBytes > 500000) { // 500KB
          debugPrint("⚠️ WARNING: Image size over 500KB - may cause performance issues!");
        }
        
        // Convert to base64
        base64Image = base64Encode(imageBytes);
        debugPrint("✅ Image converted to base64 (${base64Image.length} characters)");
      }

      // 2. Generate Doc ID first to sync with service_id
      DocumentReference docRef = _firestore.collection(servicesCollection).doc();
      
      final Map<String, dynamic> data = service.toJson();
      data['service_id'] = docRef.id; // Sync ID
      data['image_base64'] = base64Image; // Store base64 image directly
      data['image_url'] = null; // No Storage URL needed
      data['provider_id'] = _auth.currentUser?.uid ?? service.providerId;
      data['created_date'] = FieldValue.serverTimestamp();

      debugPrint("💾 Saving service with base64 image to Firestore...");
      await docRef.set(data);
      debugPrint("✅ Service successfully uploaded to Firestore: ${docRef.id}");
    } catch (e, stackTrace) {
      debugPrint("❌ Error adding service: $e");
      debugPrint("📍 Stack trace: $stackTrace");
      debugPrint("🔍 Error type: ${e.runtimeType}");
      rethrow;
    }
  }

  /// Update an existing service in Firestore
  Future<void> updateService(ServiceModel service, Uint8List? imageBytes) async {
    try {
      final Map<String, dynamic> data = service.toJson();
      
      // 1. If new image provided, convert to base64
      if (imageBytes != null) {
        debugPrint("📤 Converting NEW image to base64 for update...");
        data['image_base64'] = base64Encode(imageBytes);
        data['image_url'] = null; // Ensure URL is cleared if we use base64
      } else {
        // If imageBytes is null, keep the existing image (don't overwrite image_base64/image_url)
        // Note: ServiceModel.toJson() might already have the existing values if they were in the model
      }

      data['updated_date'] = FieldValue.serverTimestamp();

      debugPrint("💾 Updating service ${service.id} in Firestore...");
      await _firestore.collection(servicesCollection).doc(service.id).update(data);
      debugPrint("✅ Service successfully updated: ${service.id}");
    } catch (e) {
      debugPrint("❌ Error updating service: $e");
      rethrow;
    }
  }

  /// Get services for a specific provider
  Stream<List<ServiceModel>> getProviderServices(String providerId) {
    return _firestore
        .collection(servicesCollection)
        .where('provider_id', isEqualTo: providerId)
        .snapshots()
        .map((snapshot) {
      return snapshot.docs.map((doc) {
        final data = doc.data();
        data['id'] = doc.id; // Ensure ID is mapped
        return ServiceModel.fromJson(data);
      }).toList();
    });
  }

  /// Get all active services
  Stream<List<ServiceModel>> getAllServices() {
    return _firestore
        .collection(servicesCollection)
        .where('is_active', isEqualTo: true)
        .snapshots()
        .map((snapshot) {
      return snapshot.docs.map((doc) {
        final data = doc.data();
        data['id'] = doc.id;
        return ServiceModel.fromJson(data);
      }).toList();
    });
  }

  /// Delete a service
  Future<void> deleteService(String serviceId) async {
    await _firestore.collection(servicesCollection).doc(serviceId).delete();
  }

  // --- CHAT OPERATIONS ---

  /// Get or Create a Chat Room ID for two users, optionally linked to a specific Service
  Future<String> getChatRoomId(String otherUserId, String otherUserName, {String? serviceId, String? serviceTitle, String? serviceImage}) async {
    final currentUser = _auth.currentUser;
    if (currentUser == null) throw Exception("User not logged in");

    // Basic Validation
    if(otherUserId.trim().isEmpty) {
        throw Exception("Invalid Receiver ID");
    }

    // Chat ID will be: UID1_UID2 (sorted) OR UID1_UID2_ServiceID
    List<String> ids = [currentUser.uid, otherUserId];
    ids.sort();
    String baseId = ids.join("_");
    String chatRoomId = serviceId != null ? "${baseId}_$serviceId" : baseId;

    final docRef = _firestore.collection('chats').doc(chatRoomId);
    
    // Attempt to check existence first
    try {
      final doc = await docRef.get();
      if (!doc.exists) {
        await _createChatRoom(docRef, ids, currentUser.uid, otherUserId, otherUserName, serviceId, serviceTitle, serviceImage);
      } else {
        // If chat exists, might want to update userInfo if names are missing
        final data = doc.data() as Map<String, dynamic>;
        if (data['userInfo'] == null || data['userInfo'][otherUserId] == null) {
           await _updateChatUserInfo(docRef, otherUserId, otherUserName);
        }
      }
    } catch (e) {
      debugPrint("Warning: Could not check chat room existence (permissions?): $e");
      await _createChatRoom(docRef, ids, currentUser.uid, otherUserId, otherUserName, serviceId, serviceTitle, serviceImage);
    }

    return chatRoomId;
  }

  Future<void> _createChatRoom(DocumentReference docRef, List<String> ids, String currentUserId, String otherUserId, String otherUserName, String? serviceId, String? serviceTitle, String? serviceImage) async {
      try {
        // Fetch current user's info
        String currentUserName = 'User';
        String? currentUserImage;
        final userDoc = await _firestore.collection('users').doc(currentUserId).get();
        if (userDoc.exists) {
          final userData = userDoc.data();
          currentUserName = userData?['name'] ?? 'User';
          currentUserImage = userData?['profileImage'];
        }

        // Fetch other user's image if not already known
        String? otherUserImage;
        final otherUserDoc = await _firestore.collection('users').doc(otherUserId).get();
        if (otherUserDoc.exists) {
           otherUserImage = otherUserDoc.data()?['profileImage'];
        }

        final data = {
          'users': ids,
          'userIds': {currentUserId: true, otherUserId: true},
          'userInfo': {
            currentUserId: {
              'name': currentUserName,
              'profileImage': currentUserImage
            },
            otherUserId: {
              'name': otherUserName == 'Admin' ? 'Admin' : otherUserName, // Fix Admin name
              'profileImage': otherUserImage
            },
          },
          'lastMessage': '',
          'lastMessageTime': FieldValue.serverTimestamp(),
          'createdBy': currentUserId,
          'unreadCount': {currentUserId: 0, otherUserId: 0},
          'pinnedBy': {currentUserId: false, otherUserId: false},
        };
        if (serviceId != null) {
          data['serviceId'] = serviceId;
        }
        if (serviceTitle != null) {
          data['serviceTitle'] = serviceTitle;
        }
        if (serviceImage != null) {
          data['serviceImage'] = serviceImage;
        }

        await docRef.set(data, SetOptions(merge: true));
      } catch (e) {
        debugPrint("Error creating chat room: $e");
      }
  }

  Future<void> _updateChatUserInfo(DocumentReference docRef, String otherUserId, String otherUserName) async {
    final currentUserId = _auth.currentUser?.uid;
    if (currentUserId == null) return;

    String currentUserName = 'User';
    String? currentUserImage;
    final userDoc = await _firestore.collection('users').doc(currentUserId).get();
    if (userDoc.exists) {
      final userData = userDoc.data();
      currentUserName = userData?['name'] ?? 'User';
      currentUserImage = userData?['profileImage'];
    }

    String? otherUserImage;
    final otherUserDoc = await _firestore.collection('users').doc(otherUserId).get();
    if (otherUserDoc.exists) {
      otherUserImage = otherUserDoc.data()?['profileImage'];
    }

    await docRef.update({
      'userInfo.$currentUserId.name': currentUserName,
      'userInfo.$currentUserId.profileImage': currentUserImage,
      'userInfo.$otherUserId.name': otherUserName,
      'userInfo.$otherUserId.profileImage': otherUserImage,
    });
  }

  /// Get user data by ID
  Future<Map<String, dynamic>?> getUserData(String userId) async {
    final doc = await _firestore.collection('users').doc(userId).get();
    return doc.data();
  }

  /// Send a message
  Future<void> sendMessage(String chatRoomId, String text, String receiverId, String receiverName) async {
    final currentUser = _auth.currentUser;
    if (currentUser == null) throw Exception("User not logged in");
    
    // Validate inputs
    if(chatRoomId.isEmpty || text.isEmpty) return;

    try {
      // 1. Add Message to Subcollection
      debugPrint("Sending message to $chatRoomId...");
      await _firestore.collection('chats').doc(chatRoomId).collection('messages').add({
        'senderId': currentUser.uid,
        'text': text,
        'timestamp': FieldValue.serverTimestamp(),
        'isRead': false,
      });

      // 2. Update Chat Room (Last Message + Unread Count)
      Map<String, dynamic> updates = {
        'lastMessage': text,
        'lastMessageTime': FieldValue.serverTimestamp(),
        'lastSenderId': currentUser.uid,
        'unreadCount.$receiverId': FieldValue.increment(1),
      };
      
      // Update names and profile images
      final currentUserDoc = await _firestore.collection('users').doc(currentUser.uid).get();
      if (currentUserDoc.exists) {
          updates['userInfo.${currentUser.uid}.name'] = currentUserDoc.data()?['name'] ?? 'User';
          updates['userInfo.${currentUser.uid}.profileImage'] = currentUserDoc.data()?['profileImage'];
      }

      if (receiverName.isNotEmpty && receiverName != 'Chat') {
          updates['userInfo.${receiverId}.name'] = receiverName;
          final receiverDoc = await _firestore.collection('users').doc(receiverId).get();
          if (receiverDoc.exists) {
            updates['userInfo.${receiverId}.profileImage'] = receiverDoc.data()?['profileImage'];
          }
      }

      await _firestore.collection('chats').doc(chatRoomId).set(updates, SetOptions(merge: true));
      debugPrint("Chat room updated.");

      // 3. Send Notification to Receiver
      await sendNotification(
        receiverId,
        'New Message from ${currentUser.displayName ?? "User"}',
        text,
        'chat',
        {'chatRoomId': chatRoomId, 'senderId': currentUser.uid},
      );
    } catch (e) {
      debugPrint("❌ Error in sendMessage: $e");
      rethrow;
    }
  }

  /// Mark chat as read
  Future<void> markAsRead(String chatRoomId) async {
    final user = _auth.currentUser;
    if (user == null) return;

    try {
      // 1. Clear the counter in the main chat document
      await _firestore.collection('chats').doc(chatRoomId).update({
        'unreadCount.${user.uid}': 0,
      });

      // 2. Mark all messages from the other user as read in the subcollection
      // We filter in-memory to avoid requiring a composite index for (senderId != uid + isRead == false)
      final unreadSnapshot = await _firestore
          .collection('chats')
          .doc(chatRoomId)
          .collection('messages')
          .where('isRead', isEqualTo: false)
          .get();

      final otherUserUnread = unreadSnapshot.docs.where((doc) {
        final data = doc.data();
        return data['senderId'] != user.uid;
      });

      if (otherUserUnread.isNotEmpty) {
        WriteBatch batch = _firestore.batch();
        for (var doc in otherUserUnread) {
          batch.update(doc.reference, {'isRead': true});
        }
        await batch.commit();
      }
    } catch (e) {
      debugPrint("Error marking as read: $e");
    }
  }

  /// Toggle Pinned Status
  Future<void> togglePinChat(String chatRoomId, bool currentStatus) async {
    final user = _auth.currentUser;
    if (user == null) return;
    await _firestore.collection('chats').doc(chatRoomId).update({
      'pinnedBy.${user.uid}': !currentStatus,
    });
  }

  /// Get Messages Stream
  Stream<List<MessageModel>> getMessages(String chatRoomId) {
    return _firestore
        .collection('chats')
        .doc(chatRoomId)
        .collection('messages')
        .orderBy('timestamp', descending: true)
        .snapshots()
        .map((snapshot) => snapshot.docs
            .map((doc) => MessageModel.fromFirestore(doc))
            .toList());
  }

  /// Get My Chats Stream
  Stream<List<ChatRoomModel>> getMyChats() {
    final user = _auth.currentUser;
    if (user == null) return const Stream.empty();

    return _firestore
        .collection('chats')
        .where('users', arrayContains: user.uid)
        .snapshots()
        .map((snapshot) {
          debugPrint("Firestore: getMyChats found ${snapshot.docs.length} docs for user ${user.uid}");
          final chats = snapshot.docs
              .map((doc) {
                try {
                  return ChatRoomModel.fromFirestore(doc);
                } catch (e) {
                   debugPrint("Error parsing chat doc ${doc.id}: $e");
                   return null; // Handle error gracefully
                }
              })
              .where((c) => c != null) // Filter out failed parses
              .cast<ChatRoomModel>()
              .toList();
          // Sort in-memory to avoid index requirement
          chats.sort((a, b) => b.lastMessageTime.compareTo(a.lastMessageTime));
          return chats;
        });
  }

  /// Get Total Unread Messages Count Stream
  Stream<int> getTotalUnreadMessagesCount() {
    final user = _auth.currentUser;
    if (user == null) return Stream.value(0);

    return _firestore
        .collection('chats')
        .where('users', arrayContains: user.uid)
        .snapshots()
        .map((snapshot) {
          int count = 0;
          for (var doc in snapshot.docs) {
            final data = doc.data();
            final unreadCountMap = data['unreadCount'] as Map<String, dynamic>?;
            if (unreadCountMap != null) {
              final val = unreadCountMap[user.uid];
              if (val != null) {
                count += (val as num).toInt();
              }
            }
          }
          return count;
        });
  }

  // --- USER STATUS OPERATIONS ---

  Future<void> updateUserStatus(bool isOnline) async {
    final user = _auth.currentUser;
    if (user == null) return;
    await _firestore.collection('users').doc(user.uid).set({
      'isOnline': isOnline,
      'lastSeen': FieldValue.serverTimestamp(),
    }, SetOptions(merge: true));
  }

  Stream<DocumentSnapshot> getUserStatus(String userId) {
    return _firestore.collection('users').doc(userId).snapshots();
  }

  // --- NOTIFICATION OPERATIONS ---

  Future<void> sendNotification(String userId, String title, String body, String type, Map<String, dynamic> data) async {
    await _firestore.collection('notifications').add({
      'userId': userId,
      'title': title,
      'body': body,
      'type': type,
      'data': data,
      'isRead': false,
      'timestamp': FieldValue.serverTimestamp(),
    });
  }

  Stream<QuerySnapshot> getNotifications() {
     final user = _auth.currentUser;
    if (user == null) return const Stream.empty();

    return _firestore
        .collection('notifications')
        .where('userId', isEqualTo: user.uid)
        .orderBy('timestamp', descending: true)
        .snapshots();
  }

  /// Update User Profile (Name, Phone, Base64 Image)
  Future<void> updateUserProfile({String? name, String? phone, String? base64Image}) async {
    final user = _auth.currentUser;
    if (user == null) throw Exception("User not logged in");

    final Map<String, dynamic> updates = {};
    if (name != null) updates['name'] = name;
    if (phone != null) updates['phone'] = phone;
    if (base64Image != null) updates['profileImage'] = base64Image;

    if (updates.isNotEmpty) {
      await _firestore.collection('users').doc(user.uid).set(updates, SetOptions(merge: true));
    }
  }

  /// Get Current User Data Stream
  Stream<DocumentSnapshot> getUserStream() {
    final user = _auth.currentUser;
    if (user == null) return const Stream.empty();
    return _firestore.collection('users').doc(user.uid).snapshots();
  }

  // --- Booking Methods ---

  /// Create a new booking
  Future<String> createBooking({
    required String providerId,
    required String serviceId,
    required String title,
    required String price,
    required String location,
    required String description,
    required String? serviceImage,
  }) async {
    final user = _auth.currentUser;
    if (user == null) throw Exception("User not logged in");

    final docRef = await _firestore.collection('bookings').add({
      'userId': user.uid,
      'providerId': providerId,
      'serviceId': serviceId,
      'title': title,
      'price': price,
      'location': location,
      'description': description,
      'bookingStatus': 'Pending',
      'serviceImage': serviceImage,
      'timestamp': FieldValue.serverTimestamp(),
    });
    return docRef.id;
  }

  /// Stream bookings for the current logged-in user (Customer)
  Stream<List<Map<String, dynamic>>> getBookings() {
    final user = _auth.currentUser;
    if (user == null) return const Stream.empty();

    return _firestore
        .collection('bookings')
        .where('userId', isEqualTo: user.uid)
        .orderBy('timestamp', descending: true)
        .snapshots()
        .map((snapshot) => snapshot.docs.map((doc) => {
              ...doc.data(),
              'id': doc.id,
            }).toList());
  }

  /// Stream bookings for the current logged-in user (Provider)
  Stream<List<Map<String, dynamic>>> getProviderBookings() {
    final user = _auth.currentUser;
    if (user == null) return const Stream.empty();

    return _firestore
        .collection('bookings')
        .where('providerId', isEqualTo: user.uid)
        .orderBy('timestamp', descending: true)
        .snapshots()
        .map((snapshot) => snapshot.docs.map((doc) => {
              ...doc.data(),
              'id': doc.id,
            }).toList());
  }

  /// Check if the user already has an active booking for a service
  Future<bool> hasActiveBooking(String serviceId) async {
    final user = _auth.currentUser;
    if (user == null) return false;

    final query = await _firestore
        .collection('bookings')
        .where('userId', isEqualTo: user.uid)
        .where('serviceId', isEqualTo: serviceId)
        .where('bookingStatus', isEqualTo: 'Active')
        .limit(1)
        .get();

    return query.docs.isNotEmpty;
  }

  /// Delete a booking by ID
  Future<void> deleteBooking(String bookingId) async {
    try {
      await _firestore.collection('bookings').doc(bookingId).delete();
    } catch (e) {
      debugPrint("Error deleting booking: $e");
      rethrow;
    }
  }

  /// Update booking status
  Future<void> updateBookingStatus(String bookingId, String newStatus) async {
    try {
      await _firestore.collection('bookings').doc(bookingId).update({
        'bookingStatus': newStatus,
      });
    } catch (e) {
      debugPrint("Error updating booking status: $e");
      rethrow;
    }
  }

  /// Mark notification as read
  Future<void> markNotificationAsRead(String notificationId) async {
    await _firestore.collection('notifications').doc(notificationId).update({'isRead': true});
  }

  // --- Transaction History ---

  /// Save a new transaction
  Future<void> saveTransaction(TransactionModel transaction) async {
    await _firestore.collection('transactions').add(transaction.toJson());
  }

  /// Stream transactions for current user
  Stream<List<TransactionModel>> getTransactions() {
    final user = _auth.currentUser;
    if (user == null) return const Stream.empty();

    return _firestore
        .collection('transactions')
        .where('userId', isEqualTo: user.uid)
        .orderBy('timestamp', descending: true)
        .snapshots()
        .map((snapshot) => snapshot.docs
            .map((doc) => TransactionModel.fromJson(doc.data(), doc.id))
            .toList());
  }

  // --- Feedback System ---

  /// Save feedback and notify provider
  Future<void> saveFeedback(FeedbackModel feedback) async {
    // 1. Save feedback to 'feedbacks' collection
    final feedbackRef = await _firestore.collection('feedbacks').add(feedback.toJson());

    // 2. Identify current user for notification
    final user = _auth.currentUser;
    final userData = await getUserData(user?.uid ?? '');
    final customerName = userData?['name'] ?? 'A Customer';

    // 3. Notify the provider
    await sendNotification(
      feedback.providerId,
      "New Feedback Received!",
      "$customerName has given feedback on '${feedback.comment.length > 20 ? feedback.comment.substring(0, 20) + '...' : feedback.comment}'",
      "feedback",
      {'feedbackId': feedbackRef.id, 'serviceId': feedback.serviceId},
    );
  }

  /// Stream feedbacks for a provider or all (for admin/customer view)
  Stream<List<FeedbackModel>> getFeedbacks({String? providerId}) {
    Query query = _firestore.collection('feedbacks').orderBy('created_at', descending: true);
    
    if (providerId != null) {
      query = query.where('provider_id', isEqualTo: providerId);
    }

    return query.snapshots().map((snapshot) {
      debugPrint("Firestore: getFeedbacks found ${snapshot.docs.length} docs (Provider: $providerId)");
      return snapshot.docs.map((doc) {
        try {
          return FeedbackModel.fromJson(doc.data() as Map<String, dynamic>);
        } catch (e) {
          debugPrint("Error parsing feedback doc ${doc.id}: $e");
          // Return a dummy or handle it. map() expects a value. 
          // Since we can't easily filter nulls in this chain without changing return type to List<FeedbackModel?> and then filtering,
          // we might just rethrow or return a 'valid' empty object if possible, or filter.
          // Let's change the structure slightly to filter.
          return null;
        }
      })
      .where((item) => item != null)
      .cast<FeedbackModel>()
      .toList();
    });
  }
}
