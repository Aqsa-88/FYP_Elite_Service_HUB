import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:flutter/widgets.dart';
import 'firestore_service.dart';

class AuthService {
  final FirebaseAuth _auth = FirebaseAuth.instance;
  final FirebaseFirestore _firestore = FirebaseFirestore.instance;

  // Stream of user changes
  Stream<User?> get authStateChanges => _auth.authStateChanges();

  // Get current user
  User? get currentUser => _auth.currentUser;

  /// Sign Up with Email, Password and save extra details to Firestore
  Future<void> signUp({
    required String email,
    required String password,
    required String name,
    required String phone,
    required String role,
  }) async {
    try {
      const allowedSignupRoles = {'Customer', 'ServiceProvider', 'Service Provider'};
      final safeRole = role.trim();
      if (!allowedSignupRoles.contains(safeRole)) {
        throw Exception('Invalid account role selected.');
      }

      // 1. Create User in Auth
      UserCredential userCredential =
          await _auth.createUserWithEmailAndPassword(
        email: email.trim(),
        password: password,
      );
      await userCredential.user?.updateDisplayName(name.trim());
      try {
        await userCredential.user?.sendEmailVerification();
      } catch (e) {
        debugPrint("Verification email skipped/rate-limited: $e");
      }

      // 2. Save User Details in Firestore (rollback Auth user if Firestore write fails)
      try {
        await _firestore.collection('users').doc(userCredential.user!.uid).set({
          'uid': userCredential.user!.uid,
          'name': name.trim(),
          'email': email.trim(),
          'phone': phone.trim(),
          'role': safeRole,
          'isSuspended': false,
          'createdAt': FieldValue.serverTimestamp(),
        });
        await _firestore.collection('public_profiles').doc(userCredential.user!.uid).set({
          'uid': userCredential.user!.uid,
          'name': name.trim(),
          'role': safeRole,
          'isOnline': true,
          'lastSeen': FieldValue.serverTimestamp(),
        }, SetOptions(merge: true));
      } catch (firestoreError) {
        try {
          await userCredential.user?.delete();
        } catch (_) {}
        rethrow;
      }
      debugPrint("✅ User details saved successfully!");
      
    } on FirebaseAuthException catch (e) {
      debugPrint("❌ AuthService Signup Error - Code: ${e.code}");
      debugPrint("❌ AuthService Signup Error - Message: ${e.message}");
      throw _handleAuthException(e);
    } catch (e) {
      debugPrint("❌ AuthService Signup Unknown Error: $e");
      throw 'An unknown error occurred: $e';
    }
  }

  /// Sign In with Email and Password
  Future<UserCredential> signIn({
    required String email,
    required String password,
  }) async {
    try {
      debugPrint("🔐 Starting login process...");
      debugPrint("📧 Email: $email");
      debugPrint("🔥 Attempting Firebase Auth sign in...");
      
      final result = await _auth.signInWithEmailAndPassword(
        email: email,
        password: password,
      );

      // Sync non-PII public profile (name, role, avatar, presence) for chat/service views
      try {
        final uid = result.user?.uid;
        if (uid != null) {
          final userDoc = await _firestore.collection('users').doc(uid).get();
          final uData = userDoc.data();
          if (uData != null) {
            await _firestore.collection('public_profiles').doc(uid).set({
              'uid': uid,
              'name': uData['name'] ?? result.user?.displayName ?? 'User',
              'role': uData['role'] ?? 'Customer',
              if (uData['profileImage'] != null) 'profileImage': uData['profileImage'],
              'isOnline': true,
              'lastSeen': FieldValue.serverTimestamp(),
            }, SetOptions(merge: true));
          }
        }
      } catch (e) {
        debugPrint("Public profile sync skipped: $e");
      }

      debugPrint("✅ Login successful! UID: ${result.user!.uid}");
      return result;
    } on FirebaseAuthException catch (e) {
      debugPrint("❌ Login Error - Code: ${e.code}");
      debugPrint("❌ Login Error - Message: ${e.message}");
      throw _handleAuthException(e);
    } catch (e) {
      debugPrint("❌ Login Unknown Error: $e");
      throw 'An unknown error occurred: $e';
    }
  }

  /// Normalize role labels safely across spacing/casing variants.
  static String normalizeRole(String? rawRole) {
    final cleaned = (rawRole ?? '').trim().toLowerCase();
    if (cleaned == 'customer') return 'customer';
    if (cleaned == 'serviceprovider' ||
        cleaned == 'service provider' ||
        cleaned == 'service_provider' ||
        cleaned == 'provider') {
      return 'serviceprovider';
    }
    if (cleaned == 'admin') return 'admin';
    return cleaned;
  }

  /// Complete Firestore profile creation for an already-authenticated user whose `users/{uid}` doc was missing.
  Future<void> completeExistingUserProfile({
    required String uid,
    required String name,
    required String email,
    String phone = '',
    required String role,
  }) async {
    final safeRole = role.toLowerCase().contains('provider') ? 'ServiceProvider' : 'Customer';
    await _firestore.collection('users').doc(uid).set({
      'uid': uid,
      'name': name.trim().isNotEmpty ? name.trim() : email.split('@').first,
      'email': email.trim(),
      'phone': phone.trim(),
      'role': safeRole,
      'isSuspended': false,
      'createdAt': FieldValue.serverTimestamp(),
    }, SetOptions(merge: true));
    await _firestore.collection('public_profiles').doc(uid).set({
      'uid': uid,
      'name': name.trim().isNotEmpty ? name.trim() : email.split('@').first,
      'role': safeRole,
      'isOnline': true,
      'lastSeen': FieldValue.serverTimestamp(),
    }, SetOptions(merge: true));
  }

