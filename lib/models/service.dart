// lib/models/service.dart
class Service {
  final String title, price, location, imagePath, contact, accountNo, description;
  final double rating;
  final String? timeRange;

  Service({
    required this.title,
    required this.price,
    required this.location,
    required this.rating,
    required this.imagePath,
    required this.contact,
    required this.accountNo,
    required this.description,
    this.timeRange,
  });
}// TODO Implement this library.