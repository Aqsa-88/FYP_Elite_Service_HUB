import 'dart:async';
import 'dart:convert';
import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:intl/intl.dart';
import 'package:elite_services_hub/models/transaction_model.dart';
import 'package:elite_services_hub/models/feedback.dart';
import 'package:elite_services_hub/models/service_model.dart';
import 'package:elite_services_hub/models/chat.dart';
import 'package:elite_services_hub/models/message.dart';
import 'package:elite_services_hub/models/complaint.dart';
import 'package:elite_services_hub/constants/app_categories.dart';
import 'package:elite_services_hub/utils/validators.dart';
import 'package:elite_services_hub/services/infra_readiness_service.dart';
import 'package:elite_services_hub/services/job_lifecycle_service.dart';
import 'package:elite_services_hub/services/promo_wallet_service.dart';
import 'package:flutter/foundation.dart';

class FirestoreService {
  final FirebaseFirestore _firestore = FirebaseFirestore.instance;
  final FirebaseAuth _auth = FirebaseAuth.instance;
  
  String getCurrentUserId() => _auth.currentUser?.uid ?? '';
  
  static const int maxBase64Chars = 700000;

  String _encodeBoundedBase64(Uint8List imageBytes) {
    final encoded = base64Encode(imageBytes);
    if (encoded.length > maxBase64Chars) {
      throw Exception('Selected image is too large for database storage. Please choose an image under 500 KB.');
    }
    return encoded;
  }

  /// Find Admin UID by role without hardcoding personal credentials
  Future<String?> getAdminUid() async {
    try {
      final query = await _firestore
          .collection('users')
          .where('role', whereIn: const ['Admin', 'admin'])
          .limit(1)
          .get();
      if (query.docs.isNotEmpty) return query.docs.first.id;
      return null;
    } catch (e) {
      debugPrint("Error finding Admin UID: $e");
      return null;
    }
  }

  // --- COLLECTION NAMES ---
  static const String servicesCollection = 'Services';
  static const String bookedSlotsCollection = 'booked_slots';

  // --- SERVICE OPERATIONS ---

  /// Add a new service to Firestore with base64 image (Spark-plan safe, <=700KB base64)
  Future<String> addService(ServiceModel service, Uint8List? imageBytes) async {
    try {
      String? base64Image;

      if (imageBytes != null) {
        base64Image = _encodeBoundedBase64(imageBytes);
      }

      DocumentReference docRef = _firestore.collection(servicesCollection).doc();

      final Map<String, dynamic> data = service.toJson();
      data['service_id'] = docRef.id;
      final normalizedCat = AppCategories.normalize(service.categoryId);
      data['category_id'] = normalizedCat;
      data['searchKeywords'] = InfraReadinessService.buildSearchKeywords(
        service.title,
        normalizedCat,
        service.location,
      );
      data['image_base64'] = base64Image;
      data['image_url'] = null;
      data['provider_id'] = _auth.currentUser?.uid ?? service.providerId;
      data['approved_status'] = 'Pending';
      data['is_active'] = false;
      data['is_featured'] = false;
      data['boost_days'] = 0;
      data['requested_boost_days'] = service.requestedBoostDays;
      data['created_date'] = FieldValue.serverTimestamp();

      await docRef.set(data);

      final adminUid = await getAdminUid();
      if (adminUid != null) {
        final boostNote = service.requestedBoostDays > 0
            ? ' (Provider requested ${service.requestedBoostDays}-Day Ad Boost after approval)'
            : '';
        await sendNotification(
          adminUid,
          'New Service Pending Approval',
          '"${service.title}" submitted for review$boostNote.',
          'service_approval',
          {'serviceId': docRef.id},
        );
      }
      return docRef.id;
    } catch (e, stackTrace) {
      debugPrint("❌ Error adding service: $e");
      debugPrint("📍 Stack trace: $stackTrace");
      rethrow;
    }
  }

