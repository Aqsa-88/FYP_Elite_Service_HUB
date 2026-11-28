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
      debugPrint("🔐 Starting signup process...");
      debugPrint("📧 Email: $email");
      debugPrint("👤 Name: $name");
      debugPrint("📱 Phone: $phone");
      debugPrint("🎭 Role: $role");

      // 1. Create User in Auth
      debugPrint("🔥 Creating Firebase Auth user...");
      UserCredential userCredential =
          await _auth.createUserWithEmailAndPassword(
        email: email,
        password: password,
      );
      await userCredential.user?.updateDisplayName(name);
      try {
        await userCredential.user?.sendEmailVerification();
      } catch (e) {
        debugPrint("Verification email skipped/rate-limited: $e");
      }
      debugPrint("✅ Firebase Auth user created: ${userCredential.user!.uid}");

      // 2. Save User Details in Firestore (rollback Auth user if Firestore write fails)
      debugPrint("💾 Saving user details to Firestore...");
      try {
        await _firestore.collection('users').doc(userCredential.user!.uid).set({
          'uid': userCredential.user!.uid,
          'name': name,
          'email': email,
          'phone': phone,
          'role': role,
          'isSuspended': false,
          'createdAt': FieldValue.serverTimestamp(),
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

  /// Get User Role from Firestore
  Future<String?> getUserRole(String uid) async {
    try {
      DocumentSnapshot doc =
          await _firestore.collection('users').doc(uid).get();
      if (doc.exists && doc.data() != null) {
        return doc.get('role') as String?;
      }
      return null;
    } catch (e) {
      debugPrint("Error fetching user role: $e");
      return null;
    }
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
        return 'Wrong password provided.';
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
