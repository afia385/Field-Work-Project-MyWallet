import 'package:cloud_firestore/cloud_firestore.dart';

enum TransactionType { income, expense }

class ExpenseModel {
  final String? id;
  final String title;
  final double amount;
  final TransactionType type;
  final String category;
  final String? note;
  final DateTime date;
  final String userId;

  ExpenseModel({
    this.id,
    required this.title,
    required this.amount,
    required this.type,
    required this.category,
    this.note,
    required this.date,
    required this.userId,
  });

  Map<String, dynamic> toMap() {
    return {
      'title': title,
      'amount': amount,
      'type': type.name,
      'category': category,
      'note': note ?? '',
      'date': Timestamp.fromDate(date),
      'userId': userId,
    };
  }

  factory ExpenseModel.fromMap(Map<String, dynamic> map, String docId) {
    return ExpenseModel(
      id: docId,
      title: map['title'] ?? '',
      amount: (map['amount'] as num).toDouble(),
      type: map['type'] == 'income'
          ? TransactionType.income
          : TransactionType.expense,
      category: map['category'] ?? 'Other',
      note: map['note'],
      date: (map['date'] as Timestamp).toDate(),
      userId: map['userId'] ?? '',
    );
  }

  ExpenseModel copyWith({
    String? id,
    String? title,
    double? amount,
    TransactionType? type,
    String? category,
    String? note,
    DateTime? date,
    String? userId,
  }) {
    return ExpenseModel(
      id: id ?? this.id,
      title: title ?? this.title,
      amount: amount ?? this.amount,
      type: type ?? this.type,
      category: category ?? this.category,
      note: note ?? this.note,
      date: date ?? this.date,
      userId: userId ?? this.userId,
    );
  }
}