import 'dart:convert';
import 'dart:typed_data';
import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:elite_services_hub/models/transaction_model.dart';
import 'package:elite_services_hub/models/feedback.dart';
import 'package:elite_services_hub/models/service_model.dart';
import 'package:elite_services_hub/models/chat.dart';
import 'package:elite_services_hub/models/message.dart';
import 'package:elite_services_hub/models/complaint.dart';
import 'package:elite_services_hub/constants/app_categories.dart';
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
  Future<String> addService(ServiceModel service, Uint8List? imageBytes) async {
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
      data['category_id'] = AppCategories.normalize(service.categoryId);
      data['image_base64'] = base64Image; // Store base64 image directly
      data['image_url'] = null; // No Storage URL needed
      data['provider_id'] = _auth.currentUser?.uid ?? service.providerId;
      data['created_date'] = FieldValue.serverTimestamp();

      debugPrint("💾 Saving service with base64 image to Firestore...");
      await docRef.set(data);
      debugPrint("✅ Service successfully uploaded to Firestore: ${docRef.id}");
      return docRef.id;
    } catch (e, stackTrace) {
      debugPrint("❌ Error adding service: $e");
      debugPrint("📍 Stack trace: $stackTrace");
      debugPrint("🔍 Error type: ${e.runtimeType}");
      rethrow;
    }
  }

  /// Update an existing service in Firestore (keeps approval/active status controlled by Admin)
  Future<void> updateService(ServiceModel service, Uint8List? imageBytes) async {
    try {
      final Map<String, dynamic> data = {
        'title': service.title,
        'description': service.description,
        'price': service.price,
        'location': service.location,
        'category_id': AppCategories.normalize(service.categoryId),
        'account_number': service.accountNumber,
        'updated_date': FieldValue.serverTimestamp(),
      };

      if (imageBytes != null) {
        data['image_base64'] = base64Encode(imageBytes);
        data['image_url'] = null;
      }

      await _firestore.collection(servicesCollection).doc(service.id).update(data);
    } catch (e) {
      debugPrint("❌ Error updating service: $e");
      rethrow;
    }
  }

  /// Deactivate a service without deleting it
  Future<void> deactivateService(String serviceId) async {
    await _firestore.collection(servicesCollection).doc(serviceId).update({
      'is_active': false,
      'approved_status': 'Inactive',
      'updated_date': FieldValue.serverTimestamp(),
    });
  }

  /// Activate paid Ad Boost / Featured placement on a service
  Future<void> activateServiceBoost({
    required String serviceId,
    required String serviceTitle,
    required int days,
    required int amount,
    required String paymentMethod,
  }) async {
    final user = _auth.currentUser;
    if (user == null) throw Exception('User not logged in');

    final expiresAt = DateTime.now().add(Duration(days: days));
    if (serviceId.trim().isNotEmpty) {
      await _firestore.collection(servicesCollection).doc(serviceId).update({
        'is_featured': true,
        'boost_days': days,
        'boost_expires_at': Timestamp.fromDate(expiresAt),
        'updated_date': FieldValue.serverTimestamp(),
      });
    }

    await saveTransaction(TransactionModel(
      id: '',
      title: 'Ad Boost ($days Days - $paymentMethod): $serviceTitle',
      amount: amount.toString(),
      timestamp: DateTime.now(),
      status: 'Completed',
      userId: user.uid,
      providerId: user.uid,
    ));

    final adminUid = await getAdminUid();
    if (adminUid != null) {
      await sendNotification(
        adminUid,
        'Service Boost Activated',
        'Provider activated $days-day boost (PKR $amount via $paymentMethod) for "$serviceTitle".',
        'boost',
        {'serviceId': serviceId},
      );
    }
  }

  /// Request Admin activation review for an inactive/pending service
  Future<void> requestServiceActivation(ServiceModel service) async {
    final user = _auth.currentUser;
    if (user == null) throw Exception('User not logged in');

    if (service.id.trim().isNotEmpty) {
      await _firestore.collection(servicesCollection).doc(service.id).update({
        'activation_requested': true,
        'updated_date': FieldValue.serverTimestamp(),
      });
    }

    final adminUid = await getAdminUid();
    if (adminUid != null) {
      await sendNotification(
        adminUid,
        'Activation Request',
        'Provider requested approval/activation for "${service.title}".',
        'activation_request',
        {'serviceId': service.id},
      );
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

  /// Get all approved & active services for Customers
  Stream<List<ServiceModel>> getAllServices() {
    return _firestore
        .collection(servicesCollection)
        .where('is_active', isEqualTo: true)
        .snapshots()
        .map((snapshot) {
      return snapshot.docs
          .map((doc) {
            final data = doc.data();
            data['id'] = doc.id;
            return ServiceModel.fromJson(data);
          })
          .where((s) {
            final st = (s.approvedStatus ?? '').trim().toLowerCase();
            return st == 'approved' || st == 'active';
          })
          .toList();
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

  Stream<List<QueryDocumentSnapshot<Map<String, dynamic>>>> getNotificationsSorted() {
    final user = _auth.currentUser;
    if (user == null) return const Stream.empty();

    return _firestore
        .collection('notifications')
        .where('userId', isEqualTo: user.uid)
        .snapshots()
        .map((snapshot) {
      final docs = List<QueryDocumentSnapshot<Map<String, dynamic>>>.from(snapshot.docs);
      docs.sort((a, b) {
        final ta = a.data()['timestamp'] as Timestamp?;
        final tb = b.data()['timestamp'] as Timestamp?;
        return (tb?.millisecondsSinceEpoch ?? 0).compareTo(ta?.millisecondsSinceEpoch ?? 0);
      });
      return docs;
    });
  }

  Stream<QuerySnapshot> getNotifications() {
    final user = _auth.currentUser;
    if (user == null) return const Stream.empty();

    return _firestore
        .collection('notifications')
        .where('userId', isEqualTo: user.uid)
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

  /// Stream user's saved favorite service IDs
  Stream<List<String>> getFavoritesStream() {
    final user = _auth.currentUser;
    if (user == null) return Stream.value([]);
    return _firestore.collection('users').doc(user.uid).snapshots().map((doc) {
      final data = doc.data();
      final favs = data?['favorites'];
      if (favs is List) {
        return favs.map((e) => e.toString()).toList();
      }
      return <String>[];
    });
  }

  /// Toggle a service ID in user's favorites list
  Future<bool> toggleFavorite(String serviceId) async {
    final user = _auth.currentUser;
    if (user == null) return false;
    final docRef = _firestore.collection('users').doc(user.uid);
    final snap = await docRef.get();
    final List<dynamic> current = snap.data()?['favorites'] is List ? snap.data()!['favorites'] : [];
    final isSaved = current.contains(serviceId);
    if (isSaved) {
      await docRef.set({
        'favorites': FieldValue.arrayRemove([serviceId]),
      }, SetOptions(merge: true));
      return false;
    } else {
      await docRef.set({
        'favorites': FieldValue.arrayUnion([serviceId]),
      }, SetOptions(merge: true));
      return true;
    }
  }

  /// Create a new booking
  Future<String> createBooking({
    required String providerId,
    required String serviceId,
    required String title,
    required String price,
    required String location,
    required String description,
    required String? serviceImage,
    String? scheduledDate,
    String? scheduledTime,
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
      if (scheduledDate != null) 'scheduledDate': scheduledDate,
      if (scheduledTime != null) 'scheduledTime': scheduledTime,
      'timestamp': FieldValue.serverTimestamp(),
    });

    if (providerId.trim().isNotEmpty) {
      final slotText = (scheduledDate != null && scheduledTime != null)
          ? ' for $scheduledDate at $scheduledTime'
          : '';
      await sendNotification(
        providerId,
        'New Booking Request!',
        'A customer requested to book "$title"$slotText.',
        'booking',
        {'bookingId': docRef.id, 'serviceId': serviceId},
      );
    }
    return docRef.id;
  }

  /// Stream bookings for the current logged-in user (Customer)
  Stream<List<Map<String, dynamic>>> getBookings() {
    final user = _auth.currentUser;
    if (user == null) return const Stream.empty();

    return _firestore
        .collection('bookings')
        .where('userId', isEqualTo: user.uid)
        .snapshots()
        .map((snapshot) {
      final list = snapshot.docs.map((doc) => {
        ...doc.data(),
        'id': doc.id,
      }).toList();
      list.sort((a, b) {
        final ta = a['timestamp'] as Timestamp?;
        final tb = b['timestamp'] as Timestamp?;
        return (tb?.millisecondsSinceEpoch ?? 0).compareTo(ta?.millisecondsSinceEpoch ?? 0);
      });
      return list;
    });
  }

  /// Stream bookings for the current logged-in user (Provider)
  Stream<List<Map<String, dynamic>>> getProviderBookings() {
    final user = _auth.currentUser;
    if (user == null) return const Stream.empty();

    return _firestore
        .collection('bookings')
        .where('providerId', isEqualTo: user.uid)
        .snapshots()
        .map((snapshot) {
      final list = snapshot.docs.map((doc) => {
        ...doc.data(),
        'id': doc.id,
      }).toList();
      list.sort((a, b) {
        final ta = a['timestamp'] as Timestamp?;
        final tb = b['timestamp'] as Timestamp?;
        return (tb?.millisecondsSinceEpoch ?? 0).compareTo(ta?.millisecondsSinceEpoch ?? 0);
      });
      return list;
    });
  }

  /// Check if the user already has a Pending or Active booking for a service
  Future<bool> hasActiveBooking(String serviceId) async {
    final user = _auth.currentUser;
    if (user == null) return false;

    final query = await _firestore
        .collection('bookings')
        .where('userId', isEqualTo: user.uid)
        .where('serviceId', isEqualTo: serviceId)
        .get();

    return query.docs.any((doc) {
      final st = (doc.data()['bookingStatus'] ?? '').toString().toLowerCase();
      return st == 'active' || st == 'pending' || st == 'confirmed';
    });
  }

  /// Check if a specific scheduled date + time slot is already taken for a service
  Future<bool> isTimeSlotTaken(String serviceId, String scheduledDate, String scheduledTime) async {
    final query = await _firestore
        .collection('bookings')
        .where('serviceId', isEqualTo: serviceId)
        .get();

    return query.docs.any((doc) {
      final d = doc.data();
      final st = (d['bookingStatus'] ?? '').toString().toLowerCase();
      final isOccupied = st == 'pending' || st == 'confirmed' || st == 'active';
      return isOccupied &&
          (d['scheduledDate']?.toString() ?? '') == scheduledDate &&
          (d['scheduledTime']?.toString() ?? '') == scheduledTime;
    });
  }

  /// Submit a booking complaint/dispute to Admin
  Future<void> submitComplaint({
    required String bookingId,
    required String subject,
    required String reason,
    required String providerId,
    String serviceTitle = '',
  }) async {
    final user = _auth.currentUser;
    if (user == null) throw Exception('User not logged in');

    final docRef = await _firestore.collection('complaints').add({
      'booking_id': bookingId,
      'subject': subject.trim(),
      'reason': reason.trim(),
      'customer_id': user.uid,
      'provider_id': providerId,
      'service_title': serviceTitle,
      'status': 'Open',
      'admin_response': null,
      'created_at': FieldValue.serverTimestamp(),
    });

    final adminUid = await getAdminUid();
    if (adminUid != null) {
      await sendNotification(
        adminUid,
        'New Dispute / Complaint',
        'Complaint filed for "${serviceTitle.isNotEmpty ? serviceTitle : bookingId}": $subject',
        'complaint',
        {'complaintId': docRef.id, 'bookingId': bookingId},
      );
    }
  }

  /// Stream complaints where current user is the filer or involved provider
  Stream<List<Complaint>> getMyComplaints() {
    final user = _auth.currentUser;
    if (user == null) return Stream.value([]);

    return _firestore
        .collection('complaints')
        .where('customer_id', isEqualTo: user.uid)
        .snapshots()
        .map((snap) {
      final list = snap.docs
          .map((doc) => Complaint.fromJson(doc.data(), docId: doc.id))
          .toList();
      list.sort((a, b) => (b.createdAt ?? DateTime(0)).compareTo(a.createdAt ?? DateTime(0)));
      return list;
    });
  }

  /// Stream complaints filed against services of a specific provider
  Stream<List<Complaint>> getProviderComplaints({String? providerId}) {
    final uid = providerId ?? _auth.currentUser?.uid;
    if (uid == null || uid.isEmpty) return Stream.value([]);

    return _firestore
        .collection('complaints')
        .where('provider_id', isEqualTo: uid)
        .snapshots()
        .map((snap) {
      final list = snap.docs
          .map((doc) => Complaint.fromJson(doc.data(), docId: doc.id))
          .toList();
      list.sort((a, b) => (b.createdAt ?? DateTime(0)).compareTo(a.createdAt ?? DateTime(0)));
      return list;
    });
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

  /// Update booking status and notify relevant party
  Future<void> updateBookingStatus(String bookingId, String newStatus) async {
    try {
      final docRef = _firestore.collection('bookings').doc(bookingId);
      final snap = await docRef.get();
      await docRef.update({
        'bookingStatus': newStatus,
      });
      if (snap.exists) {
        final data = snap.data()!;
        final currentUid = _auth.currentUser?.uid;
        final targetUid = currentUid == data['userId'] ? data['providerId'] : data['userId'];
        if (targetUid != null && targetUid.toString().trim().isNotEmpty) {
          await sendNotification(
            targetUid.toString(),
            'Booking $newStatus',
            'Booking for "${data['title'] ?? 'Service'}" is now $newStatus.',
            'booking',
            {'bookingId': bookingId},
          );
        }
      }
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

  /// Stream transactions where current user is Customer (userId) or Provider (providerId)
  Stream<List<TransactionModel>> getTransactions() {
    final user = _auth.currentUser;
    if (user == null) return const Stream.empty();

    return _firestore.collection('transactions').snapshots().map((snapshot) {
      final list = snapshot.docs
          .where((doc) {
            final d = doc.data();
            return d['userId'] == user.uid || d['providerId'] == user.uid;
          })
          .map((doc) => TransactionModel.fromJson(doc.data(), doc.id))
          .toList();
      list.sort((a, b) => b.timestamp.compareTo(a.timestamp));
      return list;
    });
  }

  // --- Feedback System ---

  /// Save feedback (preventing duplicates per booking), update service rating, and notify provider
  Future<void> saveFeedback(FeedbackModel feedback) async {
    if (feedback.bookingId.trim().isNotEmpty) {
      final existing = await _firestore
          .collection('feedbacks')
          .where('booking_id', isEqualTo: feedback.bookingId)
          .limit(1)
          .get();
      if (existing.docs.isNotEmpty) {
        throw Exception('Feedback has already been submitted for this booking.');
      }
    }

    final user = _auth.currentUser;
    final payload = feedback.toJson();
    if (user != null) {
      payload['customer_id'] = user.uid;
    }

    final feedbackRef = await _firestore.collection('feedbacks').add(payload);

    // Recalculate average rating for the service
    if (feedback.serviceId.trim().isNotEmpty) {
      try {
        final serviceFeedbacks = await _firestore
            .collection('feedbacks')
            .where('service_id', isEqualTo: feedback.serviceId)
            .get();
        if (serviceFeedbacks.docs.isNotEmpty) {
          final total = serviceFeedbacks.docs.fold<double>(
            0,
            (sum, d) => sum + (double.tryParse(d.data()['rating']?.toString() ?? '0') ?? 0),
          );
          final avg = double.parse((total / serviceFeedbacks.docs.length).toStringAsFixed(1));
          await _firestore
              .collection(servicesCollection)
              .doc(feedback.serviceId)
              .update({'rating': avg});
        }
      } catch (e) {
        debugPrint("Error updating service rating: $e");
      }
    }

    final userData = await getUserData(user?.uid ?? '');
    final customerName = userData?['name'] ?? 'A Customer';

    if (feedback.providerId.trim().isNotEmpty) {
      await sendNotification(
        feedback.providerId,
        "New Feedback Received!",
        "$customerName has given feedback on '${feedback.comment.length > 20 ? '${feedback.comment.substring(0, 20)}...' : feedback.comment}'",
        "feedback",
        {'feedbackId': feedbackRef.id, 'serviceId': feedback.serviceId},
      );
    }
  }

  /// Update feedback status / provider reply
  Future<void> updateFeedbackStatus(String feedbackId, {String? status, String? reply}) async {
    final updates = <String, dynamic>{};
    if (status != null) updates['status'] = status;
    if (reply != null) updates['provider_reply'] = reply;
    if (updates.isNotEmpty) {
      await _firestore.collection('feedbacks').doc(feedbackId).update(updates);
    }
  }

  /// Stream feedbacks for a specific service
  Stream<List<FeedbackModel>> getServiceFeedbacks(String serviceId) {
    if (serviceId.trim().isEmpty) return Stream.value([]);
    return _firestore
        .collection('feedbacks')
        .where('service_id', isEqualTo: serviceId)
        .snapshots()
        .map((snapshot) {
      final list = snapshot.docs
          .map((doc) => FeedbackModel.fromJson(doc.data(), docId: doc.id))
          .toList();
      list.sort((a, b) => (b.createdAt ?? DateTime(0)).compareTo(a.createdAt ?? DateTime(0)));
      return list;
    });
  }

  /// Stream feedbacks submitted by current Customer
  Stream<List<FeedbackModel>> getCustomerFeedbacks() {
    final user = _auth.currentUser;
    if (user == null) return const Stream.empty();
    return _firestore
        .collection('feedbacks')
        .where('customer_id', isEqualTo: user.uid)
        .snapshots()
        .map((snapshot) {
      final list = snapshot.docs
          .map((doc) => FeedbackModel.fromJson(doc.data(), docId: doc.id))
          .toList();
      list.sort((a, b) => (b.createdAt ?? DateTime(0)).compareTo(a.createdAt ?? DateTime(0)));
      return list;
    });
  }

  /// Stream feedbacks for a provider or all
  Stream<List<FeedbackModel>> getFeedbacks({String? providerId}) {
    Query query = _firestore.collection('feedbacks');

    if (providerId != null && providerId.trim().isNotEmpty) {
      query = query.where('provider_id', isEqualTo: providerId);
    }

    return query.snapshots().map((snapshot) {
      final list = snapshot.docs.map((doc) {
        try {
          return FeedbackModel.fromJson(doc.data() as Map<String, dynamic>, docId: doc.id);
        } catch (e) {
          debugPrint("Error parsing feedback doc ${doc.id}: $e");
          return null;
        }
      })
      .where((item) => item != null)
      .cast<FeedbackModel>()
      .toList();
      list.sort((a, b) => (b.createdAt ?? DateTime(0)).compareTo(a.createdAt ?? DateTime(0)));
      return list;
    });
  }
}
