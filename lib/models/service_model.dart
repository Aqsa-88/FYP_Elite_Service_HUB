import 'package:cloud_firestore/cloud_firestore.dart';

class ServiceModel {
  final String id;
  final String title;
  final String description;
  final String price;
  final String location;
  final String? approvedStatus;
  final bool isActive;
  final DateTime? createdDate;
  final String categoryId;
  final String providerId;
  final String? unitId;
  final String? availableDays;
  final int? minimumHr;
  final String? imageUrl;
  final String? imageBase64; // Base64 encoded image data
  final double rating;
  final String? timeRange;
  final String? accountNumber;
  final String? rejectionReason;
  final bool isFeatured;
  final int boostDays;
  final int requestedBoostDays;
  final DateTime? boostExpiresAt;
  final double? latitude;
  final double? longitude;

  ServiceModel({
    required this.id,
    required this.title,
    required this.description,
    required this.price,
    required this.location,
    this.approvedStatus,
    this.isActive = true,
    this.createdDate,
    required this.categoryId,
    required this.providerId,
    this.unitId,
    this.availableDays,
    this.minimumHr,
    this.imageUrl,
    this.imageBase64,
    this.rating = 0.0,
    this.timeRange,
    this.accountNumber,
    this.rejectionReason,
    this.isFeatured = false,
    this.boostDays = 0,
    this.requestedBoostDays = 0,
    this.boostExpiresAt,
    this.latitude,
    this.longitude,
  });

  factory ServiceModel.fromJson(Map<String, dynamic> json) {
    DateTime? parseDate(dynamic date) {
      if (date == null) return null;
      if (date is Timestamp) return date.toDate();
      if (date is String) return DateTime.tryParse(date);
      return null;
    }

    final rawActive = json['is_active'] ?? json['isActive'];
    final parsedActive = rawActive is bool
        ? rawActive
        : rawActive == null
            ? true
            : rawActive.toString().trim().toLowerCase() != 'false';

    return ServiceModel(
      id: json['service_id']?.toString() ?? json['id']?.toString() ?? '',
      title: json['title']?.toString() ?? '',
      description: json['description']?.toString() ?? '',
      price: json['price']?.toString() ?? '',
      location: json['location']?.toString() ?? '',
      approvedStatus: json['approved_status']?.toString() ?? json['approvedStatus']?.toString(),
      isActive: parsedActive,
      createdDate: parseDate(json['created_date'] ?? json['createdDate']),
      categoryId: json['category_id']?.toString() ?? json['categoryId']?.toString() ?? '',
      providerId: json['provider_id']?.toString() ?? json['providerId']?.toString() ?? '',
      unitId: json['unit_id']?.toString() ?? json['unitId']?.toString(),
      availableDays: (json['available_days'] ?? json['availableDays'])?.toString(),
      minimumHr: int.tryParse((json['minimum_hr'] ?? json['minimumHr'])?.toString() ?? ''),
      imageUrl: (json['image_url'] ?? json['imageUrl'] ?? json['imagePath'])?.toString(),
      imageBase64: (json['image_base64'] ?? json['imageBase64'])?.toString(),
      rating: double.tryParse(json['rating']?.toString() ?? '0') ?? 0.0,
      timeRange: (json['timeRange'] ?? json['time_range'])?.toString(),
      accountNumber: (json['account_number'] ?? json['accountNumber'])?.toString(),
      rejectionReason: json['rejection_reason']?.toString() ?? json['rejectionReason']?.toString(),
      isFeatured: json['is_featured'] == true || json['isFeatured'] == true,
      boostDays: int.tryParse((json['boost_days'] ?? json['boostDays'] ?? '0').toString()) ?? 0,
      requestedBoostDays: int.tryParse((json['requested_boost_days'] ?? json['requestedBoostDays'] ?? '0').toString()) ?? 0,
      boostExpiresAt: parseDate(json['boost_expires_at'] ?? json['boostExpiresAt']),
      latitude: double.tryParse((json['latitude'] ?? '').toString()),
      longitude: double.tryParse((json['longitude'] ?? '').toString()),
    );
  }

  bool isBoostActiveAt(DateTime now) {
    if (!isFeatured) return false;
    if (boostExpiresAt == null) return true;
    return boostExpiresAt!.isAfter(now);
  }

  bool get hasActiveBoost => isBoostActiveAt(DateTime.now());

  Map<String, dynamic> toJson() => {
    'service_id': id,
    'title': title,
    'description': description,
    'price': price,
    'location': location,
    'approved_status': approvedStatus,
    'is_active': isActive,
    'created_date': createdDate?.toIso8601String(),
    'category_id': categoryId,
    'provider_id': providerId,
    'unit_id': unitId,
    'available_days': availableDays,
    'minimum_hr': minimumHr,
    'image_url': imageUrl,
    'rating': rating,
    'time_range': timeRange,
    'account_number': accountNumber,
    'is_featured': isFeatured,
    'boost_days': boostDays,
    'requested_boost_days': requestedBoostDays,
    if (boostExpiresAt != null) 'boost_expires_at': boostExpiresAt!.toIso8601String(),
    if (latitude != null) 'latitude': latitude,
    if (longitude != null) 'longitude': longitude,
  };
}