  /// Update an existing service in Firestore (resubmits Rejected services as Pending)
  Future<void> updateService(ServiceModel service, Uint8List? imageBytes) async {
    try {
      final normalizedCat = AppCategories.normalize(service.categoryId);
      final Map<String, dynamic> data = {
        'title': service.title,
        'description': service.description,
        'price': service.price,
        'location': service.location,
        'category_id': normalizedCat,
        'searchKeywords': InfraReadinessService.buildSearchKeywords(
          service.title,
          normalizedCat,
          service.location,
        ),
        'account_number': service.accountNumber,
        'available_days': service.availableDays,
        'time_range': service.timeRange,
        'requested_boost_days': service.requestedBoostDays,
        'updated_date': FieldValue.serverTimestamp(),
      };

      final currentApproval = (service.approvedStatus ?? '').trim().toLowerCase();
      final requiresReapproval = currentApproval == 'rejected' ||
          currentApproval == 'approved' ||
          currentApproval == 'active';
      if (requiresReapproval) {
        data['approved_status'] = 'Pending';
        data['is_active'] = false;
        data['rejection_reason'] = '';
      }

      if (imageBytes != null) {
        data['image_base64'] = _encodeBoundedBase64(imageBytes);
        data['image_url'] = null;
      }

      await _firestore.collection(servicesCollection).doc(service.id).update(data);

      if (currentApproval == 'approved' || currentApproval == 'active') {
        final adminUid = await getAdminUid();
        if (adminUid != null) {
          await sendNotification(
            adminUid,
            'Edited Service Needs Re-Approval',
            '"${service.title}" was edited and moved to Pending review.',
            'service_approval',
            {'serviceId': service.id},
          );
        }
      }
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

  /// Activate paid Ad Boost / Featured placement ONLY after Admin approves the service.
  Future<void> activateServiceBoost({
    required String serviceId,
    required String serviceTitle,
    required int days,
    required int amount,
    required String paymentMethod,
  }) async {
    final user = _auth.currentUser;
    if (user == null) throw Exception('User not logged in');
    if (serviceId.trim().isEmpty) throw Exception('Invalid service reference');

    final svcRef = _firestore.collection(servicesCollection).doc(serviceId);
    final svcSnap = await svcRef.get();
    final svcData = svcSnap.data();
    if (!svcSnap.exists || svcData == null) {
      throw Exception('Service not found.');
    }
    final status = (svcData['approved_status'] ?? '').toString().trim().toLowerCase();
    final isLive = svcData['is_active'] == true;
    if (!isLive || (status != 'approved' && status != 'active')) {
      throw Exception(
        'Admin approval is required before activating Ad Boost. You can boost right after your service is approved.',
      );
    }

    final now = DateTime.now();
    DateTime baseDate = now;
    final rawPrevExpiry = svcData['boost_expires_at'];
    if (svcData['is_featured'] == true && rawPrevExpiry != null) {
      final prevExpiry = rawPrevExpiry is Timestamp
          ? rawPrevExpiry.toDate()
          : DateTime.tryParse(rawPrevExpiry.toString());
      if (prevExpiry != null && prevExpiry.isAfter(now)) {
        baseDate = prevExpiry; // Extend remaining boost time instead of forfeiting paid days
      }
    }
    final expiresAt = baseDate.add(Duration(days: days));
    final adminUid = await getAdminUid();
    final txRef = _firestore.collection('transactions').doc();

    final batch = _firestore.batch();
    batch.set(
      txRef,
      TransactionModel(
        id: txRef.id,
        title: 'Ad Boost ($days Days - $paymentMethod): $serviceTitle',
        amount: amount.toString(),
        timestamp: DateTime.now(),
        status: 'Completed',
        userId: user.uid,
        providerId: user.uid,
        grossAmount: amount.toDouble(),
        platformFee: amount.toDouble(),
        providerEarning: 0,
        adminUid: adminUid,
        paymentMethod: paymentMethod,
      ).toJson(),
    );
    batch.update(svcRef, {
      'is_featured': true,
      'boost_days': days,
      'requested_boost_days': 0,
      'boost_expires_at': Timestamp.fromDate(expiresAt),
      'last_boost_tx_id': txRef.id,
      'updated_date': FieldValue.serverTimestamp(),
    });
    await batch.commit();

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
      final stLower = (service.approvedStatus ?? '').trim().toLowerCase();
      final resetToPending = stLower == 'rejected' || stLower == 'inactive' || stLower.isEmpty;
      await _firestore.collection(servicesCollection).doc(service.id).update({
        'activation_requested': true,
        if (resetToPending) 'approved_status': 'Pending',
        if (resetToPending) 'is_active': false,
        if (resetToPending) 'rejection_reason': '',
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

  /// Get services for a specific provider (bounded query)
  Stream<List<ServiceModel>> getProviderServices(String providerId, {int limit = 50}) {
    return _firestore
        .collection(servicesCollection)
        .where('provider_id', isEqualTo: providerId)
        .limit(limit)
        .snapshots()
        .map((snapshot) {
      return snapshot.docs.map((doc) {
        final data = doc.data();
        data['id'] = doc.id; // Ensure ID is mapped
        return ServiceModel.fromJson(data);
      }).toList();
    });
  }

  /// Get all approved & active services for Customers (bounded query)
  Stream<List<ServiceModel>> getAllServices({int limit = 50}) {
    return _firestore
        .collection(servicesCollection)
        .where('is_active', isEqualTo: true)
        .limit(limit)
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

  /// Reads optional schedule restrictions (`available_days` & `time_range`) for a service listing.
  Future<({String? availableDays, String? timeRange})> getServiceScheduleRules(String serviceId) async {
    if (serviceId.trim().isEmpty) return (availableDays: null, timeRange: null);
    final snap = await _firestore.collection(servicesCollection).doc(serviceId).get();
    if (!snap.exists || snap.data() == null) return (availableDays: null, timeRange: null);
    final d = snap.data()!;
    return (
      availableDays: d['available_days']?.toString(),
      timeRange: d['time_range']?.toString(),
    );
  }

  /// Server-scalable prefix-token search across `Services.searchKeywords` (`arrayContains`) with multi-word matching
  Stream<List<ServiceModel>> searchServicesByKeyword(String query, {int limit = 30}) {
    final token = InfraReadinessService.primarySearchToken(query);
    if (token.isEmpty) {
      return getAllServices(limit: limit);
    }
    return _firestore
        .collection(servicesCollection)
        .where('is_active', isEqualTo: true)
        .where('searchKeywords', arrayContains: token)
        .limit(limit)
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
            final approved = st == 'approved' || st == 'active';
            return approved && InfraReadinessService.matchesAllSearchTokens(s, query);
          })
          .toList();
    });
  }

  /// Delete a service, cancel open bookings for it, and free reserved time slots
  Future<void> deleteService(String serviceId) async {
    final currentUid = _auth.currentUser?.uid;
    if (currentUid != null && serviceId.trim().isNotEmpty) {
      final providerBookings = await _firestore
          .collection('bookings')
          .where('providerId', isEqualTo: currentUid)
          .get();
      for (final doc in providerBookings.docs) {
        final data = doc.data();
        if (data['serviceId'] == serviceId) {
          final st = (data['bookingStatus'] ?? '').toString().toLowerCase();
          if (st == 'pending' || st == 'confirmed' || st == 'active') {
            await updateBookingStatus(doc.id, 'Cancelled');
          }
        }
      }

      try {
        final slots = await _firestore
            .collection(bookedSlotsCollection)
            .where('serviceId', isEqualTo: serviceId)
            .get();
        for (final doc in slots.docs) {
          if (doc.data()['providerId'] == currentUid) {
            await doc.reference.delete();
          }
        }
      } catch (e) {
        debugPrint("Warning cleaning slots for deleted service: $e");
      }
    }

    await _firestore.collection(servicesCollection).doc(serviceId).delete();
  }

  /// Remove user-owned active listings, pending unpaid bookings, and reserved slots before account deletion
  Future<void> cleanupBeforeAccountDeletion(String uid) async {
    try {
      final myServices = await _firestore
          .collection(servicesCollection)
          .where('provider_id', isEqualTo: uid)
          .get();
      for (final svc in myServices.docs) {
        await deleteService(svc.id);
      }
    } catch (e) {
      debugPrint("Warning cleaning provider services on account delete: $e");
    }

    try {
      final myBookings = await _firestore
          .collection('bookings')
          .where('userId', isEqualTo: uid)
          .get();
      for (final b in myBookings.docs) {
        final st = (b.data()['bookingStatus'] ?? '').toString().toLowerCase();
        if (st == 'pending') {
          await deleteBooking(b.id);
        } else if (st == 'confirmed' || st == 'active') {
          await updateBookingStatus(b.id, 'Cancelled');
        }
      }
    } catch (e) {
      debugPrint("Warning cleaning customer bookings on account delete: $e");
    }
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

        // Fetch other user's non-PII public profile image if not already known
        String? otherUserImage;
        final otherUserDoc = await _firestore.collection('public_profiles').doc(otherUserId).get();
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
    final otherUserDoc = await _firestore.collection('public_profiles').doc(otherUserId).get();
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

  /// Get user data safely: full profile for current user, non-PII `public_profiles` for others.
  Future<Map<String, dynamic>?> getUserData(String userId) async {
    if (userId.trim().isEmpty) return null;
    if (_auth.currentUser?.uid == userId) {
      final doc = await _firestore.collection('users').doc(userId).get();
      if (doc.exists) return doc.data();
    }
    final pubDoc = await _firestore.collection('public_profiles').doc(userId).get();
    return pubDoc.data();
  }

  /// Send a message (supports WhatsApp-style text, image, document, location, and call logs)
  Future<void> sendMessage(
    String chatRoomId,
    String text,
    String receiverId,
    String receiverName, {
    String messageType = 'text',
    String? mediaBase64,
    String? fileName,
    int? fileSizeBytes,
    double? latitude,
    double? longitude,
    String? locationLabel,
  }) async {
    final currentUser = _auth.currentUser;
    if (currentUser == null) throw Exception("User not logged in");

    if (chatRoomId.isEmpty || text.trim().isEmpty) return;
    if (mediaBase64 != null && mediaBase64.length > maxBase64Chars) {
      throw Exception('Attachment exceeds 500 KB limit. Please pick a smaller image/file.');
    }

    try {
      // 1. Add Message to Subcollection
      await _firestore.collection('chats').doc(chatRoomId).collection('messages').add({
        'senderId': currentUser.uid,
        'text': text.trim(),
        'messageType': messageType,
        if (mediaBase64 != null) 'mediaBase64': mediaBase64,
        if (fileName != null) 'fileName': fileName,
        if (fileSizeBytes != null) 'fileSizeBytes': fileSizeBytes,
        if (latitude != null) 'latitude': latitude,
        if (longitude != null) 'longitude': longitude,
        if (locationLabel != null) 'locationLabel': locationLabel,
        'timestamp': FieldValue.serverTimestamp(),
        'isRead': false,
      });

      final previewText = messageType == 'image'
          ? '📷 Photo'
          : (messageType == 'document'
              ? '📄 Document: ${fileName ?? 'File'}'
              : (messageType == 'location'
                  ? '📍 Location: ${locationLabel ?? text}'
                  : (messageType == 'call' ? '📞 $text' : text.trim())));

      // 2. Update Chat Room (Last Message + Unread Count)
      Map<String, dynamic> updates = {
        'lastMessage': previewText,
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
          final receiverDoc = await _firestore.collection('public_profiles').doc(receiverId).get();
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
        previewText,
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

  /// Get Messages Stream (bounded query)
  Stream<List<MessageModel>> getMessages(String chatRoomId, {int limit = 100}) {
    return _firestore
        .collection('chats')
        .doc(chatRoomId)
        .collection('messages')
        .orderBy('timestamp', descending: true)
        .limit(limit)
        .snapshots()
        .map((snapshot) => snapshot.docs
            .map((doc) => MessageModel.fromFirestore(doc))
            .toList());
  }

  /// Get My Chats Stream (bounded query)
  Stream<List<ChatRoomModel>> getMyChats({int limit = 50}) {
    final user = _auth.currentUser;
    if (user == null) return const Stream.empty();

    return _firestore
        .collection('chats')
        .where('users', arrayContains: user.uid)
        .limit(limit)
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
    final payload = {
      'isOnline': isOnline,
      'lastSeen': FieldValue.serverTimestamp(),
    };
    try {
      await _firestore.collection('users').doc(user.uid).update(payload);
    } catch (_) {
      // Ignore if profile doc has not been created yet or user was suspended
    }
    try {
      await _firestore.collection('public_profiles').doc(user.uid).set({
        'uid': user.uid,
        ...payload,
      }, SetOptions(merge: true));
    } catch (_) {}
  }

  /// Streams a user's non-PII online presence safely from `public_profiles`.
  Stream<DocumentSnapshot> getUserStatus(String userId) {
    return _firestore.collection('public_profiles').doc(userId).snapshots();
  }

  // --- NOTIFICATION OPERATIONS ---

  Future<void> sendNotification(String userId, String title, String body, String type, Map<String, dynamic> data) async {
    final safeTitle = title.length > 120 ? title.substring(0, 120) : title;
    final safeBody = body.length > 600 ? body.substring(0, 600) : body;
    final senderId = _auth.currentUser?.uid;
    await _firestore.collection('notifications').add({
      'userId': userId,
      if (senderId != null) 'senderId': senderId,
      'title': safeTitle,
      'body': safeBody,
      'type': type,
      'data': data,
      'isRead': false,
      'timestamp': FieldValue.serverTimestamp(),
    });
  }

  Stream<List<QueryDocumentSnapshot<Map<String, dynamic>>>> getNotificationsSorted({int limit = 50}) {
    final user = _auth.currentUser;
    if (user == null) return const Stream.empty();

    return _firestore
        .collection('notifications')
        .where('userId', isEqualTo: user.uid)
        .limit(limit)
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

  Stream<QuerySnapshot> getNotifications({int limit = 50}) {
    final user = _auth.currentUser;
    if (user == null) return const Stream.empty();

    return _firestore
        .collection('notifications')
        .where('userId', isEqualTo: user.uid)
        .limit(limit)
        .snapshots();
  }

  Future<void> markAllNotificationsAsRead() async {
    final user = _auth.currentUser;
    if (user == null) return;
    final snap = await _firestore
        .collection('notifications')
        .where('userId', isEqualTo: user.uid)
        .limit(200)
        .get();
    final unread = snap.docs.where((d) => d.data()['isRead'] != true).toList();
    if (unread.isEmpty) return;
    final batch = _firestore.batch();
    for (final doc in unread) {
      batch.update(doc.reference, {'isRead': true});
    }
    await batch.commit();
  }

  Future<void> deleteNotification(String notificationId) async {
    if (notificationId.trim().isEmpty) return;
    await _firestore.collection('notifications').doc(notificationId).delete();
  }

  /// Update User Profile (Name, Phone, Base64 Image) & sync non-PII public profile
  Future<void> updateUserProfile({String? name, String? phone, String? base64Image}) async {
    final user = _auth.currentUser;
    if (user == null) throw Exception("User not logged in");

    final Map<String, dynamic> updates = {};
    final Map<String, dynamic> publicUpdates = {'uid': user.uid};
    if (name != null) {
      updates['name'] = name;
      publicUpdates['name'] = name;
    }
    if (phone != null) updates['phone'] = phone;
    if (base64Image != null) {
      if (base64Image.length > maxBase64Chars) {
        throw Exception('Profile image is too large. Please choose a smaller photo under 500 KB.');
      }
      updates['profileImage'] = base64Image;
      publicUpdates['profileImage'] = base64Image;
    }

    if (updates.isNotEmpty) {
      await _firestore.collection('users').doc(user.uid).update(updates);
      if (publicUpdates.length > 1) {
        await _firestore
            .collection('public_profiles')
            .doc(user.uid)
            .set(publicUpdates, SetOptions(merge: true));
      }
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

  String _buildSlotDocId(String serviceId, String scheduledDate, String scheduledTime) {
    final raw = '${serviceId}_${scheduledDate}_$scheduledTime';
    return raw.replaceAll(RegExp(r'[^a-zA-Z0-9_-]'), '_');
  }

  /// Create a new booking with atomic slot lock (Spark-safe) and frequency discount capture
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
    String frequency = 'One-Time',
  }) async {
    final user = _auth.currentUser;
    if (user == null) throw Exception("User not logged in");
    if (providerId == user.uid) {
      throw Exception("You cannot book your own service.");
    }

    // Read verified service details directly from Firestore to prevent stale/tampered price
    final svcSnap = await _firestore.collection(servicesCollection).doc(serviceId).get();
    if (!svcSnap.exists || svcSnap.data() == null) {
      throw Exception("Selected service no longer exists.");
    }
    final svcData = svcSnap.data()!;
    if (svcData['is_active'] != true) {
      throw Exception("This service is currently inactive.");
    }
    final verifiedProviderId = svcData['provider_id']?.toString() ?? providerId;
    final verifiedPrice = svcData['price']?.toString() ?? price;
    final baseNumeric = AppValidators.extractNumericPrice(verifiedPrice);
    final freqDiscount = AppValidators.calculateFrequencyDiscount(
      frequency: frequency,
      grossAmount: baseNumeric,
    );

    String? slotId;
    if (scheduledDate != null && scheduledTime != null) {
      slotId = _buildSlotDocId(serviceId, scheduledDate, scheduledTime);
      final existingSlot = await _firestore.collection(bookedSlotsCollection).doc(slotId).get();
      if (existingSlot.exists) {
        throw Exception("This date & time slot has just been booked. Please select another time.");
      }
    }

    final docRef = await _firestore.collection('bookings').add({
      'userId': user.uid,
      'providerId': verifiedProviderId,
      'serviceId': serviceId,
      'title': title,
      'price': verifiedPrice,
      'frequency': frequency,
      if (freqDiscount > 0) 'frequencyDiscount': freqDiscount,
      'location': location,
      'description': description,
      'bookingStatus': 'Pending',
      'serviceImage': serviceImage,
      if (scheduledDate != null) 'scheduledDate': scheduledDate,
      if (scheduledTime != null) 'scheduledTime': scheduledTime,
      'timestamp': FieldValue.serverTimestamp(),
    });

    if (slotId != null) {
      try {
        await _firestore.collection(bookedSlotsCollection).doc(slotId).set({
          'serviceId': serviceId,
          'bookingId': docRef.id,
          'userId': user.uid,
          'providerId': verifiedProviderId,
          'scheduledDate': scheduledDate,
          'scheduledTime': scheduledTime,
        });
      } catch (e) {
        // Roll back booking if slot creation raced with another customer
        try {
          await docRef.delete();
        } catch (_) {}
        throw Exception("Selected time slot was taken. Please pick another time.");
      }
    }

    if (verifiedProviderId.trim().isNotEmpty) {
      final slotText = (scheduledDate != null && scheduledTime != null)
          ? ' for $scheduledDate at $scheduledTime'
          : '';
      await sendNotification(
        verifiedProviderId,
        'New Booking Request!',
        'A customer requested to book "$title"$slotText.',
        'booking',
        {'bookingId': docRef.id, 'serviceId': serviceId},
      );
    }
    return docRef.id;
  }

  /// Stream bookings for the current logged-in user (Customer) (bounded query)
  Stream<List<Map<String, dynamic>>> getBookings({int limit = 50}) {
    final user = _auth.currentUser;
    if (user == null) return const Stream.empty();

    return _firestore
        .collection('bookings')
        .where('userId', isEqualTo: user.uid)
        .limit(limit)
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

  /// Stream bookings for the current logged-in user (Provider) (bounded query)
  Stream<List<Map<String, dynamic>>> getProviderBookings({int limit = 50}) {
    final user = _auth.currentUser;
    if (user == null) return const Stream.empty();

    return _firestore
        .collection('bookings')
        .where('providerId', isEqualTo: user.uid)
        .limit(limit)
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

  /// Check if the user already has a Pending or Active booking for a service (zero composite index needed)
  Future<bool> hasActiveBooking(String serviceId) async {
    final user = _auth.currentUser;
    if (user == null) return false;

    final query = await _firestore
        .collection('bookings')
        .where('userId', isEqualTo: user.uid)
        .limit(500)
        .get();

    return query.docs.any((doc) {
      final data = doc.data();
      if (data['serviceId'] != serviceId) return false;
      final st = (data['bookingStatus'] ?? '').toString().toLowerCase();
      return st == 'active' || st == 'pending' || st == 'confirmed';
    });
  }

  /// Check if a specific scheduled date + time slot is already taken (uses non-PII booked_slots)
  Future<bool> isTimeSlotTaken(String serviceId, String scheduledDate, String scheduledTime) async {
    final slotId = _buildSlotDocId(serviceId, scheduledDate, scheduledTime);
    final slotDoc = await _firestore.collection(bookedSlotsCollection).doc(slotId).get();
    return slotDoc.exists;
  }

  /// Submit a booking complaint/dispute to Admin (prevents duplicate open complaints per booking)
  Future<void> submitComplaint({
    required String bookingId,
    required String subject,
    required String reason,
    required String providerId,
    String serviceTitle = '',
    String? evidenceImageBase64,
    bool isWarrantyRework = false,
  }) async {
    final user = _auth.currentUser;
    if (user == null) throw Exception('User not logged in');

    // Prevent spam within same category (allow separate 7-day warranty rework vs general dispute)
    final existing = await _firestore
        .collection('complaints')
        .where('customer_id', isEqualTo: user.uid)
        .limit(100)
        .get();
    final hasOpenForBooking = existing.docs.any((doc) {
      final data = doc.data();
      if (data['booking_id']?.toString() != bookingId) return false;
      final st = (data['status'] ?? '').toString().trim().toLowerCase();
      if (st == 'resolved' || st == 'dismissed' || st == 'closed' || st == 'refunded') {
        return false;
      }
      final subj = (data['subject'] ?? '').toString();
      final docIsWarranty = subj.startsWith('[7-DAY WARRANTY REWORK]');
      return docIsWarranty == isWarrantyRework;
    });
    if (hasOpenForBooking) {
      throw Exception(
        isWarrantyRework
            ? 'A 7-day warranty rework claim is already open for this booking.'
            : 'An active complaint is already open for this booking.',
      );
    }

    final trimmedSubj = subject.trim();
    final safeSubject = trimmedSubj.length > 200
        ? trimmedSubj.substring(0, 200)
        : trimmedSubj;

    final docRef = await _firestore.collection('complaints').add({
      'booking_id': bookingId,
      'subject': safeSubject,
      'reason': reason.trim(),
      'customer_id': user.uid,
      'provider_id': providerId,
      'service_title': serviceTitle,
      if (evidenceImageBase64 != null && evidenceImageBase64.trim().isNotEmpty)
        'evidence_image_base64': evidenceImageBase64,
      'status': 'Open',
      'admin_response': null,
      'created_at': FieldValue.serverTimestamp(),
    });

    final adminUid = await getAdminUid();
    if (adminUid != null) {
      await sendNotification(
        adminUid,
        isWarrantyRework ? 'New 7-Day Warranty Claim' : 'New Dispute / Complaint',
        '${isWarrantyRework ? 'Warranty rework' : 'Complaint'} filed for "${serviceTitle.isNotEmpty ? serviceTitle : bookingId}": $safeSubject',
        'complaint',
        {'complaintId': docRef.id, 'bookingId': bookingId},
      );
    }
    if (providerId.trim().isNotEmpty) {
      await sendNotification(
        providerId.trim(),
        isWarrantyRework ? '7-Day Warranty Rework Requested' : 'New Dispute Filed',
        '${isWarrantyRework ? 'Customer requested free warranty rework' : 'Customer filed a complaint'} on "${serviceTitle.isNotEmpty ? serviceTitle : 'your booking'}".',
        'complaint',
        {'complaintId': docRef.id, 'bookingId': bookingId},
      );
    }
  }

  /// Stream complaints where current user is the filer (bounded query)
  Stream<List<Complaint>> getMyComplaints({int limit = 50}) {
    final user = _auth.currentUser;
    if (user == null) return Stream.value([]);

    return _firestore
        .collection('complaints')
        .where('customer_id', isEqualTo: user.uid)
        .limit(limit)
        .snapshots()
        .map((snap) {
      final list = snap.docs
          .map((doc) => Complaint.fromJson(doc.data(), docId: doc.id))
          .toList();
      list.sort((a, b) => (b.createdAt ?? DateTime(0)).compareTo(a.createdAt ?? DateTime(0)));
      return list;
    });
  }

  /// Stream complaints filed against services of a specific provider (bounded query)
  Stream<List<Complaint>> getProviderComplaints({String? providerId, int limit = 50}) {
    final uid = providerId ?? _auth.currentUser?.uid;
    if (uid == null || uid.isEmpty) return Stream.value([]);

    return _firestore
        .collection('complaints')
        .where('provider_id', isEqualTo: uid)
        .limit(limit)
        .snapshots()
        .map((snap) {
      final list = snap.docs
          .map((doc) => Complaint.fromJson(doc.data(), docId: doc.id))
          .toList();
      list.sort((a, b) => (b.createdAt ?? DateTime(0)).compareTo(a.createdAt ?? DateTime(0)));
      return list;
    });
  }

  Future<void> _releaseBookingSlot(Map<String, dynamic>? data) async {
    if (data == null) return;
    final serviceId = data['serviceId']?.toString() ?? '';
    final scheduledDate = data['scheduledDate']?.toString() ?? '';
    final scheduledTime = data['scheduledTime']?.toString() ?? '';
    if (serviceId.isEmpty || scheduledDate.isEmpty || scheduledTime.isEmpty) return;
    final slotId = _buildSlotDocId(serviceId, scheduledDate, scheduledTime);
    try {
      await _firestore.collection(bookedSlotsCollection).doc(slotId).delete();
    } catch (_) {}
  }

  /// Delete a booking by ID and release its reserved slot
  Future<void> deleteBooking(String bookingId) async {
    try {
      final docRef = _firestore.collection('bookings').doc(bookingId);
      final snap = await docRef.get();
      await _releaseBookingSlot(snap.data());
      await docRef.delete();
    } catch (e) {
      debugPrint("Error deleting booking: $e");
      rethrow;
    }
  }

  /// Update booking status and notify relevant party (releases slot if Cancelled)
  Future<void> updateBookingStatus(String bookingId, String newStatus) async {
    try {
      final docRef = _firestore.collection('bookings').doc(bookingId);
      final snap = await docRef.get();
      final data = snap.data();
      final isCancellingPaid = newStatus.toLowerCase() == 'cancelled' &&
          AppValidators.isPaidBookingForRefund(
            paymentStatus: data?['paymentStatus']?.toString(),
            paymentMethod: data?['paymentMethod']?.toString(),
            bookingStatus: data?['bookingStatus']?.toString(),
          );

      await docRef.update({
        'bookingStatus': newStatus,
        if (isCancellingPaid) 'paymentStatus': 'Refund Requested',
      });
      if (snap.exists && data != null) {
        if (newStatus.toLowerCase() == 'cancelled') {
          await _releaseBookingSlot(data);
        }
        if (isCancellingPaid) {
          final adminUid = await getAdminUid();
          if (adminUid != null) {
            await sendNotification(
              adminUid,
              'Paid Booking Cancelled — Refund Review',
              'Booking "${data['title'] ?? bookingId}" was cancelled after payment. Review and issue refund in Admin Portal.',
              'complaint',
              {'bookingId': bookingId},
            );
          }
        }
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

  /// Reschedule an existing booking to a new date and time slot with slot conflict protection
  Future<void> rescheduleBooking({
    required String bookingId,
    required String newDate,
    required String newTimeSlot,
    required String serviceTitle,
    String? providerId,
  }) async {
    final user = _auth.currentUser;
    if (user == null) throw Exception("User not authenticated.");

    final bookingRef = _firestore.collection('bookings').doc(bookingId);
    final snap = await bookingRef.get();
    if (!snap.exists) throw Exception("Booking not found.");
    final data = snap.data()!;

    if (!AppValidators.canRescheduleBooking(
      data['bookingStatus']?.toString(),
      data['jobStage']?.toString(),
    )) {
      throw Exception("Cannot reschedule a booking that is already in progress, completed, or cancelled.");
    }

    final serviceId = data['serviceId']?.toString() ?? '';
    final targetProvider = providerId ?? data['providerId']?.toString() ?? '';
    final oldDate = data['scheduledDate']?.toString() ?? '';
    final oldTime = data['scheduledTime']?.toString() ?? '';
    final oldSlotKey = (serviceId.isNotEmpty && oldDate.isNotEmpty && oldTime.isNotEmpty)
        ? _buildSlotDocId(serviceId, oldDate, oldTime)
        : '';

    DateTime? parsedDate;
    try {
      parsedDate = DateFormat('dd MMM yyyy').parseStrict(newDate);
    } catch (_) {}

    String? newSlotCreated;
    if (serviceId.isNotEmpty) {
      final svcSnap = await _firestore.collection(servicesCollection).doc(serviceId).get();
      if (svcSnap.exists && svcSnap.data() != null) {
        final svc = svcSnap.data()!;
        final availableDays = svc['available_days']?.toString();
        final timeRange = svc['time_range']?.toString();
        if (parsedDate != null) {
          if (!AppValidators.isWithinAvailableDays(availableDays, parsedDate)) {
            throw Exception("Provider does not operate on the selected day ($availableDays).");
          }
          final slotDt = AppValidators.parseSlotDateTime(parsedDate, newTimeSlot);
          if (slotDt == null || !AppValidators.isFutureSlot(slotDt)) {
            throw Exception("Please select a future time slot.");
          }
          if (!AppValidators.isWithinWorkingHours(timeRange, slotDt)) {
            throw Exception("Selected slot falls outside provider working hours ($timeRange).");
          }
        }
      }

      final newSlotKey = _buildSlotDocId(serviceId, newDate, newTimeSlot);
      if (newSlotKey != oldSlotKey) {
        final existingSlot = await _firestore.collection(bookedSlotsCollection).doc(newSlotKey).get();
        if (existingSlot.exists) {
          throw Exception("Selected time slot is already booked. Please choose another time.");
        }
        await _firestore.collection(bookedSlotsCollection).doc(newSlotKey).set({
          'serviceId': serviceId,
          'providerId': targetProvider,
          'userId': user.uid,
          'scheduledDate': newDate,
          'scheduledTime': newTimeSlot,
          'bookingId': bookingId,
          'bookedAt': FieldValue.serverTimestamp(),
        });
        newSlotCreated = newSlotKey;
      }
    }

    try {
      await bookingRef.update({
        'scheduledDate': newDate,
        'scheduledTime': newTimeSlot,
        'isRescheduled': true,
        'rescheduledAt': FieldValue.serverTimestamp(),
      });
    } catch (e) {
      if (newSlotCreated != null) {
        try {
          await _firestore.collection(bookedSlotsCollection).doc(newSlotCreated).delete();
        } catch (_) {}
      }
      rethrow;
    }

    if (oldSlotKey.isNotEmpty &&
        _buildSlotDocId(serviceId, newDate, newTimeSlot) != oldSlotKey) {
      await _releaseBookingSlot(data);
    }

    if (targetProvider.trim().isNotEmpty) {
      await sendNotification(
        targetProvider,
        'Booking Rescheduled',
        'Customer rescheduled booking for "$serviceTitle" to $newDate at $newTimeSlot.',
        'reschedule',
        {'bookingId': bookingId},
      );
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

  /// Complete payment for a pending booking with double-payment, frequency, dynamic promo & wallet credit
  Future<void> completeBookingPayment({
    required String bookingId,
    required String method,
    String? transactionRef,
    String? senderAccount,
    String? promoCode,
    bool useWalletCredit = false,
  }) async {
    final user = _auth.currentUser;
    if (user == null) throw Exception("User not logged in");
    if (bookingId.trim().isEmpty) {
      throw Exception("Missing booking reference for payment.");
    }

    final bookingRef = _firestore.collection('bookings').doc(bookingId);
    final bookingSnap = await bookingRef.get();
    if (!bookingSnap.exists || bookingSnap.data() == null) {
      throw Exception("Booking not found.");
    }
    final bData = bookingSnap.data()!;
    if (bData['userId'] != user.uid) {
      throw Exception("You can only pay for your own bookings.");
    }

    final currentStatus = (bData['bookingStatus'] ?? 'Pending').toString();
    final currentStatusLower = currentStatus.trim().toLowerCase();
    final paymentStatusLower = (bData['paymentStatus'] ?? '').toString().trim().toLowerCase();
    final payableStatus = currentStatusLower == 'pending' ||
        (currentStatusLower == 'confirmed' && paymentStatusLower != 'paid');
    if (!payableStatus) {
      throw Exception("This booking is already $currentStatus and cannot be paid again.");
    }

    // Guard against duplicate transaction rows for the same booking (bounded query)
    final existingTx = await _firestore
        .collection('transactions')
        .where('userId', isEqualTo: user.uid)
        .limit(500)
        .get();
    final alreadyPaid = existingTx.docs.any(
      (doc) => doc.data()['bookingId'] == bookingId && (doc.data()['status']?.toString().toLowerCase() ?? '') == 'completed',
    );
    if (alreadyPaid) {
      throw Exception("Payment has already been recorded for this booking.");
    }

    final verifiedTitle = bData['title']?.toString() ?? 'Service';
    final verifiedPrice = bData['price']?.toString() ?? '0';
    final verifiedProviderId = bData['providerId']?.toString() ?? '';

    final baseGross = AppValidators.extractNumericPrice(verifiedPrice);
    final freqDisc = double.tryParse((bData['frequencyDiscount'] ?? 0).toString()) ??
        AppValidators.calculateFrequencyDiscount(
          frequency: bData['frequency']?.toString(),
          grossAmount: baseGross,
        );
    final afterFreq = (baseGross - freqDisc) > 0 ? (baseGross - freqDisc) : 0.0;

    final promoService = PromoWalletService(firestore: _firestore, auth: _auth, firestoreService: this);
    final promoRes = await promoService.resolvePromoForCheckout(
      rawCode: promoCode ?? '',
      grossAmount: afterFreq,
    );
    if (promoRes.isValid) {
      final priorBookings = await _firestore
          .collection('bookings')
          .where('userId', isEqualTo: user.uid)
          .limit(50)
          .get();
      final redeemCheck = AppValidators.canRedeemPromoCode(
        rawCode: promoRes.code,
        userBookings: priorBookings.docs
            .where((d) => d.id != bookingId)
            .map((d) => (
                  promoCode: d.data()['promoCode']?.toString(),
                  status: (d.data()['bookingStatus'] ?? 'Pending').toString(),
                )),
      );
      if (!redeemCheck.allowed) {
        throw Exception(redeemCheck.reason ?? 'Promo code cannot be applied to this booking.');
      }
      if (promoRes.firstOrderOnly &&
          priorBookings.docs.any((d) {
            if (d.id == bookingId) return false;
            final st = (d.data()['bookingStatus'] ?? '').toString().trim().toLowerCase();
            return st == 'active' || st == 'confirmed' || st == 'completed';
          })) {
        throw Exception('${promoRes.code} is only valid on your first paid booking.');
      }
    }
    final afterPromo = promoRes.isValid
        ? ((afterFreq - promoRes.discountAmount) > 0 ? (afterFreq - promoRes.discountAmount) : 0.0)
        : afterFreq;

    final adminUid = await getAdminUid();
    final isCashOnService = method.trim().toLowerCase() == 'cash on service';
    final effectivePaymentStatus = isCashOnService ? 'Pending Cash' : 'Paid';
    final txStatus = isCashOnService ? 'Pending' : 'Completed';
    final userRef = _firestore.collection('users').doc(user.uid);
    final txRef = _firestore.collection('transactions').doc();

    final split = await _firestore.runTransaction<({double gross, double adminFee, double providerNet})>((tx) async {
      final liveBookingSnap = await tx.get(bookingRef);
      if (!liveBookingSnap.exists || liveBookingSnap.data() == null) {
        throw Exception('Booking no longer exists.');
      }
      final liveData = liveBookingSnap.data()!;
      if (liveData['userId'] != user.uid) {
        throw Exception('Unauthorized payment attempt.');
      }
      final livePayStatus = (liveData['paymentStatus'] ?? '').toString().trim().toLowerCase();
      if (livePayStatus == 'paid') {
        throw Exception('This booking is already paid.');
      }

      double walletUsed = 0.0;
      double currentWalletBal = 0.0;
      if (useWalletCredit && afterPromo > 0) {
        final uSnap = await tx.get(userRef);
        currentWalletBal = double.tryParse((uSnap.data()?['walletBalance'] ?? 0).toString()) ?? 0.0;
        if (currentWalletBal > 0) {
          walletUsed = currentWalletBal > afterPromo ? afterPromo : currentWalletBal;
        }
      }

      final effectiveGross = (afterPromo - walletUsed) > 0 ? (afterPromo - walletUsed) : 0.0;
      final hasAnyDiscount = freqDisc > 0 || promoRes.isValid || walletUsed > 0;
      final effectiveAmountStr = hasAnyDiscount ? effectiveGross.toStringAsFixed(0) : verifiedPrice;
      final split = AppValidators.calculateCommissionSplit(effectiveGross);

      if (walletUsed > 0) {
        tx.update(userRef, {'walletBalance': currentWalletBal - walletUsed});
      }

      final existingOtp = (liveData['startOtp'] ?? '').toString().trim();
      final startOtp = existingOtp.length == 4 ? existingOtp : JobLifecycleService.generateStartOtp();

      tx.update(bookingRef, {
        'bookingStatus': 'Active',
        'paymentStatus': effectivePaymentStatus,
        'paymentMethod': method,
        'startOtp': startOtp,
        if ((liveData['jobStage'] ?? '').toString().trim().isEmpty) 'jobStage': 'Confirmed',
        if (freqDisc > 0) 'frequencyDiscount': freqDisc,
        if (promoRes.isValid) 'promoCode': promoRes.code,
        if (promoRes.isValid) 'discountAmount': promoRes.discountAmount,
        if (walletUsed > 0) 'walletDiscount': walletUsed,
        if (transactionRef != null && transactionRef.trim().isNotEmpty) 'transactionRef': transactionRef.trim(),
        if (senderAccount != null && senderAccount.trim().isNotEmpty) 'senderAccount': senderAccount.trim(),
        if (!isCashOnService) 'paidAt': FieldValue.serverTimestamp(),
      });

      tx.set(
        txRef,
        TransactionModel(
          id: txRef.id,
          title: '$verifiedTitle ($method)',
          amount: effectiveAmountStr,
          timestamp: DateTime.now(),
          status: txStatus,
          userId: user.uid,
          providerId: verifiedProviderId,
          bookingId: bookingId,
          grossAmount: split.gross,
          platformFee: split.adminFee,
          providerEarning: split.providerNet,
          commissionRate: AppValidators.platformCommissionRate,
          adminUid: adminUid,
          transactionRef: transactionRef?.trim(),
          paymentMethod: method,
        ).toJson(),
      );

      // Record 10% platform commission immediately for verified online payments (COD settles on job completion)
      if (split.adminFee > 0 && !isCashOnService) {
        tx.set(_firestore.collection('admin_commissions').doc(bookingId), {
          'bookingId': bookingId,
          'serviceTitle': verifiedTitle,
          'customerId': user.uid,
          'providerId': verifiedProviderId,
          'adminUid': adminUid ?? 'default',
          'grossAmount': split.gross,
          'commissionRate': AppValidators.platformCommissionRate,
          'platformFee': split.adminFee,
          'providerEarning': split.providerNet,
          'paymentMethod': method,
          if (transactionRef != null && transactionRef.trim().isNotEmpty) 'transactionRef': transactionRef.trim(),
          if (senderAccount != null && senderAccount.trim().isNotEmpty) 'senderAccount': senderAccount.trim(),
          'status': 'Credited',
          'createdAt': FieldValue.serverTimestamp(),
        });
      }
      return split;
    });

    if (verifiedProviderId.trim().isNotEmpty) {
      await sendNotification(
        verifiedProviderId,
        isCashOnService ? 'Cash Booking Confirmed' : 'Payment Received!',
        isCashOnService
            ? 'Customer confirmed Cash on Service (PKR ${split.gross.toStringAsFixed(0)}) for "$verifiedTitle". Collect cash upon completion.'
            : 'Customer paid PKR ${split.gross.toStringAsFixed(0)} via $method${transactionRef != null ? ' (Ref: $transactionRef)' : ''} for "$verifiedTitle". '
                'Your 90% share: PKR ${split.providerNet.toStringAsFixed(0)} (10% Admin fee: PKR ${split.adminFee.toStringAsFixed(0)}).',
        'payment',
        {'bookingId': bookingId},
      );
    }

    if (adminUid != null && split.adminFee > 0 && !isCashOnService) {
      await sendNotification(
        adminUid,
        '10% Commission Credited',
        'PKR ${split.adminFee.toStringAsFixed(0)} (10% of PKR ${split.gross.toStringAsFixed(0)}) added to Admin ledger for "$verifiedTitle"${transactionRef != null ? ' (Ref: $transactionRef)' : ''}.',
        'commission',
        {'bookingId': bookingId},
      );
    }
  }

  /// Stream transactions scoped strictly to current user (bounded to avoid huge queries at scale)
  Stream<List<TransactionModel>> getTransactions({int limit = 250}) {
    final user = _auth.currentUser;
    if (user == null) return const Stream.empty();

    late StreamController<List<TransactionModel>> controller;
    StreamSubscription<QuerySnapshot<Map<String, dynamic>>>? subCustomer;
    StreamSubscription<QuerySnapshot<Map<String, dynamic>>>? subProvider;
    final Map<String, TransactionModel> custMap = {};
    final Map<String, TransactionModel> provMap = {};

    void emitSorted() {
      if (controller.isClosed) return;
      final merged = <String, TransactionModel>{
        ...custMap,
        ...provMap,
      };
      final list = merged.values.toList()
        ..sort((a, b) => b.timestamp.compareTo(a.timestamp));
      controller.add(list);
    }

    controller = StreamController<List<TransactionModel>>(
      onListen: () {
        subCustomer = _firestore
            .collection('transactions')
            .where('userId', isEqualTo: user.uid)
            .limit(limit)
            .snapshots()
            .listen(
          (snap) {
            custMap.clear();
            for (final doc in snap.docs) {
              custMap[doc.id] = TransactionModel.fromJson(doc.data(), doc.id);
            }
            emitSorted();
          },
          onError: controller.addError,
        );

        subProvider = _firestore
            .collection('transactions')
            .where('providerId', isEqualTo: user.uid)
            .limit(limit)
            .snapshots()
            .listen(
          (snap) {
            provMap.clear();
            for (final doc in snap.docs) {
              provMap[doc.id] = TransactionModel.fromJson(doc.data(), doc.id);
            }
            emitSorted();
          },
          onError: controller.addError,
        );
      },
      onCancel: () async {
        await subCustomer?.cancel();
        await subProvider?.cancel();
      },
    );

    return controller.stream;
  }

  // --- Feedback System ---

  /// Save feedback (preventing duplicates per booking), update service rating, and notify provider
  Future<void> saveFeedback(FeedbackModel feedback) async {
    if (feedback.imageBase64 != null && feedback.imageBase64!.length > maxBase64Chars) {
      throw Exception('Feedback image is too large. Please choose a smaller image under 500 KB.');
    }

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

    await _recalculateServiceRating(feedback.serviceId, lastFeedbackId: feedbackRef.id);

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

  /// Recalculate and persist average star rating on a Service document
  Future<void> _recalculateServiceRating(String serviceId, {String? lastFeedbackId}) async {
    if (serviceId.trim().isEmpty) return;
    try {
      final serviceFeedbacks = await _firestore
          .collection('feedbacks')
          .where('service_id', isEqualTo: serviceId)
          .get();
      if (serviceFeedbacks.docs.isNotEmpty) {
        final total = serviceFeedbacks.docs.fold<double>(
          0,
          (acc, d) => acc + (double.tryParse(d.data()['rating']?.toString() ?? '0') ?? 0),
        );
        final avg = double.parse((total / serviceFeedbacks.docs.length).toStringAsFixed(1));
        await _firestore
            .collection(servicesCollection)
            .doc(serviceId)
            .update({
              'rating': avg,
              if (lastFeedbackId != null && lastFeedbackId.trim().isNotEmpty)
                'last_feedback_id': lastFeedbackId.trim(),
            });
      }
    } catch (e) {
      debugPrint("Error updating service rating: $e");
    }
  }

  /// Allow Customer to edit their own review's rating & comment and refresh average score
  Future<void> updateMyFeedback(
    String feedbackId, {
    required double rating,
    required String comment,
    required String serviceId,
  }) async {
    final clamped = rating.clamp(1, 5).toInt();
    await _firestore.collection('feedbacks').doc(feedbackId).update({
      'rating': clamped,
      'comment': comment.trim(),
    });
    await _recalculateServiceRating(serviceId, lastFeedbackId: feedbackId);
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

  /// Stream feedbacks for a specific service (bounded query)
  Stream<List<FeedbackModel>> getServiceFeedbacks(String serviceId, {int limit = 50}) {
    if (serviceId.trim().isEmpty) return Stream.value([]);
    return _firestore
        .collection('feedbacks')
        .where('service_id', isEqualTo: serviceId)
        .limit(limit)
        .snapshots()
        .map((snapshot) {
      final list = snapshot.docs
          .map((doc) => FeedbackModel.fromJson(doc.data(), docId: doc.id))
          .toList();
      list.sort((a, b) => (b.createdAt ?? DateTime(0)).compareTo(a.createdAt ?? DateTime(0)));
      return list;
    });
  }

  /// Stream feedbacks submitted by current Customer (bounded query)
  Stream<List<FeedbackModel>> getCustomerFeedbacks({int limit = 50}) {
    final user = _auth.currentUser;
    if (user == null) return const Stream.empty();
    return _firestore
        .collection('feedbacks')
        .where('customer_id', isEqualTo: user.uid)
        .limit(limit)
        .snapshots()
        .map((snapshot) {
      final list = snapshot.docs
          .map((doc) => FeedbackModel.fromJson(doc.data(), docId: doc.id))
          .toList();
      list.sort((a, b) => (b.createdAt ?? DateTime(0)).compareTo(a.createdAt ?? DateTime(0)));
      return list;
    });
  }

  /// Stream feedbacks for a provider or all (bounded query)
  Stream<List<FeedbackModel>> getFeedbacks({String? providerId, int limit = 50}) {
    if (providerId != null && providerId.trim().isEmpty) {
      return Stream.value([]);
    }
    Query query = _firestore.collection('feedbacks');

    if (providerId != null && providerId.trim().isNotEmpty) {
      query = query.where('provider_id', isEqualTo: providerId.trim());
    }

    return query.limit(limit).snapshots().map((snapshot) {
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
