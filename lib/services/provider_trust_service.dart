import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'firestore_service.dart';

class ProviderTrustSummary {
  final String kycStatus; // None | Pending | Verified | Rejected
  final String? kycSkillTitle;
  final List<String> portfolioImages;

  const ProviderTrustSummary({
    this.kycStatus = 'None',
    this.kycSkillTitle,
    this.portfolioImages = const [],
  });

  bool get isKycVerified => kycStatus.toLowerCase() == 'verified';
}

/// Manages Provider KYC verification, work portfolio photos (max 3), and trust tiers.
class ProviderTrustService {
  ProviderTrustService({
    FirebaseFirestore? firestore,
    FirebaseAuth? auth,
    FirestoreService? firestoreService,
  })  : _firestore = firestore ?? FirebaseFirestore.instance,
        _auth = auth ?? FirebaseAuth.instance,
        _firestoreService = firestoreService ?? FirestoreService();

  final FirebaseFirestore _firestore;
  final FirebaseAuth _auth;
  final FirestoreService _firestoreService;

  static const int maxPortfolioPhotos = 3;

  /// Computes a marketplace tier badge based on verified KYC status and customer rating.
  static ({String label, bool isGold}) computeProviderTier({
    required double rating,
    required bool kycVerified,
  }) {
    if (kycVerified && rating >= 4.5) {
      return (label: 'Gold Pro • KYC Verified', isGold: true);
    }
    if (kycVerified) {
      return (label: 'KYC Verified Partner', isGold: false);
    }
    if (rating >= 4.0) {
      return (label: 'Rising Star Partner', isGold: false);
    }
    return (label: 'Service Partner', isGold: false);
  }

  /// Submits CNIC last-4 digits, skill title, and compressed ID/certificate image for Admin review.
  Future<void> submitKyc({
    required String cnicLast4,
    required String skillTitle,
    required String docBase64,
  }) async {
    final user = _auth.currentUser;
    if (user == null) throw Exception('User not authenticated.');
    final cleanLast4 = cnicLast4.trim();
    if (!RegExp(r'^\d{4}$').hasMatch(cleanLast4)) {
      throw Exception('Enter exactly the last 4 digits of your CNIC.');
    }
    if (skillTitle.trim().length < 2) {
      throw Exception('Enter your primary trade / skill title.');
    }
    if (docBase64.trim().isEmpty) {
      throw Exception('Please upload a compressed CNIC or certificate image.');
    }
    if (docBase64.length > 700000) {
      throw Exception('Document image is too large. Please pick a smaller image.');
    }

    final batch = _firestore.batch();
    batch.set(_firestore.collection('users').doc(user.uid), {
      'kycStatus': 'Pending',
      'kycCnicLast4': cleanLast4,
      'kycSkillTitle': skillTitle.trim(),
      'kycDocBase64': docBase64,
      'kycSubmittedAt': FieldValue.serverTimestamp(),
    }, SetOptions(merge: true));

    batch.set(_firestore.collection('public_profiles').doc(user.uid), {
      'kycStatus': 'Pending',
      'kycSkillTitle': skillTitle.trim(),
    }, SetOptions(merge: true));
    await batch.commit();

    final adminUid = await _firestoreService.getAdminUid();
    if (adminUid != null) {
      await _firestoreService.sendNotification(
        adminUid,
        'New Provider KYC Request',
        'A provider (${skillTitle.trim()}) submitted CNIC verification.',
        'kyc',
        {'providerId': user.uid},
      );
    }
  }

  /// Adds a compressed work sample photo (up to 3 total) to Provider portfolio.
  Future<List<String>> addPortfolioPhoto(String base64Img, List<String> currentPhotos) async {
    final user = _auth.currentUser;
    if (user == null) throw Exception('User not authenticated.');
    if (currentPhotos.length >= maxPortfolioPhotos) {
      throw Exception('Maximum $maxPortfolioPhotos portfolio photos allowed.');
    }
    if (base64Img.trim().isEmpty || base64Img.length > 700000) {
      throw Exception('Photo is invalid or too large. Please choose a smaller photo.');
    }
    final updated = [...currentPhotos, base64Img];
    await _savePortfolio(user.uid, updated);
    return updated;
  }

  Future<List<String>> removePortfolioPhoto(int index, List<String> currentPhotos) async {
    final user = _auth.currentUser;
    if (user == null) throw Exception('User not authenticated.');
    if (index < 0 || index >= currentPhotos.length) return currentPhotos;
    final updated = [...currentPhotos]..removeAt(index);
    await _savePortfolio(user.uid, updated);
    return updated;
  }

  Future<void> _savePortfolio(String uid, List<String> images) async {
    final batch = _firestore.batch();
    batch.set(_firestore.collection('users').doc(uid), {
      'portfolioImages': images,
    }, SetOptions(merge: true));
    batch.set(_firestore.collection('public_profiles').doc(uid), {
      'portfolioImages': images,
    }, SetOptions(merge: true));
    await batch.commit();
  }

  Future<ProviderTrustSummary> fetchSummary(String providerId) async {
    if (providerId.trim().isEmpty) return const ProviderTrustSummary();
    try {
      final pub = await _firestore.collection('public_profiles').doc(providerId).get();
      if (pub.exists && pub.data() != null) {
        return _parseSummary(pub.data()!);
      }
    } catch (_) {}
    if (_auth.currentUser?.uid == providerId) {
      try {
        final usr = await _firestore.collection('users').doc(providerId).get();
        if (usr.exists && usr.data() != null) {
          return _parseSummary(usr.data()!);
        }
      } catch (_) {}
    }
    return const ProviderTrustSummary();
  }

  ProviderTrustSummary _parseSummary(Map<String, dynamic> data) {
    final rawList = data['portfolioImages'];
    final photos = rawList is List
        ? rawList.map((e) => e.toString()).where((s) => s.isNotEmpty).toList()
        : <String>[];
    return ProviderTrustSummary(
      kycStatus: (data['kycStatus'] ?? 'None').toString(),
      kycSkillTitle: data['kycSkillTitle']?.toString(),
      portfolioImages: photos,
    );
  }
}
