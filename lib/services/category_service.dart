import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:elite_services_hub/constants/app_categories.dart';

/// Streams Admin-managed categories from Firestore `categories`, falling back cleanly
/// to [AppCategories.serviceCategories] when the collection has not been seeded yet.
class CategoryService {
  CategoryService({FirebaseFirestore? firestore}) : _db = firestore;

  final FirebaseFirestore? _db;
  FirebaseFirestore get _firestore => _db ?? FirebaseFirestore.instance;

  /// Pure merger/resolver for category snapshots (unit-testable without Firebase).
  static List<String> resolveActiveNames(
    List<Map<String, dynamic>> docs, {
    List<String> defaults = AppCategories.serviceCategories,
  }) {
    if (docs.isEmpty) return List<String>.from(defaults);

    final active = <String>[];
    for (final d in docs) {
      final isActive = d['isActive'] != false;
      final name = (d['name'] ?? '').toString().trim();
      if (isActive && name.isNotEmpty && !active.any((x) => x.toLowerCase() == name.toLowerCase())) {
        active.add(name);
      }
    }
    return active;
  }

  /// Asset mapping for known category tiles on CustomerDashboard; new Admin categories
  /// cleanly render with an icon card when no bundled image matches.
  static String? assetForCategory(String name) {
    final lower = name.trim().toLowerCase();
    if (lower.contains('real estate')) return 'assets/images/booking1.png';
    if (lower.contains('car rental')) return 'assets/images/booking2.png';
    if (lower.contains('house rental')) return 'assets/images/booking3.png';
    if (lower.contains('photo')) return 'assets/images/booking4.png';
    if (lower.contains('cafe') || lower.contains('restaurant')) return 'assets/images/booking5.png';
    if (lower.contains('flight')) return 'assets/images/booking6.png';
    if (lower.contains('visa')) return 'assets/images/aroplan.jpeg';
    if (lower.contains('tour')) return 'assets/images/bannerpic.png';
    return null;
  }

  Stream<List<String>> streamActiveCategories() {
    return _firestore.collection('categories').limit(100).snapshots().map((snap) {
      final raw = snap.docs.map((d) => d.data()).toList();
      return resolveActiveNames(raw);
    });
  }
}
