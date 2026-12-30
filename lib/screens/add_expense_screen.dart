import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:intl/intl.dart';
import '../cubits/expense_cubit.dart';
import '../models/models.dart';
import '../theme/app_theme.dart';

class AddExpenseScreen extends StatefulWidget {
  final GroupModel group;
  final String currentUserEmail;
  final String currency;

  const AddExpenseScreen({
    super.key,
    required this.group,
    required this.currentUserEmail,
    required this.currency,
  });

  @override
  State<AddExpenseScreen> createState() => _AddExpenseScreenState();
}

class _AddExpenseScreenState extends State<AddExpenseScreen> {
  int _step = 1;
  final _titleCtrl = TextEditingController();
  final _amountCtrl = TextEditingController();
  late String _paidByEmail;
  String _category = 'Dining';
  DateTime? _dueDate;
  bool _isCustomSplit = false;
  late Set<String> _selectedMembers;
  final Map<String, TextEditingController> _customCtrls = {};
  bool _submitting = false;

  @override
  void initState() {
    super.initState();
    _paidByEmail = widget.group.memberEmails.contains(widget.currentUserEmail)
        ? widget.currentUserEmail
        : widget.group.members.first.email;
    _selectedMembers = widget.group.members.map((m) => m.email).toSet();
    for (final m in widget.group.members) {
      _customCtrls[m.email] = TextEditingController(text: '0');
    }
  }

  @override
  void dispose() {
    _titleCtrl.dispose();
    _amountCtrl.dispose();
    for (final c in _customCtrls.values) {
      c.dispose();
    }
    super.dispose();
  }

  double get _totalAmount => double.tryParse(_amountCtrl.text.trim()) ?? 0.0;

  Map<String, double> _buildSplits() {
    if (!_isCustomSplit) {
      if (_selectedMembers.isEmpty) return {};
      final each = double.parse(
        (_totalAmount / _selectedMembers.length).toStringAsFixed(2),
      );
      return {for (final e in _selectedMembers) e: each};
    } else {
      final map = <String, double>{};
      for (final m in widget.group.members) {
        final val = double.tryParse(_customCtrls[m.email]!.text.trim()) ?? 0.0;
        if (val > 0) map[m.email] = val;
      }
      return map;
    }
  }

