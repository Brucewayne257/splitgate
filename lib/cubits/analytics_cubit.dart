import 'dart:async';
import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:equatable/equatable.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import '../models/models.dart';
import '../utils/balance_calculator.dart';

class AnalyticsState extends Equatable {
  final List<ExpenseModel> allExpenses;
  final Map<String, GroupModel> groupMap;
  final UserLimits limits;
  final double myWeeklySpend;
  final double myMonthlySpend;
  final double totalOwedToMe;
  final double totalIOwe;
  final Map<String, double> categoryTotals;

  const AnalyticsState({
    this.allExpenses = const [],
    this.groupMap = const {},
    this.limits = const UserLimits(),
    this.myWeeklySpend = 0.0,
    this.myMonthlySpend = 0.0,
    this.totalOwedToMe = 0.0,
    this.totalIOwe = 0.0,
    this.categoryTotals = const {},
  });

  @override
  List<Object?> get props => [
        allExpenses,
        groupMap,
        limits,
        myWeeklySpend,
        myMonthlySpend,
        totalOwedToMe,
        totalIOwe,
        categoryTotals,
      ];
}

class AnalyticsCubit extends Cubit<AnalyticsState> {
  final FirebaseFirestore _db = FirebaseFirestore.instance;
  final Map<String, StreamSubscription> _expenseSubs = {};
  final Map<String, List<ExpenseModel>> _expensesByGroup = {};
  Map<String, GroupModel> _groupMap = {};
  StreamSubscription? _limitSub;
  String _userEmail = '';
  UserLimits _limits = const UserLimits();

  AnalyticsCubit() : super(const AnalyticsState());

  void initForUser(String email) {
    final clean = email.toLowerCase().trim();
    if (_userEmail == clean && _limitSub != null) return;
    _userEmail = clean;
    _limitSub?.cancel();

    _limitSub = _db.collection('users').doc(clean).snapshots().listen((doc) {
      if (doc.exists && doc.data() != null) {
        final data = doc.data()!;
        _limits = UserLimits(
          weeklyLimit: (data['weeklyLimit'] as num? ?? 3000).toDouble(),
          monthlyLimit: (data['monthlyLimit'] as num? ?? 12000).toDouble(),
        );
      }
      _recompute();
    });
  }

  void syncGroups(List<GroupModel> groups) {
    _groupMap = {for (final g in groups) g.id: g};
    final activeIds = _groupMap.keys.toSet();

    // Remove subscriptions for groups no longer present
    final removed = _expenseSubs.keys.where((id) => !activeIds.contains(id)).toList();
    for (final id in removed) {
      _expenseSubs[id]?.cancel();
      _expenseSubs.remove(id);
      _expensesByGroup.remove(id);
    }

    // Add listeners for new groups
    for (final g in groups) {
      if (!_expenseSubs.containsKey(g.id)) {
        _expenseSubs[g.id] = _db
            .collection('groups')
            .doc(g.id)
            .collection('expenses')
            .snapshots()
            .listen((snap) {
          _expensesByGroup[g.id] = snap.docs.map(ExpenseModel.fromDoc).toList();
          _recompute();
        });
      }
    }
    _recompute();
  }

  Future<void> saveLimits({
    required double weeklyLimit,
    required double monthlyLimit,
  }) async {
    if (_userEmail.isEmpty) return;
    await _db.collection('users').doc(_userEmail).set({
      'weeklyLimit': weeklyLimit,
      'monthlyLimit': monthlyLimit,
    }, SetOptions(merge: true));
  }

  void _recompute() {
    final now = DateTime.now();
    final weekAgo = now.subtract(const Duration(days: 7));
    final monthStart = DateTime(now.year, now.month, 1);

    final all = <ExpenseModel>[];
    double weekly = 0.0;
    double monthly = 0.0;
    double owedToMe = 0.0;
    double iOwe = 0.0;
    final catMap = <String, double>{};

    for (final entry in _groupMap.entries) {
      final group = entry.value;
      final groupExpenses = _expensesByGroup[group.id] ?? [];
      all.addAll(groupExpenses);

      final netBalances = BalanceCalculator.computeNetBalances(
        members: group.members,
        expenses: groupExpenses,
      );
      final myBal = netBalances[_userEmail] ?? 0.0;
      if (myBal > 0.01) {
        owedToMe += myBal;
      } else if (myBal < -0.01) {
        iOwe += myBal.abs();
      }

      for (final exp in groupExpenses) {
        if (exp.isSettlement) continue;
        final myShare = exp.splits[_userEmail] ?? 0.0;
        if (myShare <= 0) continue;

        if (!exp.createdAt.isBefore(weekAgo)) {
          weekly += myShare;
        }
        if (!exp.createdAt.isBefore(monthStart)) {
          monthly += myShare;
          catMap[exp.category] = (catMap[exp.category] ?? 0.0) + myShare;
        }
      }
    }

    all.sort((a, b) => b.createdAt.compareTo(a.createdAt));

    emit(AnalyticsState(
      allExpenses: all,
      groupMap: Map.unmodifiable(_groupMap),
      limits: _limits,
      myWeeklySpend: double.parse(weekly.toStringAsFixed(2)),
      myMonthlySpend: double.parse(monthly.toStringAsFixed(2)),
      totalOwedToMe: double.parse(owedToMe.toStringAsFixed(2)),
      totalIOwe: double.parse(iOwe.toStringAsFixed(2)),
      categoryTotals: catMap,
    ));
  }

  @override
  Future<void> close() {
    _limitSub?.cancel();
    for (final sub in _expenseSubs.values) {
      sub.cancel();
    }
    return super.close();
  }
}