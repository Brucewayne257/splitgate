import 'package:firebase_auth/firebase_auth.dart';
import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:intl/intl.dart';
import '../cubits/analytics_cubit.dart';
import '../cubits/group_cubit.dart';
import '../cubits/theme_cubit.dart';
import '../models/models.dart';
import '../theme/app_theme.dart';
import '../widgets/boarding_pass_card.dart';
import 'analytics_screen.dart';
import 'calendar_screen.dart';
import 'group_detail_screen.dart';
import 'settings_screen.dart';

class DashboardScreen extends StatefulWidget {
  final User user;
  const DashboardScreen({super.key, required this.user});

  @override
  State<DashboardScreen> createState() => _DashboardScreenState();
}

class _DashboardScreenState extends State<DashboardScreen> {
  int _tabIndex = 0;
  String _searchQuery = '';
  String _currency = '₹';

  @override
  void initState() {
    super.initState();
    final email = widget.user.email ?? '';
    context.read<GroupCubit>().watchUserGroups(email);
    context.read<AnalyticsCubit>().initForUser(email);
  }

  void _showJoinFlightSheet() {
    final codeCtrl = TextEditingController();
    final passCtrl = TextEditingController();
    String? errorMsg;
    bool joining = false;

    showModalBottomSheet(
      context: context,
      isScrollControlled: true,
      backgroundColor: context.cardColor,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(24)),
      ),
      builder: (ctx) => StatefulBuilder(
        builder: (ctx, setModalState) => Padding(
          padding: EdgeInsets.fromLTRB(
            20,
            20,
            20,
            MediaQuery.of(ctx).viewInsets.bottom + 24,
          ),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              Row(
                mainAxisAlignment: MainAxisAlignment.spaceBetween,
                children: [
                  Text(
                    'Self Check-In (Join Flight)',
                    style: TextStyle(
                      fontSize: 18,
                      fontWeight: FontWeight.w800,
                      color: context.textColor,
                    ),
                  ),
                  IconButton(
                    onPressed: () => Navigator.pop(ctx),
                    icon: const Icon(Icons.close),
                  ),
                ],
              ),
              const SizedBox(height: 10),
              TextField(
                controller: codeCtrl,
                textCapitalization: TextCapitalization.characters,
                decoration: const InputDecoration(
                  labelText: 'Flight ID',
                  hintText: 'e.g. SG-4829',
                  prefixIcon: Icon(Icons.airplane_ticket_outlined),
                ),
              ),
              const SizedBox(height: 12),
              TextField(
                controller: passCtrl,
                decoration: const InputDecoration(
                  labelText: 'Boarding Passcode',
                  hintText: 'e.g. 7492',
                  prefixIcon: Icon(Icons.key_rounded),
                ),
              ),
              if (errorMsg != null) ...[
                const SizedBox(height: 10),
                Text(
                  errorMsg!,
                  style: const TextStyle(
                    color: AppColors.dangerRed,
                    fontWeight: FontWeight.w700,
                    fontSize: 12.5,
                  ),
                ),
              ],
              const SizedBox(height: 18),
              ElevatedButton(
                onPressed: joining
                    ? null
                    : () async {
                        setModalState(() {
                          joining = true;
                          errorMsg = null;
                        });
                        final err = await context
                            .read<GroupCubit>()
                            .joinGroupByCode(
                              flightCode: codeCtrl.text,
                              passcode: passCtrl.text,
                              userName: widget.user.displayName ??
                                  (widget.user.email?.split('@').first ??
                                      'Passenger'),
                              userEmail: widget.user.email ?? '',
                            );
                        if (!ctx.mounted) return;
                        if (err != null) {
                          setModalState(() {
                            joining = false;
                            errorMsg = err;
                          });
                        } else {
                          Navigator.pop(ctx);
                          ScaffoldMessenger.of(context).showSnackBar(
                            const SnackBar(
                              backgroundColor: AppColors.primaryGreen,
                              content: Text('Cleared! Added to flight manifest.'),
                            ),
                          );
                        }
                      },
                child: joining
                    ? const SizedBox(
                        height: 20,
                        width: 20,
                        child: CircularProgressIndicator(
                            color: Colors.white, strokeWidth: 2),
                      )
                    : const Text('Board Flight'),
              ),
            ],
          ),
        ),
      ),
    );
  }

  void _showCreateGroupSheet() {
    final nameCtrl = TextEditingController();
    final passCtrl = TextEditingController();
    final budgetCtrl = TextEditingController();
    final memberNameCtrl = TextEditingController();
    final memberEmailCtrl = TextEditingController();
    final addedMembers = <GroupMember>[];
    DateTime? selectedDeadline;

    showModalBottomSheet(
      context: context,
      isScrollControlled: true,
      backgroundColor: context.cardColor,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(24)),
      ),
      builder: (ctx) => StatefulBuilder(
        builder: (ctx, setModalState) => Padding(
          padding: EdgeInsets.fromLTRB(
            20,
            20,
            20,
            MediaQuery.of(ctx).viewInsets.bottom + 24,
          ),
          child: SingleChildScrollView(
            child: Column(
              mainAxisSize: MainAxisSize.min,
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                Row(
                  mainAxisAlignment: MainAxisAlignment.spaceBetween,
                  children: [
                    Text(
                      'Schedule New Flight',
                      style: TextStyle(
                        fontSize: 18,
                        fontWeight: FontWeight.w800,
                        color: context.textColor,
                      ),
                    ),
                    IconButton(
                      onPressed: () => Navigator.pop(ctx),
                      icon: const Icon(Icons.close),
                    ),
                  ],
                ),
                const SizedBox(height: 10),
                TextField(
                  controller: nameCtrl,
                  decoration: const InputDecoration(
                    labelText: 'Flight / Group Name',
                    hintText: 'e.g. Hostel Dinner, Goa Trip',
                    prefixIcon: Icon(Icons.flight_takeoff_rounded),
                  ),
                ),
                const SizedBox(height: 12),
                Row(
                  children: [
                    Expanded(
                      child: TextField(
                        controller: passCtrl,
                        decoration: const InputDecoration(
                          labelText: 'Join Passcode',
                          hintText: 'Auto if blank',
                          prefixIcon: Icon(Icons.key_rounded),
                        ),
                      ),
                    ),
                    const SizedBox(width: 10),
                    Expanded(
                      child: TextField(
                        controller: budgetCtrl,
                        keyboardType: TextInputType.number,
                        decoration: InputDecoration(
                          labelText: 'Fuel Cap ($_currency)',
                          hintText: 'Optional',
                        ),
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 12),
                OutlinedButton.icon(
                  onPressed: () async {
                    final picked = await showDatePicker(
                      context: ctx,
                      initialDate: DateTime.now().add(const Duration(days: 7)),
                      firstDate: DateTime.now(),
                      lastDate: DateTime.now().add(const Duration(days: 365)),
                    );
                    if (picked != null) {
                      setModalState(() => selectedDeadline = picked);
                    }
                  },
                  icon: const Icon(Icons.event_rounded),
                  label: Text(
                    selectedDeadline == null
                        ? 'Set Settlement Deadline (Optional)'
                        : 'Deadline: ${DateFormat('dd MMM yyyy').format(selectedDeadline!)}',
                  ),
                ),
                const SizedBox(height: 14),
                Text(
                  'ADD CO-PASSENGERS (OR LET THEM SELF-JOIN)',
                  style: TextStyle(
                    fontSize: 10.5,
                    fontWeight: FontWeight.w700,
                    color: context.mutedColor,
                  ),
                ),
                const SizedBox(height: 8),
                Row(
                  children: [
                    Expanded(
                      child: TextField(
                        controller: memberNameCtrl,
                        decoration: const InputDecoration(hintText: 'Name'),
                      ),
                    ),
                    const SizedBox(width: 8),
                    Expanded(
                      child: TextField(
                        controller: memberEmailCtrl,
                        decoration: const InputDecoration(hintText: 'Email'),
                      ),
                    ),
                    const SizedBox(width: 6),
                    IconButton.filled(
                      style: IconButton.styleFrom(
                        backgroundColor: AppColors.primaryGreen,
                      ),
                      onPressed: () {
                        if (memberNameCtrl.text.trim().isNotEmpty &&
                            memberEmailCtrl.text.trim().contains('@')) {
                          setModalState(() {
                            addedMembers.add(GroupMember(
                              email: memberEmailCtrl.text.trim().toLowerCase(),
                              name: memberNameCtrl.text.trim(),
                            ));
                            memberNameCtrl.clear();
                            memberEmailCtrl.clear();
                          });
                        }
                      },
                      icon: const Icon(Icons.add, color: Colors.white),
                    ),
                  ],
                ),
                if (addedMembers.isNotEmpty) ...[
                  const SizedBox(height: 8),
                  Wrap(
                    spacing: 6,
                    children: addedMembers
                        .map((m) => Chip(
                              label: Text(m.name),
                              onDeleted: () =>
                                  setModalState(() => addedMembers.remove(m)),
                            ))
                        .toList(),
                  ),
                ],
                const SizedBox(height: 18),
                ElevatedButton(
                  onPressed: () async {
                    if (nameCtrl.text.trim().isEmpty) return;
                    final created = await context.read<GroupCubit>().createGroup(
                          groupName: nameCtrl.text,
                          creatorName: widget.user.displayName ??
                              (widget.user.email?.split('@').first ?? 'Captain'),
                          creatorEmail: widget.user.email ?? '',
                          customPasscode: passCtrl.text,
                          deadline: selectedDeadline,
                          budgetLimit:
                              double.tryParse(budgetCtrl.text.trim()) ?? 0.0,
                          initialMembers: addedMembers,
                        );
                    if (ctx.mounted) {
                      Navigator.pop(ctx);
                      ScaffoldMessenger.of(context).showSnackBar(
                        SnackBar(
                          backgroundColor: AppColors.primaryGreen,
                          content: Text(
                            'Gate Open: ${created.flightCode} • Passcode ${created.passcode}',
                          ),
                        ),
                      );
                    }
                  },
                  child: const Text('Open Boarding Gate'),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final pages = [
      _buildHomeTerminal(),
      AnalyticsScreen(
        userEmail: widget.user.email ?? '',
        currency: _currency,
      ),
      CalendarScreen(
        currentUserEmail: widget.user.email ?? '',
        currency: _currency,
      ),
      SettingsScreen(
        user: widget.user,
        currency: _currency,
        onCurrencyChanged: (c) => setState(() => _currency = c),
      ),
    ];

    return BlocListener<GroupCubit, GroupState>(
      listener: (context, state) {
        if (state is GroupLoaded) {
          context.read<AnalyticsCubit>().syncGroups(state.groups);
        }
      },
      child: Scaffold(
        body: AnimatedSwitcher(
          duration: const Duration(milliseconds: 220),
          child: KeyedSubtree(
            key: ValueKey(_tabIndex),
            child: pages[_tabIndex],
          ),
        ),
        bottomNavigationBar: BottomNavigationBar(
          currentIndex: _tabIndex,
          onTap: (i) => setState(() => _tabIndex = i),
          type: BottomNavigationBarType.fixed,
          backgroundColor: context.cardColor,
          selectedItemColor: context.greenAccent,
          unselectedItemColor: context.mutedColor,
          items: const [
            BottomNavigationBarItem(
              icon: Icon(Icons.flight_rounded),
              label: 'Terminal',
            ),
            BottomNavigationBarItem(
              icon: Icon(Icons.radar_rounded),
              label: 'Radar',
            ),
            BottomNavigationBarItem(
              icon: Icon(Icons.calendar_month_rounded),
              label: 'Schedule',
            ),
            BottomNavigationBarItem(
              icon: Icon(Icons.tune_rounded),
              label: 'Settings',
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildHomeTerminal() {
    final displayName = widget.user.displayName ??
        widget.user.email?.split('@').first ??
        'Passenger';
    final isDark = context.isDark;

    return Stack(
      children: [
        Column(
          children: [
            // Airport Terminal Header (Day Yellow / Night Runway)
            Container(
              padding: const EdgeInsets.fromLTRB(16, 50, 16, 16),
              decoration: BoxDecoration(
                gradient: LinearGradient(
                  begin: Alignment.topCenter,
                  end: Alignment.bottomCenter,
                  colors: isDark
                      ? const [AppColors.darkCardElevated, AppColors.darkCard]
                      : const [
                          AppColors.headerYellow,
                          AppColors.headerYellowSoft
                        ],
                ),
              ),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Row(
                    children: [
                      CircleAvatar(
                        radius: 20,
                        backgroundColor: AppColors.primaryGreen,
                        child: Text(
                          displayName[0].toUpperCase(),
                          style: const TextStyle(
                            color: Colors.white,
                            fontWeight: FontWeight.w800,
                          ),
                        ),
                      ),
                      const SizedBox(width: 12),
                      Expanded(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Text(
                              'SplitGate Terminal',
                              style: TextStyle(
                                fontSize: 18,
                                fontWeight: FontWeight.w900,
                                color: context.textColor,
                              ),
                            ),
                            Text(
                              'Captain $displayName',
                              style: TextStyle(
                                fontSize: 12.5,
                                fontWeight: FontWeight.w600,
                                color: context.mutedColor,
                              ),
                            ),
                          ],
                        ),
                      ),
                      IconButton(
                        tooltip: 'Join Flight by ID',
                        onPressed: _showJoinFlightSheet,
                        icon: Icon(Icons.qr_code_scanner_rounded,
                            color: context.textColor),
                      ),
                      IconButton(
                        tooltip: 'Toggle Light / Dark',
                        onPressed: () =>
                            context.read<ThemeCubit>().toggleTheme(),
                        icon: Icon(
                          isDark
                              ? Icons.light_mode_rounded
                              : Icons.dark_mode_rounded,
                          color: context.textColor,
                        ),
                      ),
                    ],
                  ),
                  const SizedBox(height: 12),
                  TextField(
                    onChanged: (v) =>
                        setState(() => _searchQuery = v.toLowerCase()),
                    decoration: InputDecoration(
                      hintText: 'Search flights, codes, gates...',
                      prefixIcon: const Icon(Icons.search_rounded),
                      filled: true,
                      fillColor:
                          isDark ? AppColors.darkBg : Colors.white,
                      contentPadding: const EdgeInsets.symmetric(vertical: 0),
                      border: OutlineInputBorder(
                        borderRadius: BorderRadius.circular(12),
                        borderSide: BorderSide.none,
                      ),
                    ),
                  ),
                ],
              ),
            ),

            // Live Departure Balance Strip (Purely Functional, No Promo Copy)
            BlocBuilder<AnalyticsCubit, AnalyticsState>(
              builder: (context, aState) {
                return Padding(
                  padding: const EdgeInsets.fromLTRB(16, 12, 16, 4),
                  child: Row(
                    children: [
                      Expanded(
                        child: _miniStat(
                          'OWED TO YOU',
                          '+$_currency${aState.totalOwedToMe.toStringAsFixed(0)}',
                          context.greenAccent,
                        ),
                      ),
                      const SizedBox(width: 10),
                      Expanded(
                        child: _miniStat(
                          'YOU OWE',
                          '-$_currency${aState.totalIOwe.toStringAsFixed(0)}',
                          aState.totalIOwe > 0
                              ? AppColors.dangerRed
                              : context.mutedColor,
                        ),
                      ),
                    ],
                  ),
                );
              },
            ),

            // Active Flights List
            Expanded(
              child: BlocBuilder<GroupCubit, GroupState>(
                builder: (context, state) {
                  if (state is GroupLoading) {
                    return const Center(child: CircularProgressIndicator());
                  }
                  if (state is GroupError) {
                    return Center(child: Text('Error: ${state.message}'));
                  }
                  final groups = (state as GroupLoaded)
                      .groups
                      .where((g) =>
                          g.name.toLowerCase().contains(_searchQuery) ||
                          g.flightCode.toLowerCase().contains(_searchQuery))
                      .toList();

                  if (groups.isEmpty) {
                    return Center(
                      child: Padding(
                        padding: const EdgeInsets.all(28),
                        child: Column(
                          mainAxisSize: MainAxisSize.min,
                          children: [
                            Icon(Icons.airplane_ticket_outlined,
                                size: 56, color: context.mutedColor),
                            const SizedBox(height: 12),
                            Text(
                              'No Active Flights',
                              style: TextStyle(
                                  fontSize: 17,
                                  fontWeight: FontWeight.w800,
                                  color: context.textColor),
                            ),
                            const SizedBox(height: 6),
                            Text(
                              'Create a flight below or tap the top-right scanner icon to join one with a Flight ID.',
                              textAlign: TextAlign.center,
                              style: TextStyle(color: context.mutedColor),
                            ),
                          ],
                        ),
                      ),
                    );
                  }

                  return ListView.builder(
                    padding: const EdgeInsets.fromLTRB(16, 10, 16, 92),
                    itemCount: groups.length,
                    itemBuilder: (_, idx) {
                      final group = groups[idx];
                      return BoardingPassCard(
                        group: group,
                        index: idx,
                        onTap: () {
                          Navigator.push(
                            context,
                            MaterialPageRoute(
                              builder: (_) => GroupDetailScreen(
                                group: group,
                                currentUserEmail: widget.user.email ?? '',
                                currency: _currency,
                              ),
                            ),
                          );
                        },
                      );
                    },
                  );
                },
              ),
            ),
          ],
        ),

        // Floating Emerald Green Action Pill (Matches Reference Theme)
        Positioned(
          left: 16,
          right: 16,
          bottom: 14,
          child: BlocBuilder<GroupCubit, GroupState>(
            builder: (context, state) {
              final count = state is GroupLoaded ? state.groups.length : 0;
              return Row(
                children: [
                  Expanded(
                    child: GestureDetector(
                      onTap: _showCreateGroupSheet,
                      child: Container(
                        padding: const EdgeInsets.symmetric(
                            horizontal: 16, vertical: 14),
                        decoration: BoxDecoration(
                          color: AppColors.primaryGreen,
                          borderRadius: BorderRadius.circular(14),
                          boxShadow: const [
                            BoxShadow(
                              color: Color(0x330C831F),
                              blurRadius: 12,
                              offset: Offset(0, 6),
                            ),
                          ],
                        ),
                        child: Row(
                          mainAxisAlignment: MainAxisAlignment.spaceBetween,
                          children: [
                            Row(
                              children: [
                                Container(
                                  padding: const EdgeInsets.all(6),
                                  decoration: BoxDecoration(
                                    color: const Color(0x2EFFFFFF),
                                    borderRadius: BorderRadius.circular(8),
                                  ),
                                  child: const Icon(Icons.flight_takeoff_rounded,
                                      color: Colors.white, size: 18),
                                ),
                                const SizedBox(width: 10),
                                Text(
                                  '$count Active Flight${count == 1 ? '' : 's'}',
                                  style: const TextStyle(
                                    color: Colors.white,
                                    fontWeight: FontWeight.w800,
                                    fontSize: 13.5,
                                  ),
                                ),
                              ],
                            ),
                            const Row(
                              children: [
                                Text(
                                  'New Flight',
                                  style: TextStyle(
                                    color: Colors.white,
                                    fontWeight: FontWeight.w800,
                                    fontSize: 14,
                                  ),
                                ),
                                SizedBox(width: 4),
                                Icon(Icons.arrow_right_rounded,
                                    color: Colors.white),
                              ],
                            ),
                          ],
                        ),
                      ),
                    ),
                  ),
                ],
              );
            },
          ),
        ),
      ],
    );
  }

  Widget _miniStat(String label, String value, Color valueColor) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 10),
      decoration: BoxDecoration(
        color: context.cardColor,
        borderRadius: BorderRadius.circular(12),
        border: Border.all(color: context.borderColor),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            label,
            style: TextStyle(
              fontSize: 10,
              fontWeight: FontWeight.w800,
              letterSpacing: 0.7,
              color: context.mutedColor,
            ),
          ),
          const SizedBox(height: 2),
          Text(
            value,
            style: TextStyle(
              fontSize: 16,
              fontWeight: FontWeight.w900,
              color: valueColor,
            ),
          ),
        ],
      ),
    );
  }
}