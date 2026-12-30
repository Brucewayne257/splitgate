import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:intl/intl.dart';
import '../cubits/expense_cubit.dart';
import '../cubits/group_cubit.dart';
import '../models/models.dart';
import '../theme/app_theme.dart';
import 'add_expense_screen.dart';

class GroupDetailScreen extends StatefulWidget {
  final GroupModel group;
  final String currentUserEmail;
  final String currency;

  const GroupDetailScreen({
    super.key,
    required this.group,
    required this.currentUserEmail,
    required this.currency,
  });

  @override
  State<GroupDetailScreen> createState() => _GroupDetailScreenState();
}

class _GroupDetailScreenState extends State<GroupDetailScreen>
    with SingleTickerProviderStateMixin {
  late TabController _tabs;
  late ExpenseCubit _expenseCubit;
  late GroupModel _currentGroup;

  @override
  void initState() {
    super.initState();
    _currentGroup = widget.group;
    _tabs = TabController(length: 3, vsync: this);
    _expenseCubit = ExpenseCubit()..watchGroupExpenses(_currentGroup);
  }

  @override
  void dispose() {
    _tabs.dispose();
    _expenseCubit.close();
    super.dispose();
  }

  void _copyBoardingInvite() {
    final text =
        'Board "${_currentGroup.name}" on SplitGate!\nFlight ID: ${_currentGroup.flightCode}\nPasscode: ${_currentGroup.passcode}';
    Clipboard.setData(ClipboardData(text: text));
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        backgroundColor: AppColors.primaryGreen,
        content: Text(
          'Copied invite: ${_currentGroup.flightCode} / ${_currentGroup.passcode}',
        ),
      ),
    );
  }

  void _copySettlementSummary(ExpenseLoaded state) {
    final buf = StringBuffer();
    buf.writeln(
        '✈️ ${_currentGroup.name} (${_currentGroup.flightCode}) — Settlement Manifest');
    buf.writeln(
        'Total Spend: ${widget.currency}${state.totalGroupSpend.toStringAsFixed(2)}');
    if (state.simplifiedTransfers.isEmpty) {
      buf.writeln('All cleared — no pending transfers!');
    } else {
      for (final t in state.simplifiedTransfers) {
        buf.writeln(
            '• ${_currentGroup.nameForEmail(t.fromEmail)} → ${_currentGroup.nameForEmail(t.toEmail)}: ${widget.currency}${t.amount.toStringAsFixed(2)}');
      }
    }
    Clipboard.setData(ClipboardData(text: buf.toString()));
    ScaffoldMessenger.of(context).showSnackBar(
      const SnackBar(
        backgroundColor: AppColors.primaryGreen,
        content: Text('Settlement summary copied for chat!'),
      ),
    );
  }

  void _showAddMemberDialog() {
    final nameCtrl = TextEditingController();
    final emailCtrl = TextEditingController();

    showDialog(
      context: context,
      builder: (ctx) => AlertDialog(
        backgroundColor: context.cardColor,
        title: const Text('Add Crew Member'),
        content: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            TextField(
              controller: nameCtrl,
              decoration: const InputDecoration(labelText: 'Name'),
            ),
            const SizedBox(height: 10),
            TextField(
              controller: emailCtrl,
              decoration: const InputDecoration(labelText: 'Email'),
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
              if (nameCtrl.text.trim().isEmpty ||
                  !emailCtrl.text.contains('@')) return;
              await context.read<GroupCubit>().addMemberToGroup(
                    group: _currentGroup,
                    memberName: nameCtrl.text,
                    memberEmail: emailCtrl.text,
                  );
              final updated = GroupModel(
                id: _currentGroup.id,
                name: _currentGroup.name,
                flightCode: _currentGroup.flightCode,
                gate: _currentGroup.gate,
                passcode: _currentGroup.passcode,
                createdByEmail: _currentGroup.createdByEmail,
                members: [
                  ..._currentGroup.members,
                  GroupMember(
                    email: emailCtrl.text.trim().toLowerCase(),
                    name: nameCtrl.text.trim(),
                  )
                ],
                memberEmails: [
                  ..._currentGroup.memberEmails,
                  emailCtrl.text.trim().toLowerCase()
                ],
                createdAt: _currentGroup.createdAt,
                deadline: _currentGroup.deadline,
                budgetLimit: _currentGroup.budgetLimit,
              );
              setState(() => _currentGroup = updated);
              _expenseCubit.watchGroupExpenses(_currentGroup);
              if (ctx.mounted) Navigator.pop(ctx);
            },
            child: const Text('Add'),
          ),
        ],
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    return BlocProvider.value(
      value: _expenseCubit,
      child: Scaffold(
        appBar: AppBar(
          title: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(_currentGroup.name),
              Text(
                '${_currentGroup.flightCode} • Code ${_currentGroup.passcode} • ${_currentGroup.members.length} Crew',
                style:
                    const TextStyle(fontSize: 11.5, fontWeight: FontWeight.w600),
              ),
            ],
          ),
          actions: [
            IconButton(
              tooltip: 'Copy Flight ID & Passcode',
              onPressed: _copyBoardingInvite,
              icon: const Icon(Icons.share_rounded),
            ),
            IconButton(
              tooltip: 'Add Member',
              onPressed: _showAddMemberDialog,
              icon: const Icon(Icons.person_add_alt_1_rounded),
            ),
          ],
          bottom: TabBar(
            controller: _tabs,
            indicatorColor: context.greenAccent,
            labelColor: context.textColor,
            labelStyle: const TextStyle(fontWeight: FontWeight.w800),
            tabs: const [
              Tab(text: 'Balances'),
              Tab(text: 'Simplify'),
              Tab(text: 'Manifest'),
            ],
          ),
        ),
        body: BlocBuilder<ExpenseCubit, ExpenseState>(
          builder: (context, state) {
            if (state is ExpenseLoading) {
              return const Center(child: CircularProgressIndicator());
            }
            if (state is ExpenseError) {
              return Center(child: Text(state.message));
            }
            final loaded = state as ExpenseLoaded;
            final hasCap = _currentGroup.budgetLimit > 0;
            final capRatio = hasCap
                ? (loaded.totalGroupSpend / _currentGroup.budgetLimit)
                : 0.0;

            return Column(
              children: [
                Container(
                  width: double.infinity,
                  color: capRatio >= 1.0
                      ? AppColors.dangerRed
                      : AppColors.primaryGreen,
                  padding:
                      const EdgeInsets.symmetric(horizontal: 16, vertical: 8),
                  child: Column(
                    children: [
                      Row(
                        mainAxisAlignment: MainAxisAlignment.spaceBetween,
                        children: [
                          Text(
                            _currentGroup.deadline != null
                                ? 'DUE ${DateFormat('dd MMM').format(_currentGroup.deadline!).toUpperCase()}'
                                : 'TOTAL FLIGHT SPEND',
                            style: const TextStyle(
                              color: Colors.white,
                              fontSize: 11.5,
                              fontWeight: FontWeight.w700,
                              letterSpacing: 0.8,
                            ),
                          ),
                          Text(
                            hasCap
                                ? '${widget.currency}${loaded.totalGroupSpend.toStringAsFixed(0)} / ${widget.currency}${_currentGroup.budgetLimit.toStringAsFixed(0)}'
                                : '${widget.currency}${loaded.totalGroupSpend.toStringAsFixed(2)}',
                            style: const TextStyle(
                              color: Colors.white,
                              fontSize: 14,
                              fontWeight: FontWeight.w900,
                            ),
                          ),
                        ],
                      ),
                      if (hasCap) ...[
                        const SizedBox(height: 6),
                        ClipRRect(
                          borderRadius: BorderRadius.circular(4),
                          child: LinearProgressIndicator(
                            value: capRatio.clamp(0.0, 1.0),
                            minHeight: 5,
                            backgroundColor: const Color(0x44FFFFFF),
                            color: AppColors.headerYellow,
                          ),
                        ),
                      ],
                    ],
                  ),
                ),
                Expanded(
                  child: TabBarView(
                    controller: _tabs,
                    children: [
                      _buildBalancesTab(loaded),
                      _buildSimplifiedTab(loaded),
                      _buildHistoryTab(loaded),
                    ],
                  ),
                ),
              ],
            );
          },
        ),
        floatingActionButton: FloatingActionButton.extended(
          backgroundColor: AppColors.primaryGreen,
          foregroundColor: Colors.white,
          onPressed: () {
            Navigator.push(
              context,
              MaterialPageRoute(
                builder: (_) => BlocProvider.value(
                  value: _expenseCubit,
                  child: AddExpenseScreen(
                    group: _currentGroup,
                    currentUserEmail: widget.currentUserEmail,
                    currency: widget.currency,
                  ),
                ),
              ),
            );
          },
          icon: const Icon(Icons.receipt_long_rounded),
          label: const Text(
            'Log Expense',
            style: TextStyle(fontWeight: FontWeight.w800),
          ),
        ),
      ),
    );
  }

  Widget _buildBalancesTab(ExpenseLoaded state) {
    return ListView.builder(
      padding: const EdgeInsets.fromLTRB(16, 16, 16, 90),
      itemCount: _currentGroup.members.length,
      itemBuilder: (_, idx) {
        final member = _currentGroup.members[idx];
        final bal = state.netBalances[member.email] ?? 0.0;
        final isPositive = bal > 0.01;
        final isNegative = bal < -0.01;

        return Container(
          margin: const EdgeInsets.only(bottom: 10),
          padding: const EdgeInsets.all(14),
          decoration: BoxDecoration(
            color: context.cardColor,
            borderRadius: BorderRadius.circular(14),
            border: Border.all(color: context.borderColor),
          ),
          child: Row(
            children: [
              CircleAvatar(
                backgroundColor: context.headerStripBg,
                child: Text(
                  member.name[0].toUpperCase(),
                  style: TextStyle(
                      fontWeight: FontWeight.w800, color: context.textColor),
                ),
              ),
              const SizedBox(width: 12),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      member.name,
                      style: TextStyle(
                          fontWeight: FontWeight.w700,
                          fontSize: 15,
                          color: context.textColor),
                    ),
                    Text(
                      member.email,
                      style:
                          TextStyle(fontSize: 12, color: context.mutedColor),
                    ),
                  ],
                ),
              ),
              Container(
                padding:
                    const EdgeInsets.symmetric(horizontal: 10, vertical: 6),
                decoration: BoxDecoration(
                  color: isPositive
                      ? context.softGreen
                      : isNegative
                          ? context.softDanger
                          : context.elevatedColor,
                  borderRadius: BorderRadius.circular(10),
                ),
                child: Text(
                  isPositive
                      ? '+${widget.currency}${bal.toStringAsFixed(2)}'
                      : isNegative
                          ? '-${widget.currency}${bal.abs().toStringAsFixed(2)}'
                          : 'Settled',
                  style: TextStyle(
                    fontWeight: FontWeight.w800,
                    color: isPositive
                        ? context.greenAccent
                        : isNegative
                            ? AppColors.dangerRed
                            : context.mutedColor,
                  ),
                ),
              ),
            ],
          ),
        );
      },
    );
  }

  Widget _buildSimplifiedTab(ExpenseLoaded state) {
    if (state.simplifiedTransfers.isEmpty) {
      return Center(
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Icon(Icons.check_circle_outline_rounded,
                size: 56, color: context.greenAccent),
            const SizedBox(height: 10),
            Text(
              'All Clear for Takeoff!',
              style: TextStyle(
                  fontSize: 17,
                  fontWeight: FontWeight.w800,
                  color: context.textColor),
            ),
            Text(
              'No pending debts in this group.',
              style: TextStyle(color: context.mutedColor),
            ),
          ],
        ),
      );
    }

    return ListView(
      padding: const EdgeInsets.fromLTRB(16, 16, 16, 90),
      children: [
        OutlinedButton.icon(
          onPressed: () => _copySettlementSummary(state),
          icon: const Icon(Icons.copy_rounded, size: 18),
          label: const Text('Copy Summary for Group Chat'),
        ),
        const SizedBox(height: 12),
        ...state.simplifiedTransfers.map((t) {
          final fromName = _currentGroup.nameForEmail(t.fromEmail);
          final toName = _currentGroup.nameForEmail(t.toEmail);

          return Container(
            margin: const EdgeInsets.only(bottom: 12),
            padding: const EdgeInsets.all(16),
            decoration: BoxDecoration(
              color: context.cardColor,
              borderRadius: BorderRadius.circular(14),
              border: Border.all(color: context.borderColor),
            ),
            child: Row(
              children: [
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Row(
                        children: [
                          Text(fromName,
                              style: TextStyle(
                                  fontWeight: FontWeight.w800,
                                  color: context.textColor)),
                          Padding(
                            padding: const EdgeInsets.symmetric(horizontal: 8),
                            child: Icon(Icons.flight_rounded,
                                size: 16, color: context.greenAccent),
                          ),
                          Text(toName,
                              style: TextStyle(
                                  fontWeight: FontWeight.w800,
                                  color: context.textColor)),
                        ],
                      ),
                      const SizedBox(height: 4),
                      Text(
                        'Route: ${widget.currency}${t.amount.toStringAsFixed(2)}',
                        style: TextStyle(
                          color: context.mutedColor,
                          fontSize: 13,
                        ),
                      ),
                    ],
                  ),
                ),
                ElevatedButton(
                  style: ElevatedButton.styleFrom(
                    padding: const EdgeInsets.symmetric(
                        horizontal: 14, vertical: 10),
                  ),
                  onPressed: () async {
                    await _expenseCubit.recordSettlement(
                      groupId: _currentGroup.id,
                      fromEmail: t.fromEmail,
                      toEmail: t.toEmail,
                      fromName: fromName,
                      toName: toName,
                      amount: t.amount,
                    );
                    if (mounted) {
                      ScaffoldMessenger.of(context).showSnackBar(
                        SnackBar(
                          backgroundColor: AppColors.primaryGreen,
                          content:
                              Text('Settlement cleared: $fromName → $toName'),
                        ),
                      );
                    }
                  },
                  child: const Text('Settle'),
                ),
              ],
            ),
          );
        }),
      ],
    );
  }

  Widget _buildHistoryTab(ExpenseLoaded state) {
    if (state.expenses.isEmpty) {
      return Center(
        child: Text(
          'No expenses logged on this manifest yet.',
          style: TextStyle(color: context.mutedColor),
        ),
      );
    }

    return ListView.builder(
      padding: const EdgeInsets.fromLTRB(16, 16, 16, 90),
      itemCount: state.expenses.length,
      itemBuilder: (_, idx) {
        final exp = state.expenses[idx];
        final payer = _currentGroup.nameForEmail(exp.paidByEmail);
        final dateStr = DateFormat('dd MMM, hh:mm a').format(exp.createdAt);

        return Container(
          margin: const EdgeInsets.only(bottom: 10),
          padding: const EdgeInsets.all(14),
          decoration: BoxDecoration(
            color: context.cardColor,
            borderRadius: BorderRadius.circular(14),
            border: Border.all(
              color:
                  exp.isSettlement ? context.greenAccent : context.borderColor,
            ),
          ),
          child: Row(
            children: [
              Container(
                padding: const EdgeInsets.all(10),
                decoration: BoxDecoration(
                  color: exp.isSettlement
                      ? context.softGreen
                      : context.headerStripBg,
                  borderRadius: BorderRadius.circular(10),
                ),
                child: Icon(
                  exp.isSettlement
                      ? Icons.handshake_outlined
                      : ExpenseCategories.iconFor(exp.category),
                  color: exp.isSettlement
                      ? context.greenAccent
                      : context.textColor,
                ),
              ),
              const SizedBox(width: 12),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      exp.title,
                      style: TextStyle(
                        fontWeight: FontWeight.w800,
                        fontSize: 14.5,
                        color: context.textColor,
                      ),
                    ),
                    const SizedBox(height: 2),
                    Text(
                      'Paid by $payer • ${exp.category} • $dateStr',
                      style: TextStyle(
                        fontSize: 11.5,
                        color: context.mutedColor,
                      ),
                    ),
                    if (exp.dueDate != null)
                      Text(
                        'Deadline: ${DateFormat('dd MMM yyyy').format(exp.dueDate!)}',
                        style: const TextStyle(
                          fontSize: 11,
                          fontWeight: FontWeight.w700,
                          color: AppColors.warningAmber,
                        ),
                      ),
                  ],
                ),
              ),
              Column(
                crossAxisAlignment: CrossAxisAlignment.end,
                children: [
                  Text(
                    '${widget.currency}${exp.amount.toStringAsFixed(2)}',
                    style: TextStyle(
                      fontWeight: FontWeight.w900,
                      fontSize: 14.5,
                      color: context.textColor,
                    ),
                  ),
                  IconButton(
                    visualDensity: VisualDensity.compact,
                    icon: Icon(Icons.delete_outline_rounded,
                        size: 18, color: context.mutedColor),
                    onPressed: () => _expenseCubit.deleteExpense(
                      groupId: _currentGroup.id,
                      expenseId: exp.id,
                    ),
                  ),
                ],
              ),
            ],
          ),
        );
      },
    );
  }
}