  Future<void> _confirmAndSubmit() async {
    final splits = _buildSplits();
    if (_isCustomSplit) {
      final sum = splits.values.fold<double>(0.0, (a, b) => a + b);
      if ((sum - _totalAmount).abs() > 0.05) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            backgroundColor: AppColors.dangerRed,
            content: Text(
              'Custom splits (${widget.currency}${sum.toStringAsFixed(2)}) must equal total (${widget.currency}${_totalAmount.toStringAsFixed(2)}).',
            ),
          ),
        );
        return;
      }
    }

    setState(() => _submitting = true);
    await context.read<ExpenseCubit>().addExpense(
          groupId: widget.group.id,
          title: _titleCtrl.text,
          amount: _totalAmount,
          paidByEmail: _paidByEmail,
          splitType: _isCustomSplit ? 'custom' : 'equal',
          splits: splits,
          category: _category,
          dueDate: _dueDate,
        );
    setState(() {
      _submitting = false;
      _step = 4;
    });
  }

  @override
  Widget build(BuildContext context) {
    if (_step == 4) return _buildSuccessScreen();

    return Scaffold(
      appBar: AppBar(
        title: Text(_step == 1
            ? 'Expense Details'
            : _step == 2
                ? 'Choose Split'
                : 'Boarding Manifest'),
        actions: [
          Center(
            child: Padding(
              padding: const EdgeInsets.only(right: 16),
              child: Text(
                'Step: $_step/3',
                style: TextStyle(
                  fontWeight: FontWeight.w800,
                  fontSize: 13,
                  color: context.textColor,
                ),
              ),
            ),
          ),
        ],
      ),
      body: Column(
        children: [
          Container(
            width: double.infinity,
            color: AppColors.primaryGreen,
            padding: const EdgeInsets.symmetric(vertical: 6),
            child: Center(
              child: Text(
                '${widget.group.flightCode} • ${widget.group.name}',
                style: const TextStyle(
                  color: Colors.white,
                  fontSize: 12,
                  fontWeight: FontWeight.w700,
                ),
              ),
            ),
          ),
          Expanded(
            child: SingleChildScrollView(
              padding: const EdgeInsets.all(16),
              child: AnimatedSwitcher(
                duration: const Duration(milliseconds: 220),
                child: KeyedSubtree(
                  key: ValueKey(_step),
                  child: _step == 1
                      ? _buildStep1()
                      : _step == 2
                          ? _buildStep2()
                          : _buildStep3(),
                ),
              ),
            ),
          ),
          Container(
            padding: const EdgeInsets.all(16),
            decoration: BoxDecoration(
              color: context.cardColor,
              border: Border(top: BorderSide(color: context.borderColor)),
            ),
            child: Row(
              children: [
                if (_step > 1)
                  OutlinedButton(
                    onPressed: () => setState(() => _step--),
                    child: const Text('Back'),
                  ),
                if (_step > 1) const SizedBox(width: 10),
                Expanded(
                  child: ElevatedButton(
                    onPressed: _submitting
                        ? null
                        : () {
                            if (_step == 1) {
                              if (_titleCtrl.text.trim().isEmpty ||
                                  _totalAmount <= 0) {
                                ScaffoldMessenger.of(context).showSnackBar(
                                  const SnackBar(
                                    content:
                                        Text('Enter a title and valid amount.'),
                                  ),
                                );
                                return;
                              }
                              setState(() => _step = 2);
                            } else if (_step == 2) {
                              if (!_isCustomSplit && _selectedMembers.isEmpty) {
                                return;
                              }
                              setState(() => _step = 3);
                            } else {
                              _confirmAndSubmit();
                            }
                          },
                    child: Text(
                      _step < 3
                          ? 'Continue →'
                          : 'Record ${widget.currency}${_totalAmount.toStringAsFixed(2)}',
                    ),
                  ),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildStep1() {
    return Container(
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: context.cardColor,
        borderRadius: BorderRadius.circular(16),
        border: Border.all(color: context.borderColor),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text('WHAT WAS IT FOR?',
              style: TextStyle(
                  fontSize: 11,
                  fontWeight: FontWeight.w700,
                  color: context.mutedColor)),
          const SizedBox(height: 6),
          TextField(
            controller: _titleCtrl,
            decoration: const InputDecoration(
              hintText: 'e.g. Airport Cab, Dinner, Tickets',
            ),
          ),
          const SizedBox(height: 16),
          Text('TOTAL AMOUNT (${widget.currency})',
              style: TextStyle(
                  fontSize: 11,
                  fontWeight: FontWeight.w700,
                  color: context.mutedColor)),
          const SizedBox(height: 6),
          TextField(
            controller: _amountCtrl,
            keyboardType: const TextInputType.numberWithOptions(decimal: true),
            decoration: InputDecoration(
              hintText: '0.00',
              prefixText: '${widget.currency} ',
            ),
          ),
          const SizedBox(height: 16),
          Text('BAGGAGE TAG (CATEGORY)',
              style: TextStyle(
                  fontSize: 11,
                  fontWeight: FontWeight.w700,
                  color: context.mutedColor)),
          const SizedBox(height: 8),
          Wrap(
            spacing: 8,
            runSpacing: 8,
            children: ExpenseCategories.all.map((cat) {
              return ChoiceChip(
                avatar: Icon(ExpenseCategories.iconFor(cat), size: 16),
                label: Text(cat),
                selected: _category == cat,
                selectedColor: context.softGreen,
                onSelected: (_) => setState(() => _category = cat),
              );
            }).toList(),
          ),
          const SizedBox(height: 16),
          Text('WHO PAID?',
              style: TextStyle(
                  fontSize: 11,
                  fontWeight: FontWeight.w700,
                  color: context.mutedColor)),
          const SizedBox(height: 8),
          Wrap(
            spacing: 8,
            runSpacing: 8,
            children: widget.group.members.map((m) {
              return ChoiceChip(
                label: Text(m.name),
                selected: _paidByEmail == m.email,
                selectedColor: context.softGreen,
                onSelected: (_) => setState(() => _paidByEmail = m.email),
              );
            }).toList(),
          ),
          const SizedBox(height: 16),
          OutlinedButton.icon(
            onPressed: () async {
              final picked = await showDatePicker(
                context: context,
                initialDate: DateTime.now().add(const Duration(days: 3)),
                firstDate: DateTime.now(),
                lastDate: DateTime.now().add(const Duration(days: 365)),
              );
              if (picked != null) setState(() => _dueDate = picked);
            },
            icon: const Icon(Icons.event_rounded),
            label: Text(
              _dueDate == null
                  ? 'Add Settlement Deadline (Optional)'
                  : 'Due: ${DateFormat('dd MMM yyyy').format(_dueDate!)}',
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildStep2() {
    return Container(
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: context.cardColor,
        borderRadius: BorderRadius.circular(16),
        border: Border.all(color: context.borderColor),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Expanded(
                child: ChoiceChip(
                  label: const Center(child: Text('Equal Split')),
                  selected: !_isCustomSplit,
                  selectedColor: context.softGreen,
                  onSelected: (_) => setState(() => _isCustomSplit = false),
                ),
              ),
              const SizedBox(width: 10),
              Expanded(
                child: ChoiceChip(
                  label: const Center(child: Text('Custom Amounts')),
                  selected: _isCustomSplit,
                  selectedColor: context.softGreen,
                  onSelected: (_) => setState(() => _isCustomSplit = true),
                ),
              ),
            ],
          ),
          const SizedBox(height: 16),
          ...widget.group.members.map((m) {
            if (!_isCustomSplit) {
              final checked = _selectedMembers.contains(m.email);
              return CheckboxListTile(
                value: checked,
                activeColor: AppColors.primaryGreen,
                title: Text(m.name,
                    style: TextStyle(
                        fontWeight: FontWeight.w700, color: context.textColor)),
                subtitle: Text(checked && _selectedMembers.isNotEmpty
                    ? '${widget.currency}${(_totalAmount / _selectedMembers.length).toStringAsFixed(2)}'
                    : '${widget.currency}0.00'),
                onChanged: (val) {
                  setState(() {
                    if (val == true) {
                      _selectedMembers.add(m.email);
                    } else {
                      _selectedMembers.remove(m.email);
                    }
                  });
                },
              );
            } else {
              return Padding(
                padding: const EdgeInsets.only(bottom: 10),
                child: Row(
                  children: [
                    Expanded(
                      child: Text(m.name,
                          style: TextStyle(
                              fontWeight: FontWeight.w700,
                              color: context.textColor)),
                    ),
                    SizedBox(
                      width: 120,
                      child: TextField(
                        controller: _customCtrls[m.email],
                        keyboardType: const TextInputType.numberWithOptions(
                            decimal: true),
                        decoration:
                            InputDecoration(prefixText: '${widget.currency} '),
                      ),
                    ),
                  ],
                ),
              );
            }
          }),
        ],
      ),
    );
  }

  Widget _buildStep3() {
    final splits = _buildSplits();
    return Container(
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: context.cardColor,
        borderRadius: BorderRadius.circular(16),
        border: Border.all(color: context.borderColor),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            'Bill details',
            style: TextStyle(
                fontSize: 16,
                fontWeight: FontWeight.w900,
                color: context.textColor),
          ),
          const Divider(height: 22),
          _billRow('Expense', _titleCtrl.text),
          _billRow('Baggage Tag', _category),
          _billRow('Paid by', widget.group.nameForEmail(_paidByEmail)),
          if (_dueDate != null)
            _billRow('Deadline', DateFormat('dd MMM yyyy').format(_dueDate!)),
          const Divider(height: 22),
          ...splits.entries.map(
            (e) => _billRow(
              widget.group.nameForEmail(e.key),
              '${widget.currency}${e.value.toStringAsFixed(2)}',
            ),
          ),
          const Divider(height: 22),
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              Text('Grand Total',
                  style: TextStyle(
                      fontWeight: FontWeight.w900,
                      fontSize: 15,
                      color: context.textColor)),
              Text(
                '${widget.currency}${_totalAmount.toStringAsFixed(2)}',
                style: TextStyle(
                  fontWeight: FontWeight.w900,
                  fontSize: 17,
                  color: context.greenAccent,
                ),
              ),
            ],
          ),
        ],
      ),
    );
  }

  Widget _billRow(String label, String value) {
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 5),
      child: Row(
        mainAxisAlignment: MainAxisAlignment.spaceBetween,
        children: [
          Text(label, style: TextStyle(color: context.mutedColor)),
          Text(value,
              style: TextStyle(
                  fontWeight: FontWeight.w700, color: context.textColor)),
        ],
      ),
    );
  }

  Widget _buildSuccessScreen() {
    return Scaffold(
      backgroundColor: context.bgColor,
      body: Center(
        child: Padding(
          padding: const EdgeInsets.all(28),
          child: TweenAnimationBuilder<double>(
            tween: Tween(begin: 0.7, end: 1.0),
            duration: const Duration(milliseconds: 450),
            curve: Curves.elasticOut,
            builder: (_, scale, child) => Transform.scale(scale: scale, child: child),
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                Container(
                  padding: const EdgeInsets.all(22),
                  decoration: BoxDecoration(
                    color: context.headerStripBg,
                    shape: BoxShape.circle,
                  ),
                  child: Icon(
                    Icons.flight_takeoff_rounded,
                    size: 56,
                    color: context.isDark
                        ? AppColors.headerYellow
                        : AppColors.lightText,
                  ),
                ),
                const SizedBox(height: 22),
                Text(
                  'Expense Cleared!',
                  style: TextStyle(
                      fontSize: 22,
                      fontWeight: FontWeight.w900,
                      color: context.textColor),
                ),
                const SizedBox(height: 10),
                Container(
                  padding:
                      const EdgeInsets.symmetric(horizontal: 14, vertical: 6),
                  decoration: BoxDecoration(
                    color: AppColors.primaryGreen,
                    borderRadius: BorderRadius.circular(20),
                  ),
                  child: Text(
                    'Logged to ${widget.group.flightCode}',
                    style: const TextStyle(
                      color: Colors.white,
                      fontWeight: FontWeight.w700,
                      fontSize: 12,
                    ),
                  ),
                ),
                const SizedBox(height: 28),
                OutlinedButton(
                  style: OutlinedButton.styleFrom(
                    foregroundColor: context.greenAccent,
                    side: BorderSide(color: context.greenAccent),
                    padding: const EdgeInsets.symmetric(
                        horizontal: 28, vertical: 14),
                    shape: RoundedRectangleBorder(
                      borderRadius: BorderRadius.circular(12),
                    ),
                  ),
                  onPressed: () => Navigator.pop(context),
                  child: const Text(
                    'Back to Flight Manifest',
                    style: TextStyle(fontWeight: FontWeight.w800),
                  ),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}