  /// Fetch full role + suspension state in a single Firestore read without silently swallowing errors.
  Future<({Map<String, dynamic>? data, String? normalizedRole, bool isSuspended, String? error})> fetchProfileState(
    String uid,
  ) async {
    try {
      final doc = await _firestore.collection('users').doc(uid).get();
      if (!doc.exists || doc.data() == null) {
        return (data: null, normalizedRole: null, isSuspended: false, error: null);
      }
      final data = doc.data() as Map<String, dynamic>;
      final role = normalizeRole(data['role']?.toString());
      final suspended = data['isSuspended'] == true;
      return (data: data, normalizedRole: role, isSuspended: suspended, error: null);
    } on FirebaseException catch (e) {
      debugPrint("❌ Firestore Profile Fetch Error (${e.code}): ${e.message}");
      return (data: null, normalizedRole: null, isSuspended: false, error: e.message ?? e.code);
    } catch (e) {
      debugPrint("❌ Profile Fetch Unknown Error: $e");
      return (data: null, normalizedRole: null, isSuspended: false, error: e.toString());
    }
  }

  /// Get User Role from Firestore
  Future<String?> getUserRole(String uid) async {
    final state = await fetchProfileState(uid);
    return state.data?['role'] as String?;
  }

  /// Get Full User Details from Firestore
  Future<Map<String, dynamic>?> getUserDetails(String uid) async {
    try {
      DocumentSnapshot doc =
          await _firestore.collection('users').doc(uid).get();
      if (doc.exists && doc.data() != null) {
        return doc.data() as Map<String, dynamic>?;
      }
      return null;
    } catch (e) {
      debugPrint("Error fetching user details: $e");
      return null;
    }
  }

  /// Password Reset
  Future<void> sendPasswordResetEmail(String email) async {
    try {
      await _auth.sendPasswordResetEmail(email: email);
    } on FirebaseAuthException catch (e) {
      throw _handleAuthException(e);
    }
  }

  /// Change Password for currently signed-in user
  Future<void> changePassword({
    required String currentPassword,
    required String newPassword,
  }) async {
    final user = _auth.currentUser;
    if (user == null || user.email == null) {
      throw 'No signed-in user found.';
    }
    try {
      final cred = EmailAuthProvider.credential(
        email: user.email!,
        password: currentPassword,
      );
      await user.reauthenticateWithCredential(cred);
      await user.updatePassword(newPassword);
    } on FirebaseAuthException catch (e) {
      throw _handleAuthException(e);
    }
  }

  /// Fetch user suspension flag
  Future<bool> isUserSuspended(String uid) async {
    try {
      final doc = await _firestore.collection('users').doc(uid).get();
      if (doc.exists && doc.data() != null) {
        final data = doc.data() as Map<String, dynamic>;
        return data['isSuspended'] == true;
      }
      return false;
    } catch (e) {
      debugPrint("Error checking suspension status: $e");
      return false;
    }
  }

  /// Resend verification email
  Future<void> resendEmailVerification() async {
    final user = _auth.currentUser;
    if (user == null) throw 'No signed-in user found.';
    await user.sendEmailVerification();
  }

  /// Reload Firebase Auth user and return latest emailVerified flag
  Future<bool> refreshEmailVerificationStatus() async {
    final user = _auth.currentUser;
    if (user == null) return false;
    await user.reload();
    return _auth.currentUser?.emailVerified == true;
  }

  /// Permanently delete the currently signed-in account after re-authentication
  Future<void> deleteAccount({required String currentPassword}) async {
    final user = _auth.currentUser;
    if (user == null || user.email == null) {
      throw 'No signed-in user found.';
    }
    try {
      final cred = EmailAuthProvider.credential(
        email: user.email!,
        password: currentPassword,
      );
      await user.reauthenticateWithCredential(cred);
      await FirestoreService().cleanupBeforeAccountDeletion(user.uid);
      try {
        await _firestore.collection('public_profiles').doc(user.uid).delete();
      } catch (_) {}
      await _firestore.collection('users').doc(user.uid).delete();
      await user.delete();
    } on FirebaseAuthException catch (e) {
      throw _handleAuthException(e);
    }
  }

  /// Sign Out
  Future<void> signOut() async {
    try {
       // Set status to offline BEFORE signing out
       await FirestoreService().updateUserStatus(false);
    } catch (e) {
      debugPrint("Error updating offline status: $e");
    }
    await _auth.signOut();
  }

  // Helper to make error messages user-friendly
  String _handleAuthException(FirebaseAuthException e) {
    switch (e.code) {
      case 'user-not-found':
        return 'No user found for that email.';
      case 'wrong-password':
      case 'invalid-credential':
        return 'Invalid email or password.';
      case 'user-disabled':
        return 'This account has been disabled.';
      case 'too-many-requests':
        return 'Too many failed attempts. Please wait a few minutes and try again.';
      case 'network-request-failed':
        return 'Network error while reaching Firebase. Check your internet connection and retry.';
      case 'channel-error':
        return 'Please enter both a valid email and password.';
      case 'operation-not-allowed':
        return 'Email/Password sign-in is disabled in Firebase Console.';
      case 'requires-recent-login':
        return 'Please sign out and sign in again to complete this sensitive action.';
      case 'email-already-in-use':
        return 'The account already exists for that email.';
      case 'invalid-email':
        return 'The email address is not valid.';
      case 'weak-password':
        return 'The password provided is too weak.';
      default:
        return e.message ?? 'Authentication failed.';
    }
  }
}
