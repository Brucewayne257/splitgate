import 'dart:async';
import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:equatable/equatable.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import '../models/models.dart';
import '../utils/balance_calculator.dart';

abstract class ExpenseState extends Equatable {
  @override
  List<Object?> get props => [];
}

class ExpenseLoading extends ExpenseState {}

class ExpenseLoaded extends ExpenseState {
  final List<ExpenseModel> expenses;
  final Map<String, double> netBalances;
  final List<SimplifiedTransfer> simplifiedTransfers;
  final double totalGroupSpend;

  ExpenseLoaded({
    required this.expenses,
    required this.netBalances,
    required this.simplifiedTransfers,
    required this.totalGroupSpend,
  });

  @override
  List<Object?> get props =>
      [expenses, netBalances, simplifiedTransfers, totalGroupSpend];
}

class ExpenseError extends ExpenseState {
  final String message;
  ExpenseError(this.message);
  @override
  List<Object?> get props => [message];
}

class ExpenseCubit extends Cubit<ExpenseState> {
  final FirebaseFirestore _db = FirebaseFirestore.instance;
  StreamSubscription? _sub;

  ExpenseCubit() : super(ExpenseLoading());

  void watchGroupExpenses(GroupModel group) {
    _sub?.cancel();
    emit(ExpenseLoading());

    _sub = _db
        .collection('groups')
        .doc(group.id)
        .collection('expenses')
        .orderBy('createdAt', descending: true)
        .snapshots()
        .listen(
      (snap) {
        final expenses = snap.docs.map(ExpenseModel.fromDoc).toList();
        final netBalances = BalanceCalculator.computeNetBalances(
          members: group.members,
          expenses: expenses,
        );
        final simplified = BalanceCalculator.simplifyDebts(netBalances);
        final totalSpend = expenses
            .where((e) => !e.isSettlement)
            .fold<double>(0.0, (sum, e) => sum + e.amount);

        emit(ExpenseLoaded(
          expenses: expenses,
          netBalances: netBalances,
          simplifiedTransfers: simplified,
          totalGroupSpend: totalSpend,
        ));
      },
      onError: (e) => emit(ExpenseError(e.toString())),
    );
  }

  Future<void> addExpense({
    required String groupId,
    required String title,
    required double amount,
    required String paidByEmail,
    required String splitType,
    required Map<String, double> splits,
    String category = 'General',
    DateTime? dueDate,
    bool isSettlement = false,
  }) async {
    final expense = ExpenseModel(
      id: '',
      groupId: groupId,
      title: title.trim(),
      amount: amount,
      paidByEmail: paidByEmail.toLowerCase(),
      splitType: splitType,
      splits: splits,
      isSettlement: isSettlement,
      category: category,
      dueDate: dueDate,
      createdAt: DateTime.now(),
    );

    await _db
        .collection('groups')
        .doc(groupId)
        .collection('expenses')
        .add(expense.toMap());
  }

  Future<void> deleteExpense({
    required String groupId,
    required String expenseId,
  }) async {
    await _db
        .collection('groups')
        .doc(groupId)
        .collection('expenses')
        .doc(expenseId)
        .delete();
  }

  Future<void> recordSettlement({
    required String groupId,
    required String fromEmail,
    required String toEmail,
    required String fromName,
    required String toName,
    required double amount,
  }) async {
    await addExpense(
      groupId: groupId,
      title: 'Settlement: $fromName → $toName',
      amount: amount,
      paidByEmail: fromEmail,
      splitType: 'settlement',
      splits: {toEmail.toLowerCase(): amount},
      category: 'General',
      isSettlement: true,
    );
  }

  @override
  Future<void> close() {
    _sub?.cancel();
    return super.close();
  }
}