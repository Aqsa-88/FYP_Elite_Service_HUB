import 'package:cloud_firestore/cloud_firestore.dart';

class TransactionModel {
  final String id;
  final String title;
  final String amount;
  final DateTime timestamp;
  final String status;
  final String userId;
  final String? providerId;
  final String? bookingId;
  final double? grossAmount;
  final double? platformFee;
  final double? providerEarning;
  final double? commissionRate;
  final String? adminUid;
  final String? transactionRef;
  final String? paymentMethod;
  final bool isTip;

  TransactionModel({
    required this.id,
    required this.title,
    required this.amount,
    required this.timestamp,
    required this.status,
    required this.userId,
    this.providerId,
    this.bookingId,
    this.grossAmount,
    this.platformFee,
    this.providerEarning,
    this.commissionRate,
    this.adminUid,
    this.transactionRef,
    this.paymentMethod,
    this.isTip = false,
  });

  factory TransactionModel.fromJson(Map<String, dynamic> json, String docId) {
    double? parseNum(dynamic val) {
      if (val == null) return null;
      return double.tryParse(val.toString());
    }

    final rawTs = json['timestamp'];
    return TransactionModel(
      id: docId,
      title: json['title'] ?? '',
      amount: json['amount']?.toString() ?? '',
      timestamp: rawTs is Timestamp ? rawTs.toDate() : DateTime.now(),
      status: json['status'] ?? 'Completed',
      userId: json['userId'] ?? '',
      providerId: json['providerId'],
      bookingId: json['bookingId'],
      grossAmount: parseNum(json['grossAmount']),
      platformFee: parseNum(json['platformFee']),
      providerEarning: parseNum(json['providerEarning']),
      commissionRate: parseNum(json['commissionRate']),
      adminUid: json['adminUid']?.toString(),
      transactionRef: json['transactionRef']?.toString(),
      paymentMethod: json['paymentMethod']?.toString(),
      isTip: json['isTip'] == true,
    );
  }

  Map<String, dynamic> toJson() => {
    'title': title,
    'amount': amount,
    'timestamp': FieldValue.serverTimestamp(),
    'status': status,
    'userId': userId,
    if (providerId != null) 'providerId': providerId,
    if (bookingId != null) 'bookingId': bookingId,
    if (grossAmount != null) 'grossAmount': grossAmount,
    if (platformFee != null) 'platformFee': platformFee,
    if (providerEarning != null) 'providerEarning': providerEarning,
    if (commissionRate != null) 'commissionRate': commissionRate,
    if (adminUid != null) 'adminUid': adminUid,
    if (transactionRef != null) 'transactionRef': transactionRef,
    if (paymentMethod != null) 'paymentMethod': paymentMethod,
    if (isTip) 'isTip': true,
  };
}
