import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:intl/intl.dart';
import '../cubits/analytics_cubit.dart';
import '../models/models.dart';
import '../theme/app_theme.dart';
import 'group_detail_screen.dart';

class CalendarScreen extends StatefulWidget {
  final String currentUserEmail;
  final String currency;

  const CalendarScreen({
    super.key,
    required this.currentUserEmail,
    required this.currency,
  });

  @override
  State<CalendarScreen> createState() => _CalendarScreenState();
}

class _CalendarScreenState extends State<CalendarScreen> {
  DateTime _focusedMonth = DateTime(DateTime.now().year, DateTime.now().month);
  DateTime _selectedDay = DateTime(
    DateTime.now().year,
    DateTime.now().month,
    DateTime.now().day,
  );

  String _dayKey(DateTime d) => '${d.year}-${d.month}-${d.day}';

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: const Text('Flight Schedule')),
      body: BlocBuilder<AnalyticsCubit, AnalyticsState>(
        builder: (context, state) {
          final Map<String, List<_DeadlineItem>> deadlinesByDay = {};

          // Collect Group Settlement Deadlines
          for (final g in state.groupMap.values) {
            if (g.deadline != null) {
              final k = _dayKey(g.deadline!);
              deadlinesByDay.putIfAbsent(k, () => []).add(_DeadlineItem(
                    title: '${g.name} Settlement',
                    subtitle: '${g.flightCode} • Group deadline',
                    date: g.deadline!,
                    group: g,
                    isExpense: false,
                  ));
            }
          }

          // Collect Expense Due Dates
          for (final e in state.allExpenses) {
            if (e.dueDate != null && !e.isSettlement) {
              final g = state.groupMap[e.groupId];
              if (g != null) {
                final k = _dayKey(e.dueDate!);
                deadlinesByDay.putIfAbsent(k, () => []).add(_DeadlineItem(
                      title: e.title,
                      subtitle:
                          '${g.flightCode} • ${widget.currency}${e.amount.toStringAsFixed(0)} due',
                      date: e.dueDate!,
                      group: g,
                      isExpense: true,
                    ));
              }
            }
          }

          final selectedItems = deadlinesByDay[_dayKey(_selectedDay)] ?? [];
          final allUpcoming = deadlinesByDay.values.expand((v) => v).toList()
            ..sort((a, b) => a.date.compareTo(b.date));

          return ListView(
            padding: const EdgeInsets.fromLTRB(16, 16, 16, 28),
            children: [
              // Calendar Card
              Container(
                padding: const EdgeInsets.all(16),
                decoration: BoxDecoration(
                  color: context.cardColor,
                  borderRadius: BorderRadius.circular(18),
                  border: Border.all(color: context.borderColor),
                ),
                child: Column(
                  children: [
                    Row(
                      mainAxisAlignment: MainAxisAlignment.spaceBetween,
                      children: [
                        IconButton(
                          onPressed: () => setState(() {
                            _focusedMonth = DateTime(
                              _focusedMonth.year,
                              _focusedMonth.month - 1,
                            );
                          }),
                          icon: const Icon(Icons.chevron_left_rounded),
                        ),
                        Text(
                          DateFormat('MMMM yyyy').format(_focusedMonth),
                          style: TextStyle(
                            fontSize: 16,
                            fontWeight: FontWeight.w900,
                            color: context.textColor,
                          ),
                        ),
                        IconButton(
                          onPressed: () => setState(() {
                            _focusedMonth = DateTime(
                              _focusedMonth.year,
                              _focusedMonth.month + 1,
                            );
                          }),
                          icon: const Icon(Icons.chevron_right_rounded),
                        ),
                      ],
                    ),
                    const SizedBox(height: 8),
                    Row(
                      children: ['M', 'T', 'W', 'T', 'F', 'S', 'S']
                          .map((d) => Expanded(
                                child: Center(
                                  child: Text(
                                    d,
                                    style: TextStyle(
                                      fontSize: 12,
                                      fontWeight: FontWeight.w800,
                                      color: context.mutedColor,
                                    ),
                                  ),
                                ),
                              ))
                          .toList(),
                    ),
                    const SizedBox(height: 8),
                    _buildMonthGrid(deadlinesByDay),
                  ],
                ),
              ),
              const SizedBox(height: 18),

              Text(
                'DEADLINES ON ${DateFormat('dd MMM yyyy').format(_selectedDay).toUpperCase()}',
                style: TextStyle(
                  fontSize: 11.5,
                  fontWeight: FontWeight.w800,
                  letterSpacing: 0.8,
                  color: context.mutedColor,
                ),
              ),
              const SizedBox(height: 10),
              if (selectedItems.isEmpty)
                Container(
                  padding: const EdgeInsets.all(16),
                  decoration: BoxDecoration(
                    color: context.cardColor,
                    borderRadius: BorderRadius.circular(14),
                    border: Border.all(color: context.borderColor),
                  ),
                  child: Text(
                    'No departures or payment deadlines scheduled for this date.',
                    style: TextStyle(color: context.mutedColor),
                  ),
                )
              else
                ...selectedItems.map((item) => _deadlineCard(item)),

              if (allUpcoming.isNotEmpty) ...[
                const SizedBox(height: 20),
                Text(
                  'ALL SCHEDULED DEADLINES',
                  style: TextStyle(
                    fontSize: 11.5,
                    fontWeight: FontWeight.w800,
                    letterSpacing: 0.8,
                    color: context.mutedColor,
                  ),
                ),
                const SizedBox(height: 10),
                ...allUpcoming.map((item) => _deadlineCard(item)),
              ],
            ],
          );
        },
      ),
    );
  }

  Widget _buildMonthGrid(Map<String, List<_DeadlineItem>> deadlinesByDay) {
    final firstDay = DateTime(_focusedMonth.year, _focusedMonth.month, 1);
    final daysInMonth =
        DateTime(_focusedMonth.year, _focusedMonth.month + 1, 0).day;
    final leadingBlanks = firstDay.weekday - 1; // Monday = 1
    final totalCells = leadingBlanks + daysInMonth;

    return GridView.builder(
      shrinkWrap: true,
      physics: const NeverScrollableScrollPhysics(),
      itemCount: totalCells,
      gridDelegate: const SliverGridDelegateWithFixedCrossAxisCount(
        crossAxisCount: 7,
        mainAxisSpacing: 6,
        crossAxisSpacing: 4,
      ),
      itemBuilder: (_, idx) {
        if (idx < leadingBlanks) return const SizedBox.shrink();
        final dayNum = idx - leadingBlanks + 1;
        final date = DateTime(_focusedMonth.year, _focusedMonth.month, dayNum);
        final isSelected = _dayKey(date) == _dayKey(_selectedDay);
        final isToday = _dayKey(date) == _dayKey(DateTime.now());
        final hasDeadline = deadlinesByDay.containsKey(_dayKey(date));

        return GestureDetector(
          onTap: () => setState(() => _selectedDay = date),
          child: AnimatedContainer(
            duration: const Duration(milliseconds: 180),
            decoration: BoxDecoration(
              color: isSelected
                  ? AppColors.primaryGreen
                  : isToday
                      ? context.headerStripBg
                      : Colors.transparent,
              borderRadius: BorderRadius.circular(10),
            ),
            child: Column(
              mainAxisAlignment: MainAxisAlignment.center,
              children: [
                Text(
                  '$dayNum',
                  style: TextStyle(
                    fontWeight: isSelected || isToday
                        ? FontWeight.w900
                        : FontWeight.w600,
                    color: isSelected ? Colors.white : context.textColor,
                  ),
                ),
                if (hasDeadline)
                  Container(
                    margin: const EdgeInsets.only(top: 3),
                    width: 6,
                    height: 6,
                    decoration: BoxDecoration(
                      color: isSelected
                          ? AppColors.headerYellow
                          : AppColors.dangerRed,
                      shape: BoxShape.circle,
                    ),
                  ),
              ],
            ),
          ),
        );
      },
    );
  }

  Widget _deadlineCard(_DeadlineItem item) {
    final today = DateTime(
      DateTime.now().year,
      DateTime.now().month,
      DateTime.now().day,
    );
    final dueDay = DateTime(item.date.year, item.date.month, item.date.day);
    final diff = dueDay.difference(today).inDays;
    final status = diff < 0
        ? 'Overdue ${diff.abs()}d'
        : diff == 0
            ? 'Due Today'
            : 'In ${diff}d';

    return GestureDetector(
      onTap: () {
        Navigator.push(
          context,
          MaterialPageRoute(
            builder: (_) => GroupDetailScreen(
              group: item.group,
              currentUserEmail: widget.currentUserEmail,
              currency: widget.currency,
            ),
          ),
        );
      },
      child: Container(
        margin: const EdgeInsets.only(bottom: 10),
        padding: const EdgeInsets.all(14),
        decoration: BoxDecoration(
          color: context.cardColor,
          borderRadius: BorderRadius.circular(14),
          border: Border.all(
            color: diff < 0 ? AppColors.dangerRed : context.borderColor,
          ),
        ),
        child: Row(
          children: [
            Container(
              padding: const EdgeInsets.all(10),
              decoration: BoxDecoration(
                color: diff < 0 ? context.softDanger : context.headerStripBg,
                borderRadius: BorderRadius.circular(10),
              ),
              child: Icon(
                item.isExpense
                    ? Icons.receipt_long_rounded
                    : Icons.flight_land_rounded,
                color: diff < 0 ? AppColors.dangerRed : context.textColor,
              ),
            ),
            const SizedBox(width: 12),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    item.title,
                    style: TextStyle(
                      fontWeight: FontWeight.w800,
                      color: context.textColor,
                    ),
                  ),
                  Text(
                    '${item.subtitle} • ${DateFormat('dd MMM').format(item.date)}',
                    style: TextStyle(fontSize: 12, color: context.mutedColor),
                  ),
                ],
              ),
            ),
            Container(
              padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 5),
              decoration: BoxDecoration(
                color: diff < 0 ? context.softDanger : context.softGreen,
                borderRadius: BorderRadius.circular(20),
              ),
              child: Text(
                status,
                style: TextStyle(
                  fontSize: 11,
                  fontWeight: FontWeight.w800,
                  color: diff < 0 ? AppColors.dangerRed : context.greenAccent,
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _DeadlineItem {
  final String title;
  final String subtitle;
  final DateTime date;
  final GroupModel group;
  final bool isExpense;

  _DeadlineItem({
    required this.title,
    required this.subtitle,
    required this.date,
    required this.group,
    required this.isExpense,
  });
}