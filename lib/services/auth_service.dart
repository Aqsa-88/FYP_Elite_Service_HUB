import 'dart:convert';
import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:flutter/widgets.dart';
import 'package:shared_preferences/shared_preferences.dart';
import '../utils/validators.dart';
import 'cart_service.dart';
import 'firestore_service.dart';

class AuthService {
  final FirebaseAuth _auth = FirebaseAuth.instance;
  final FirebaseFirestore _firestore = FirebaseFirestore.instance;

  static const int maxFailedLoginAttempts = 5;
  static const Duration loginLockoutDuration = Duration(seconds: 30);
  static const Duration verificationResendCooldown = Duration(seconds: 45);
  static const String _loginGuardPrefsKey = 'auth_login_guard_v1';
  static final Map<String, ({int failures, DateTime? lockedUntil})> _loginGuard = {};
  static DateTime? _lastVerificationEmailSentAt;

  /// Hydrates persisted login lockout state from SharedPreferences so restarts cannot bypass lockouts.
  static Future<void> hydrateLoginGuard({DateTime? now}) async {
    try {
      final prefs = await SharedPreferences.getInstance();
      final raw = prefs.getString(_loginGuardPrefsKey);
      if (raw == null || raw.isEmpty) return;
      final decoded = jsonDecode(raw);
      if (decoded is! Map) return;
      final current = now ?? DateTime.now();
      for (final entry in decoded.entries) {
        final key = entry.key.toString().trim().toLowerCase();
        final val = entry.value;
        if (key.isEmpty || val is! Map) continue;
        final failures = int.tryParse((val['failures'] ?? 0).toString()) ?? 0;
        final lockMs = int.tryParse((val['lockedUntilMs'] ?? '').toString());
        final lockDt = lockMs != null ? DateTime.fromMillisecondsSinceEpoch(lockMs) : null;
        if (lockDt != null && !lockDt.isAfter(current)) {
          continue;
        }
        if (failures > 0 || lockDt != null) {
          _loginGuard[key] = (failures: failures, lockedUntil: lockDt);
        }
      }
    } catch (_) {}
  }

  static Future<void> _saveLoginGuard() async {
    try {
      final prefs = await SharedPreferences.getInstance();
      final payload = <String, Map<String, dynamic>>{
        for (final entry in _loginGuard.entries)
          entry.key: {
            'failures': entry.value.failures,
            if (entry.value.lockedUntil != null)
              'lockedUntilMs': entry.value.lockedUntil!.millisecondsSinceEpoch,
          },
      };
      await prefs.setString(_loginGuardPrefsKey, jsonEncode(payload));
    } catch (_) {}
  }

  /// Clears in-memory login guard (useful in tests).
  static void resetLoginGuardMemory() {
    _loginGuard.clear();
  }

  /// Returns remaining brute-force lockout seconds for [email], or 0 if allowed.
  static int remainingLockoutSeconds(String email, {DateTime? now}) {
    final key = email.trim().toLowerCase();
    final state = _loginGuard[key];
    if (state == null || state.lockedUntil == null) return 0;
    final diff = state.lockedUntil!.difference(now ?? DateTime.now()).inSeconds;
    if (diff <= 0) {
      _loginGuard.remove(key);
      _saveLoginGuard();
      return 0;
    }
    return diff;
  }

  /// Tracks failed sign-in attempts per email and locks temporarily after 5 failures.
  static void recordFailedLogin(String email, {DateTime? now}) {
    final key = email.trim().toLowerCase();
    if (key.isEmpty) return;
    final current = _loginGuard[key];
    final nextFailures = (current?.failures ?? 0) + 1;
    final lockTime = nextFailures >= maxFailedLoginAttempts
        ? (now ?? DateTime.now()).add(loginLockoutDuration)
        : null;
    _loginGuard[key] = (
      failures: nextFailures >= maxFailedLoginAttempts ? 0 : nextFailures,
      lockedUntil: lockTime,
    );
    _saveLoginGuard();
  }

  /// Clears failure history for [email] after a successful login.
  static void clearFailedLogins(String email) {
    _loginGuard.remove(email.trim().toLowerCase());
    _saveLoginGuard();
  }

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
      final cleanEmail = email.trim();
      final cleanPhone = phone.trim();
      if (!allowedSignupRoles.contains(safeRole)) {
        throw Exception('Invalid account role selected.');
      }
      if (!AppValidators.isValidEmail(cleanEmail)) {
        throw 'Please enter a valid email address.';
      }
      if (!AppValidators.isStrongPassword(password)) {
        throw 'Password must be at least 8 characters and include both letters and numbers.';
      }
      if (cleanPhone.replaceAll(RegExp(r'\D'), '').length < 7) {
        throw 'Please enter a valid phone number.';
      }

