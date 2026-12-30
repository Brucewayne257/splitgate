import 'dart:math';
import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:intl/intl.dart';
import '../cubits/analytics_cubit.dart';
import '../models/models.dart';
import '../theme/app_theme.dart';

class AnalyticsScreen extends StatefulWidget {
  final String userEmail;
  final String currency;

  const AnalyticsScreen({
    super.key,
    required this.userEmail,
    required this.currency,
  });

  @override
  State<AnalyticsScreen> createState() => _AnalyticsScreenState();
}

class _AnalyticsScreenState extends State<AnalyticsScreen> {
  bool _isMonthly = false; // false = Weekly (7 days), true = Monthly (6 months)

  void _showEditLimitsDialog(UserLimits current) {
    final wCtrl = TextEditingController(text: current.weeklyLimit.toStringAsFixed(0));
    final mCtrl = TextEditingController(text: current.monthlyLimit.toStringAsFixed(0));

    showDialog(
      context: context,
      builder: (ctx) => AlertDialog(
        backgroundColor: context.cardColor,
        title: const Text('Fuel Spend Limits', style: TextStyle(fontWeight: FontWeight.w800)),
        content: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            TextField(
              controller: wCtrl,
              keyboardType: TextInputType.number,
              decoration: InputDecoration(
                labelText: 'Weekly Limit (${widget.currency})',
                prefixIcon: const Icon(Icons.speed_rounded),
              ),
            ),
            const SizedBox(height: 12),
            TextField(
              controller: mCtrl,
              keyboardType: TextInputType.number,
              decoration: InputDecoration(
                labelText: 'Monthly Limit (${widget.currency})',
                prefixIcon: const Icon(Icons.local_gas_station_rounded),
              ),
            ),
          ],
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(ctx),
            child: const Text('Cancel'),
          ),
          ElevatedButton(
            onPressed: () async {
              final w = double.tryParse(wCtrl.text.trim()) ?? current.weeklyLimit;
              final m = double.tryParse(mCtrl.text.trim()) ?? current.monthlyLimit;
              await context.read<AnalyticsCubit>().saveLimits(
                    weeklyLimit: max(100, w),
                    monthlyLimit: max(100, m),
                  );
              if (ctx.mounted) Navigator.pop(ctx);
            },
            child: const Text('Save Limits'),
          ),
        ],
      ),
    );
  }

  List<_BarPoint> _buildWeeklyPoints(List<ExpenseModel> expenses) {
    final now = DateTime.now();
    final email = widget.userEmail.toLowerCase();
    final points = <_BarPoint>[];

    for (int i = 6; i >= 0; i--) {
      final day = DateTime(now.year, now.month, now.day).subtract(Duration(days: i));
      double sum = 0.0;
      for (final e in expenses) {
        if (e.isSettlement) continue;
        if (e.createdAt.year == day.year &&
            e.createdAt.month == day.month &&
            e.createdAt.day == day.day) {
          sum += e.splits[email] ?? 0.0;
        }
      }
      points.add(_BarPoint(DateFormat('E').format(day), sum));
    }
    return points;
  }

  List<_BarPoint> _buildMonthlyPoints(List<ExpenseModel> expenses) {
    final now = DateTime.now();
    final email = widget.userEmail.toLowerCase();
    final points = <_BarPoint>[];

    for (int i = 5; i >= 0; i--) {
      final target = DateTime(now.year, now.month - i, 1);
      double sum = 0.0;
      for (final e in expenses) {
        if (e.isSettlement) continue;
        if (e.createdAt.year == target.year && e.createdAt.month == target.month) {
          sum += e.splits[email] ?? 0.0;
        }
      }
      points.add(_BarPoint(DateFormat('MMM').format(target), sum));
    }
    return points;
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: const Text('Spend Radar'),
        actions: [
          IconButton(
            tooltip: 'Edit Fuel Limits',
            onPressed: () =>
                _showEditLimitsDialog(context.read<AnalyticsCubit>().state.limits),
            icon: const Icon(Icons.tune_rounded),
          ),
        ],
      ),
      body: BlocBuilder<AnalyticsCubit, AnalyticsState>(
        builder: (context, state) {
          final activeSpend =
              _isMonthly ? state.myMonthlySpend : state.myWeeklySpend;
          final activeLimit = _isMonthly
              ? state.limits.monthlyLimit
              : state.limits.weeklyLimit;
          final ratio = activeLimit > 0 ? (activeSpend / activeLimit) : 0.0;
          final barColor = ratio >= 1.0
              ? AppColors.dangerRed
              : ratio >= 0.8
                  ? AppColors.warningAmber
                  : context.greenAccent;

          final chartPoints = _isMonthly
              ? _buildMonthlyPoints(state.allExpenses)
              : _buildWeeklyPoints(state.allExpenses);
          final maxBar = chartPoints.fold<double>(
              10.0, (m, p) => p.value > m ? p.value : m);

          return ListView(
            padding: const EdgeInsets.fromLTRB(16, 16, 16, 28),
            children: [
              // Weekly / Monthly Toggle Pill
              Container(
                padding: const EdgeInsets.all(4),
                decoration: BoxDecoration(
                  color: context.cardColor,
                  borderRadius: BorderRadius.circular(14),
                  border: Border.all(color: context.borderColor),
                ),
                child: Row(
                  children: [
                    _modeButton('Weekly', !_isMonthly,
                        () => setState(() => _isMonthly = false)),
                    _modeButton('Monthly', _isMonthly,
                        () => setState(() => _isMonthly = true)),
                  ],
                ),
              ),
              const SizedBox(height: 16),

              // Fuel Gauge (Spending Limit Card)
              Container(
                padding: const EdgeInsets.all(18),
                decoration: BoxDecoration(
                  color: context.cardColor,
                  borderRadius: BorderRadius.circular(16),
                  border: Border.all(color: context.borderColor),
                ),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Row(
                      mainAxisAlignment: MainAxisAlignment.spaceBetween,
                      children: [
                        Row(
                          children: [
                            Icon(Icons.local_gas_station_rounded,
                                size: 18, color: barColor),
                            const SizedBox(width: 8),
                            Text(
                              _isMonthly
                                  ? 'MONTHLY FUEL LIMIT'
                                  : 'WEEKLY FUEL LIMIT',
                              style: TextStyle(
                                fontSize: 11.5,
                                fontWeight: FontWeight.w800,
                                letterSpacing: 0.8,
                                color: context.mutedColor,
                              ),
                            ),
                          ],
                        ),
                        GestureDetector(
                          onTap: () => _showEditLimitsDialog(state.limits),
                          child: Text(
                            'Edit',
                            style: TextStyle(
                              color: context.greenAccent,
                              fontWeight: FontWeight.w800,
                              fontSize: 13,
                            ),
                          ),
                        ),
                      ],
                    ),
                    const SizedBox(height: 12),
                    Row(
                      crossAxisAlignment: CrossAxisAlignment.baseline,
                      textBaseline: TextBaseline.alphabetic,
                      children: [
                        Text(
                          '${widget.currency}${activeSpend.toStringAsFixed(0)}',
                          style: TextStyle(
                            fontSize: 28,
                            fontWeight: FontWeight.w900,
                            color: context.textColor,
                          ),
                        ),
                        const SizedBox(width: 6),
                        Text(
                          '/ ${widget.currency}${activeLimit.toStringAsFixed(0)}',
                          style: TextStyle(
                            fontSize: 14,
                            fontWeight: FontWeight.w600,
                            color: context.mutedColor,
                          ),
                        ),
                      ],
                    ),
                    const SizedBox(height: 12),
                    ClipRRect(
                      borderRadius: BorderRadius.circular(10),
                      child: TweenAnimationBuilder<double>(
                        tween: Tween(begin: 0, end: ratio.clamp(0.0, 1.0)),
                        duration: const Duration(milliseconds: 550),
                        curve: Curves.easeOutCubic,
                        builder: (_, val, __) => LinearProgressIndicator(
                          value: val,
                          minHeight: 11,
                          backgroundColor: context.elevatedColor,
                          color: barColor,
                        ),
                      ),
                    ),
                    const SizedBox(height: 8),
                    Text(
                      ratio >= 1.0
                          ? 'Over limit by ${widget.currency}${(activeSpend - activeLimit).toStringAsFixed(0)}'
                          : '${(ratio * 100).toStringAsFixed(0)}% used • ${widget.currency}${(activeLimit - activeSpend).toStringAsFixed(0)} remaining',
                      style: TextStyle(
                        fontSize: 12.5,
                        fontWeight: FontWeight.w700,
                        color: ratio >= 0.8 ? barColor : context.mutedColor,
                      ),
                    ),
                  ],
                ),
              ),
              const SizedBox(height: 16),

              // Animated Spending Bar Chart
              Container(
                padding: const EdgeInsets.all(18),
                decoration: BoxDecoration(
                  color: context.cardColor,
                  borderRadius: BorderRadius.circular(16),
                  border: Border.all(color: context.borderColor),
                ),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      _isMonthly
                          ? '6-Month Flight Telemetry'
                          : 'Last 7 Days Telemetry',
                      style: TextStyle(
                        fontWeight: FontWeight.w800,
                        fontSize: 15,
                        color: context.textColor,
                      ),
                    ),
                    const SizedBox(height: 20),
                    SizedBox(
                      height: 165,
                      child: Row(
                        crossAxisAlignment: CrossAxisAlignment.end,
                        children: chartPoints.map((pt) {
                          final hFactor = (pt.value / maxBar).clamp(0.04, 1.0);
                          return Expanded(
                            child: Padding(
                              padding:
                                  const EdgeInsets.symmetric(horizontal: 5),
                              child: Column(
                                mainAxisAlignment: MainAxisAlignment.end,
                                children: [
                                  Text(
                                    pt.value > 0
                                        ? '${widget.currency}${pt.value.toStringAsFixed(0)}'
                                        : '',
                                    style: TextStyle(
                                      fontSize: 10,
                                      fontWeight: FontWeight.w700,
                                      color: context.mutedColor,
                                    ),
                                    overflow: TextOverflow.ellipsis,
                                  ),
                                  const SizedBox(height: 4),
                                  Expanded(
                                    child: Align(
                                      alignment: Alignment.bottomCenter,
                                      child: AnimatedFractionallySizedBox(
                                        duration:
                                            const Duration(milliseconds: 500),
                                        curve: Curves.easeOutCubic,
                                        heightFactor:
                                            pt.value > 0 ? hFactor : 0.05,
                                        child: Container(
                                          decoration: BoxDecoration(
                                            color: pt.value > 0
                                                ? context.greenAccent
                                                : context.elevatedColor,
                                            borderRadius:
                                                BorderRadius.circular(8),
                                          ),
                                        ),
                                      ),
                                    ),
                                  ),
                                  const SizedBox(height: 8),
                                  Text(
                                    pt.label,
                                    style: TextStyle(
                                      fontSize: 11.5,
                                      fontWeight: FontWeight.w700,
                                      color: context.mutedColor,
                                    ),
                                  ),
                                ],
                              ),
                            ),
                          );
                        }).toList(),
                      ),
                    ),
                  ],
                ),
              ),
              const SizedBox(height: 16),

              // Baggage Tag Category Breakdown
              Container(
                padding: const EdgeInsets.all(18),
                decoration: BoxDecoration(
                  color: context.cardColor,
                  borderRadius: BorderRadius.circular(16),
                  border: Border.all(color: context.borderColor),
                ),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      'This Month by Baggage Tag',
                      style: TextStyle(
                        fontWeight: FontWeight.w800,
                        fontSize: 15,
                        color: context.textColor,
                      ),
                    ),
                    const SizedBox(height: 14),
                    if (state.categoryTotals.isEmpty)
                      Text(
                        'Log expenses to see your category breakdown.',
                        style: TextStyle(color: context.mutedColor),
                      )
                    else
                      ...state.categoryTotals.entries.map((entry) {
                        final share = state.myMonthlySpend > 0
                            ? (entry.value / state.myMonthlySpend)
                            : 0.0;
                        return Padding(
                          padding: const EdgeInsets.only(bottom: 12),
                          child: Column(
                            children: [
                              Row(
                                children: [
                                  Icon(ExpenseCategories.iconFor(entry.key),
                                      size: 18, color: context.greenAccent),
                                  const SizedBox(width: 8),
                                  Expanded(
                                    child: Text(
                                      entry.key,
                                      style: TextStyle(
                                          fontWeight: FontWeight.w700,
                                          color: context.textColor),
                                    ),
                                  ),
                                  Text(
                                    '${widget.currency}${entry.value.toStringAsFixed(0)} (${(share * 100).toStringAsFixed(0)}%)',
                                    style: TextStyle(
                                      fontWeight: FontWeight.w800,
                                      color: context.textColor,
                                    ),
                                  ),
                                ],
                              ),
                              const SizedBox(height: 6),
                              ClipRRect(
                                borderRadius: BorderRadius.circular(6),
                                child: LinearProgressIndicator(
                                  value: share.clamp(0.0, 1.0),
                                  minHeight: 7,
                                  backgroundColor: context.elevatedColor,
                                  color: AppColors.headerYellow,
                                ),
                              ),
                            ],
                          ),
                        );
                      }),
                  ],
                ),
              ),
            ],
          );
        },
      ),
    );
  }

  Widget _modeButton(String label, bool active, VoidCallback onTap) {
    return Expanded(
      child: GestureDetector(
        onTap: onTap,
        child: AnimatedContainer(
          duration: const Duration(milliseconds: 220),
          padding: const EdgeInsets.symmetric(vertical: 10),
          decoration: BoxDecoration(
            color: active ? AppColors.primaryGreen : Colors.transparent,
            borderRadius: BorderRadius.circular(10),
          ),
          child: Center(
            child: Text(
              label,
              style: TextStyle(
                color: active ? Colors.white : context.mutedColor,
                fontWeight: FontWeight.w800,
              ),
            ),
          ),
        ),
      ),
    );
  }
}

class _BarPoint {
  final String label;
  final double value;
  _BarPoint(this.label, this.value);
}