class TontineModel {
  final int id;
  final String name;
  final String description;
  final double amount;
  final String frequency;
  final DateTime startDate;
  final DateTime? endDate;
  final int maxMembers;
  final int createdBy;
  final String status;
  final int currentMembers;
  final String userRole;
  final String uniqueCode;
  final double balance;
  final String drawType;
  final String? nextPaymentDate; // Nouvelle propriété

  TontineModel({
    required this.id,
    required this.name,
    required this.description,
    required this.amount,
    required this.frequency,
    required this.startDate,
    this.endDate,
    required this.maxMembers,
    required this.createdBy,
    required this.status,
    required this.currentMembers,
    required this.userRole,
    required this.uniqueCode,
    required this.balance,
    required this.drawType,
    this.nextPaymentDate,
  });

  factory TontineModel.fromJson(Map<String, dynamic> json) {
    return TontineModel(
      id: int.parse(json['id'].toString()),
      name: json['name'] ?? '',
      description: json['description'] ?? '',
      amount: double.parse(json['amount'].toString()),
      frequency: json['frequency'] ?? 'monthly',
      startDate: DateTime.parse(json['start_date']),
      endDate:
          json['end_date'] != null ? DateTime.parse(json['end_date']) : null,
      maxMembers: int.parse(json['max_members'].toString()),
      createdBy: int.parse(json['created_by'].toString()),
      status: json['status'] ?? 'active',
      currentMembers: int.parse(json['current_members']?.toString() ?? '0'),
      userRole: json['user_role'] ?? 'Membre',
      uniqueCode: json['unique_code'] ?? '',
      balance: double.parse(json['balance']?.toString() ?? '0.0'),
      drawType: json['draw_type'] ?? 'random',
      nextPaymentDate: json['next_payment_date'],
    );
  }

  Map<String, dynamic> toJson() {
    return {
      'id': id,
      'name': name,
      'description': description,
      'amount': amount,
      'frequency': frequency,
      'start_date': startDate.toIso8601String().split('T')[0],
      'end_date': endDate?.toIso8601String().split('T')[0],
      'max_members': maxMembers,
      'created_by': createdBy,
      'status': status,
      'unique_code': uniqueCode,
    };
  }

  String get frequencyText {
    switch (frequency) {
      case 'daily':
        return 'Quotidien';
      case 'weekly':
        return 'Hebdo';
      case 'monthly':
        return 'Mensuel';
      default:
        return frequency;
    }
  }

  String get statusText {
    switch (status) {
      case 'active':
        return 'Active';
      case 'completed':
        return 'Terminé';
      case 'cancelled':
        return 'Annulé';
      default:
        return status;
    }
  }

  String get formattedAmount {
    return '${amount.toStringAsFixed(0)} CFA';
  }

  String get membersText {
    return '$currentMembers/$maxMembers membres';
  }
}