      // 1. Create User in Auth
      UserCredential userCredential =
          await _auth.createUserWithEmailAndPassword(
        email: cleanEmail,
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
        final newUid = userCredential.user!.uid;
        await _firestore.collection('public_profiles').doc(newUid).set({
          'uid': newUid,
          'name': name.trim(),
          'role': safeRole,
          if (newUid.length >= 6)
            'referralCode': 'ELITE-${newUid.substring(0, 6).toUpperCase()}',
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

  /// Sign In with Email and Password (with brute-force cooldown guard)
  Future<UserCredential> signIn({
    required String email,
    required String password,
  }) async {
    final cleanEmail = email.trim();
    if (!AppValidators.isValidEmail(cleanEmail)) {
      throw 'Please enter a valid email address.';
    }
    if (password.isEmpty) {
      throw 'Please enter your password.';
    }
    await hydrateLoginGuard();
    final waitSec = remainingLockoutSeconds(cleanEmail);
    if (waitSec > 0) {
      throw 'Too many failed login attempts. Please wait $waitSec seconds and try again.';
    }

    try {
      debugPrint("🔐 Attempting Firebase Auth sign in for $cleanEmail...");
      final result = await _auth.signInWithEmailAndPassword(
        email: cleanEmail,
        password: password,
      );
      clearFailedLogins(cleanEmail);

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
              if (uid.length >= 6)
                'referralCode': 'ELITE-${uid.substring(0, 6).toUpperCase()}',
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
      recordFailedLogin(cleanEmail);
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

  /// Complete Firestore profile creation/repair when `users/{uid}` is missing or has an empty/legacy role.
  Future<void> completeExistingUserProfile({
    required String uid,
    required String name,
    required String email,
    String phone = '',
    required String role,
  }) async {
    final safeRole = role.toLowerCase().contains('provider') ? 'ServiceProvider' : 'Customer';
    final safeName = name.trim().isNotEmpty ? name.trim() : email.split('@').first;
    final userRef = _firestore.collection('users').doc(uid);
    final existing = await userRef.get();
    if (!existing.exists || existing.data() == null) {
      await userRef.set({
        'uid': uid,
        'name': safeName,
        'email': email.trim(),
        'phone': phone.trim(),
        'role': safeRole,
        'isSuspended': false,
        'createdAt': FieldValue.serverTimestamp(),
      });
    } else {
      await userRef.update({
        'role': safeRole,
        if ((existing.data()?['name'] ?? '').toString().trim().isEmpty) 'name': safeName,
      });
    }
    await _firestore.collection('public_profiles').doc(uid).set({
      'uid': uid,
      'name': safeName,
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
    final cleanEmail = email.trim();
    if (!AppValidators.isValidEmail(cleanEmail)) {
      throw 'Please enter a valid email address.';
    }
    try {
      await _auth.sendPasswordResetEmail(email: cleanEmail);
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
    if (!AppValidators.isStrongPassword(newPassword)) {
      throw 'New password must be at least 8 characters and include both letters and numbers.';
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

  /// Resend verification email with client-side anti-spam cooldown
  Future<void> resendEmailVerification() async {
    final user = _auth.currentUser;
    if (user == null) throw 'No signed-in user found.';
    final now = DateTime.now();
    if (_lastVerificationEmailSentAt != null) {
      final elapsed = now.difference(_lastVerificationEmailSentAt!);
      if (elapsed < verificationResendCooldown) {
        final left = (verificationResendCooldown - elapsed).inSeconds;
        throw 'Please wait $left seconds before requesting another verification email.';
      }
    }
    await user.sendEmailVerification();
    _lastVerificationEmailSentAt = now;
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

  /// Sign Out (clears local multi-service cart to prevent cross-account leakage)
  Future<void> signOut() async {
    try {
       // Set status to offline BEFORE signing out
       await FirestoreService().updateUserStatus(false);
    } catch (e) {
      debugPrint("Error updating offline status: $e");
    }
    try {
      await CartService.instance.clear();
    } catch (_) {}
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
