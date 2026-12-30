import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:equatable/equatable.dart';
import 'package:flutter/material.dart';

class ExpenseCategories {
  static const List<String> all = [
    'Dining',
    'Transit',
    'Stay',
    'Tickets',
    'General',
  ];

  static IconData iconFor(String category) {
    switch (category) {
      case 'Dining':
        return Icons.restaurant_rounded;
      case 'Transit':
        return Icons.local_taxi_rounded;
      case 'Stay':
        return Icons.hotel_rounded;
      case 'Tickets':
        return Icons.confirmation_number_rounded;
      default:
        return Icons.luggage_rounded;
    }
  }
}

class GroupMember extends Equatable {
  final String email;
  final String name;

  const GroupMember({required this.email, required this.name});

  Map<String, dynamic> toMap() => {
        'email': email.toLowerCase().trim(),
        'name': name.trim(),
      };

  factory GroupMember.fromMap(Map<String, dynamic> map) => GroupMember(
        email: (map['email'] ?? '').toString().toLowerCase(),
        name: (map['name'] ?? 'Crew').toString(),
      );

  @override
  List<Object?> get props => [email, name];
}

class GroupModel extends Equatable {
  final String id;
  final String name;
  final String flightCode; // Join ID e.g. SG-4829
  final String gate;
  final String passcode; // Self-join boarding passcode
  final String createdByEmail;
  final List<GroupMember> members;
  final List<String> memberEmails;
  final DateTime createdAt;
  final DateTime? deadline; // Settlement due date on calendar
  final double budgetLimit; // Optional Flight Fuel cap (0 = no cap)

  const GroupModel({
    required this.id,
    required this.name,
    required this.flightCode,
    required this.gate,
    this.passcode = '1234',
    required this.createdByEmail,
    required this.members,
    required this.memberEmails,
    required this.createdAt,
    this.deadline,
    this.budgetLimit = 0.0,
  });

  Map<String, dynamic> toMap() => {
        'name': name,
        'flightCode': flightCode.toUpperCase(),
        'gate': gate,
        'passcode': passcode,
        'createdByEmail': createdByEmail.toLowerCase(),
        'members': members.map((m) => m.toMap()).toList(),
        'memberEmails': memberEmails.map((e) => e.toLowerCase()).toList(),
        'createdAt': Timestamp.fromDate(createdAt),
        'deadline': deadline != null ? Timestamp.fromDate(deadline!) : null,
        'budgetLimit': budgetLimit,
      };

  factory GroupModel.fromDoc(DocumentSnapshot doc) {
    final data = doc.data() as Map<String, dynamic>;
    final rawMembers = (data['members'] as List<dynamic>? ?? []);
    return GroupModel(
      id: doc.id,
      name: data['name'] ?? 'Untitled Flight',
      flightCode: (data['flightCode'] ?? 'SG-101').toString().toUpperCase(),
      gate: data['gate'] ?? 'GATE A1',
      passcode: (data['passcode'] ?? '1234').toString(),
      createdByEmail: data['createdByEmail'] ?? '',
      members: rawMembers
          .map((m) => GroupMember.fromMap(Map<String, dynamic>.from(m)))
          .toList(),
      memberEmails: List<String>.from(data['memberEmails'] ?? []),
      createdAt: (data['createdAt'] as Timestamp?)?.toDate() ?? DateTime.now(),
      deadline: (data['deadline'] as Timestamp?)?.toDate(),
      budgetLimit: (data['budgetLimit'] as num? ?? 0).toDouble(),
    );
  }

  String nameForEmail(String email) {
    final found = members.where((m) => m.email == email.toLowerCase());
    return found.isNotEmpty ? found.first.name : email.split('@').first;
  }

  @override
  List<Object?> get props =>
      [id, name, flightCode, gate, passcode, members, deadline, budgetLimit];
}

class ExpenseModel extends Equatable {
  final String id;
  final String groupId;
  final String title;
  final double amount;
  final String paidByEmail;
  final String splitType;
  final Map<String, double> splits;
  final bool isSettlement;
  final String category;
  final DateTime? dueDate; // Optional per-expense settlement deadline
  final DateTime createdAt;

  const ExpenseModel({
    required this.id,
    required this.groupId,
    required this.title,
    required this.amount,
    required this.paidByEmail,
    required this.splitType,
    required this.splits,
    required this.isSettlement,
    this.category = 'General',
    this.dueDate,
    required this.createdAt,
  });

  Map<String, dynamic> toMap() => {
        'groupId': groupId,
        'title': title,
        'amount': amount,
        'paidByEmail': paidByEmail.toLowerCase(),
        'splitType': splitType,
        'splits': splits,
        'isSettlement': isSettlement,
        'category': category,
        'dueDate': dueDate != null ? Timestamp.fromDate(dueDate!) : null,
        'createdAt': Timestamp.fromDate(createdAt),
      };

  factory ExpenseModel.fromDoc(DocumentSnapshot doc) {
    final data = doc.data() as Map<String, dynamic>;
    final rawSplits = Map<String, dynamic>.from(data['splits'] ?? {});
    final parsedSplits = rawSplits.map(
      (k, v) => MapEntry(k.toLowerCase(), (v as num).toDouble()),
    );
    return ExpenseModel(
      id: doc.id,
      groupId: data['groupId'] ?? '',
      title: data['title'] ?? 'Expense',
      amount: (data['amount'] as num? ?? 0).toDouble(),
      paidByEmail: (data['paidByEmail'] ?? '').toString().toLowerCase(),
      splitType: data['splitType'] ?? 'equal',
      splits: parsedSplits,
      isSettlement: data['isSettlement'] ?? false,
      category: (data['category'] ?? 'General').toString(),
      dueDate: (data['dueDate'] as Timestamp?)?.toDate(),
      createdAt: (data['createdAt'] as Timestamp?)?.toDate() ?? DateTime.now(),
    );
  }

  @override
  List<Object?> get props =>
      [id, title, amount, paidByEmail, splits, isSettlement, category, dueDate];
}

class SimplifiedTransfer extends Equatable {
  final String fromEmail;
  final String toEmail;
  final double amount;

  const SimplifiedTransfer({
    required this.fromEmail,
    required this.toEmail,
    required this.amount,
  });

  @override
  List<Object?> get props => [fromEmail, toEmail, amount];
}

class UserLimits extends Equatable {
  final double weeklyLimit;
  final double monthlyLimit;

  const UserLimits({this.weeklyLimit = 3000.0, this.monthlyLimit = 12000.0});

  @override
  List<Object?> get props => [weeklyLimit, monthlyLimit];
}