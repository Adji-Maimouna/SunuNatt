class TransactionModel {
  final int id;
  final int tontineId;
  final int userId;
  final double amount;
  final String type;
  final DateTime date;
  final String status;
  final String? description;
  final String? userName;
  final String? tontineName;

  TransactionModel({
    required this.id,
    required this.tontineId,
    required this.userId,
    required this.amount,
    required this.type,
    required this.date,
    required this.status,
    this.description,
    this.userName,
    this.tontineName,
  });

  factory TransactionModel.fromJson(Map<String, dynamic> json) {
    return TransactionModel(
      id: int.parse(json['id'].toString()),
      tontineId: int.parse(json['tontine_id'].toString()),
      userId: int.parse(json['user_id'].toString()),
      amount: double.parse(json['amount'].toString()),
      type: json['transaction_type'] ?? json['type'] ?? 'contribution',
      date: DateTime.parse(json['transaction_date'] ?? json['date']),
      status: json['status'] ?? 'completed',
      description: json['description'],
      userName: json['user_name'],
      tontineName: json['tontine_name'],
    );
  }

  Map<String, dynamic> toJson() {
    return {
      'tontine_id': tontineId,
      'user_id': userId,
      'amount': amount,
      'type': type,
      'description': description,
    };
  }

  String get typeText {
    switch (type) {
      case 'contribution':
        return 'Contribution';
      case 'payout':
        return 'Paiement';
      case 'penalty':
        return 'Pénalité';
      default:
        return type;
    }
  }

  String get formattedAmount {
    return '${amount.toStringAsFixed(0)} CFA';
  }

  String get formattedDate {
    return '${date.day}/${date.month}/${date.year}';
  }
}
