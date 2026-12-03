import 'package:cloud_firestore/cloud_firestore.dart';
import '../models/service_model.dart';
import '../utils/validators.dart';

typedef AppVersionGateStatus = ({
  bool blocked,
  bool maintenanceMode,
  bool forceUpdate,
  String message,
  String minVersion,
  String latestVersion,
  String paymentMode,
});

/// Production-readiness & infrastructure service bridging local/sandbox mode with cloud scaling features:
/// Remote version/maintenance gate (#50), GPS city/coordinate distance calculation (#41),
/// search keyword tokenization (#48), and payment/notification config (#37, #42).
class InfraReadinessService {
  InfraReadinessService({FirebaseFirestore? firestore}) : _db = firestore;
  final FirebaseFirestore? _db;

  FirebaseFirestore get _firestore => _db ?? FirebaseFirestore.instance;

  static const String currentAppVersion = '1.0.0';

  /// City centroid coordinates (lat, lon) enabling "Within X km" discovery filter across major cities.
  static const Map<String, ({double lat, double lon})> cityCoordinates = {
    'lahore': (lat: 31.5204, lon: 74.3587),
    'islamabad': (lat: 33.6844, lon: 73.0479),
    'rawalpindi': (lat: 33.5651, lon: 73.0169),
    'karachi': (lat: 24.8607, lon: 67.0011),
    'faisalabad': (lat: 31.4504, lon: 73.1350),
    'multan': (lat: 30.1575, lon: 71.5249),
    'peshawar': (lat: 34.0151, lon: 71.5249),
    'quetta': (lat: 30.1798, lon: 66.9750),
    'sialkot': (lat: 32.4945, lon: 74.5229),
    'gujranwala': (lat: 32.1877, lon: 74.1945),
    'hyderabad': (lat: 25.3960, lon: 68.3578),
    'bahawalpur': (lat: 29.3544, lon: 71.6911),
    'sargodha': (lat: 32.0740, lon: 72.6861),
    'abbottabad': (lat: 34.1688, lon: 73.2215),
    'mardan': (lat: 34.1986, lon: 72.0404),
    'sukkur': (lat: 27.7052, lon: 68.8574),
  };

  /// Display-cased city names available in discovery city selectors.
  static List<String> get supportedCityNames => cityCoordinates.keys
      .map((c) => '${c[0].toUpperCase()}${c.substring(1)}')
      .toList();

  /// Returns true when every word in [query] matches title, category, location, or description.
  static bool matchesAllSearchTokens(ServiceModel service, String query) {
    final cleaned = query.trim().toLowerCase();
    if (cleaned.isEmpty) return true;
    final tokens = cleaned
        .split(RegExp(r'\s+'))
        .where((t) => t.isNotEmpty)
        .toList();
    if (tokens.isEmpty) return true;
    final haystack =
        '${service.title} ${service.categoryId} ${service.location} ${service.description}'
            .toLowerCase();
    return tokens.every(haystack.contains);
  }

  /// Picks the most specific search token (>= 2 chars, capped at 12) for Firestore `arrayContains`.
  static String primarySearchToken(String query) {
    final words = query
        .trim()
        .toLowerCase()
        .split(RegExp(r'[^a-z0-9]+'))
        .where((w) => w.length >= 2)
        .toList();
    if (words.isEmpty) return '';
    words.sort((a, b) => b.length.compareTo(a.length));
    final best = words.first;
    return best.length > 12 ? best.substring(0, 12) : best;
  }

  /// Computes distance (km) from a reference city hub to [service] using explicit GPS coordinates
  /// or city centroid fallback. Returns `null` if neither resolves cleanly.
  static double? serviceDistanceKm({
    required ServiceModel service,
    required String referenceCity,
  }) {
    final cityKey = referenceCity.trim().toLowerCase();
    final ref = cityCoordinates[cityKey];
    if (ref == null) return null;

    double? targetLat = service.latitude;
    double? targetLon = service.longitude;

    if (targetLat == null || targetLon == null) {
      final locLower = service.location.trim().toLowerCase();
      for (final entry in cityCoordinates.entries) {
        if (locLower.contains(entry.key)) {
          targetLat = entry.value.lat;
          targetLon = entry.value.lon;
          break;
        }
      }
    }

    if (targetLat == null || targetLon == null) return null;
    return AppValidators.haversineDistanceKm(
      ref.lat,
      ref.lon,
      targetLat,
      targetLon,
    );
  }

  /// Generates normalized lowercase search prefix tokens (for 500K-scale Firestore `arrayContains` queries).
  static List<String> buildSearchKeywords(
    String title,
    String category,
    String location,
  ) {
    final tokens = <String>{};
    final combined = '$title $category $location'.toLowerCase();
    for (final word in combined.split(RegExp(r'[^a-z0-9]+'))) {
      if (word.length < 2) continue;
      tokens.add(word);
      for (var len = 3; len <= word.length && len <= 12; len++) {
        tokens.add(word.substring(0, len));
      }
    }
    return tokens.take(30).toList();
  }

  /// Evaluates an `app_config/mobile` document against [currentVersion].
  static AppVersionGateStatus evaluateVersionGate(
    Map<String, dynamic>? cfg, {
    String currentVersion = currentAppVersion,
  }) {
    if (cfg == null) {
      return (
        blocked: false,
        maintenanceMode: false,
        forceUpdate: false,
        message: '',
        minVersion: currentVersion,
        latestVersion: currentVersion,
        paymentMode: 'sandbox',
      );
    }

    final maintenance = cfg['maintenanceMode'] == true;
    final forceUpdateFlag = cfg['forceUpdate'] == true;
    final minVer = (cfg['minVersion'] ?? currentVersion).toString().trim();
    final latestVer = (cfg['latestVersion'] ?? minVer).toString().trim();
    final needsUpdate = forceUpdateFlag && AppValidators.isVersionLower(currentVersion, minVer);
    final paymentMode = (cfg['paymentMode'] ?? 'sandbox').toString();
    final rawMsg = (cfg['maintenanceMessage'] ?? cfg['updateMessage'] ?? '').toString().trim();

    final msg = maintenance
        ? (rawMsg.isNotEmpty
            ? rawMsg
            : 'Elite Services Hub is undergoing scheduled maintenance. Please check back shortly.')
        : (needsUpdate
            ? (rawMsg.isNotEmpty
                ? rawMsg
                : 'A newer version ($latestVer) is required to continue safely.')
            : rawMsg);

    return (
      blocked: maintenance || needsUpdate,
      maintenanceMode: maintenance,
      forceUpdate: needsUpdate,
      message: msg,
      minVersion: minVer,
      latestVersion: latestVer,
      paymentMode: paymentMode,
    );
  }

  Future<AppVersionGateStatus> fetchAppConfigGate() async {
    try {
      final doc = await _firestore.collection('app_config').doc('mobile').get();
      return evaluateVersionGate(doc.data());
    } catch (_) {
      return evaluateVersionGate(null);
    }
  }
}
