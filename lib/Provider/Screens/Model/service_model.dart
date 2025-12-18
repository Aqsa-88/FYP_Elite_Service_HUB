// import 'package:cloud_firestore/cloud_firestore.dart';
//
// class Service{
//   final String? id;
//   final String category;
//   final String title;
//   final String price;
//   final String priceType;
//   final String location;
//   final String description;
//   final String? imagePath;
//   final String? imageUrl;
//   final String? account;
//   final String? date;
//   final DateTime createdAt;
//
//   Service({
//     this.id,
//     required this.category,
//     required this.title,
//     required this.price,
//     required this.priceType,
//     required this.location,
//     required this.description,
//     this.imageUrl,
//     this.imagePath,
//     this.account,
//     this.date,
//
//     required this.createdAt,
//   });
//
//   // Convert to JSON for Firestore
//   Map<String, dynamic> toJson() {
//     return {
//       'category': category,
//       'title': title,
//       'price': price,
//       'priceType': priceType,
//       'location': location,
//       'description': description,
//       'imageUrl': imageUrl,
//       'createdAt': FieldValue.serverTimestamp(),
//     };
//   }
//
//   // Convert Firestore doc to model
//   factory Service.fromDocument(DocumentSnapshot doc) {
//     final data = doc.data() as Map<String, dynamic>;
//     return Service(
//       id: doc.id,
//       category: data['category'] ?? '',
//       title: data['title'] ?? '',
//       price: data['price'] ?? '',
//       priceType: data['priceType'] ?? '',
//       location: data['location'] ?? '',
//       description: data['description'] ?? '',
//       imageUrl: data['imageUrl'],
//       createdAt: (data['createdAt'] as Timestamp?)?.toDate() ?? DateTime.now(),
//     );
//   }
// }
//
// class Service {
//   final String category;
//   final String title;
//   final String price;
//   final String priceType;
//   final String location;
//   final String description;
//   final String? imagePath;
//   final String? account;
//   final String? date;
//   // Local path or Placeholder ID
//
//   Service({
//     required this.category,
//     required this.title,
//     required this.price,
//     required this.priceType,
//     required this.location,
//     required this.description,
//     this.imagePath,
//     this.account,
//     this.date,
//   });
// }
// lib/models/service_model.dart

// file: Model/service_model.dart
class Service {
  final String id;
  final String category;
  final String title;
  final String price;
  final String priceType;
  final String location;
  final String description;
  final String? imagePath;
  final String? account;
  final String? date;

  Service({
    required this.id,
    required this.category,
    required this.title,
    required this.price,
    required this.priceType,
    required this.location,
    required this.description,
    this.imagePath,
    this.account,
    this.date,
  });

  factory Service.fromJson(Map<String, dynamic> json) {
    return Service(
      id: json['id']?.toString() ?? json['Id']?.toString() ?? DateTime.now().millisecondsSinceEpoch.toString(),
      category: json['category'] ?? json['Category'] ?? '',
      title: json['title'] ?? json['Title'] ?? '',
      price: json['price']?.toString() ?? json['Price']?.toString() ?? '',
      priceType: json['priceType'] ?? json['PriceType'] ?? '',
      location: json['location'] ?? json['Location'] ?? '',
      description: json['description'] ?? json['Description'] ?? '',
      imagePath: json['imageUrl'] ?? json['ImageUrl'] ?? json['imagePath'],
      account: json['account'] ?? json['Account'],
      date: json['date'] ?? json['Date'],
    );
  }

  Map<String, dynamic> toJson() => {
    'id': id,
    'category': category,
    'title': title,
    'price': price,
    'priceType': priceType,
    'location': location,
    'description': description,
    'imagePath': imagePath,
    'account': account,
    'date': date,
  };

  String get formattedPrice => 'PKR $price / $priceType';
}

//
// class Service {
//   final String category;
//   final String title;
//   final String price;
//   final String priceType;
//   final String location;
//   final String description;
//   final String? imagePath;
//   final String? account;
//   final String? date;
//
//   Service({
//     required this.category,
//     required this.title,
//     required this.price,
//     required this.priceType,
//     required this.location,
//     required this.description,
//     this.imagePath,
//     this.account,
//     this.date,
//   });
//
//   String get formattedPrice => 'PKR $price / $priceType';
// }