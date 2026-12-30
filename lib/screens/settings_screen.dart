import 'package:firebase_auth/firebase_auth.dart';
import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import '../cubits/analytics_cubit.dart';
import '../cubits/auth_cubit.dart';
import '../cubits/theme_cubit.dart';
import '../theme/app_theme.dart';

class SettingsScreen extends StatelessWidget {
  final User user;
  final String currency;
  final ValueChanged<String> onCurrencyChanged;

  const SettingsScreen({
    super.key,
    required this.user,
    required this.currency,
    required this.onCurrencyChanged,
  });

  void _editLimits(BuildContext context) {
    final current = context.read<AnalyticsCubit>().state.limits;
    final wCtrl = TextEditingController(text: current.weeklyLimit.toStringAsFixed(0));
    final mCtrl = TextEditingController(text: current.monthlyLimit.toStringAsFixed(0));

    showDialog(
      context: context,
      builder: (ctx) => AlertDialog(
        backgroundColor: context.cardColor,
        title: const Text('Spending Limits'),
        content: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            TextField(
              controller: wCtrl,
              keyboardType: TextInputType.number,
              decoration: InputDecoration(labelText: 'Weekly Limit ($currency)'),
            ),
            const SizedBox(height: 12),
            TextField(
              controller: mCtrl,
              keyboardType: TextInputType.number,
              decoration: InputDecoration(labelText: 'Monthly Limit ($currency)'),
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
              final w = double.tryParse(wCtrl.text) ?? current.weeklyLimit;
              final m = double.tryParse(mCtrl.text) ?? current.monthlyLimit;
              await context
                  .read<AnalyticsCubit>()
                  .saveLimits(weeklyLimit: w, monthlyLimit: m);
              if (ctx.mounted) Navigator.pop(ctx);
            },
            child: const Text('Save'),
          ),
        ],
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final name = user.displayName ?? user.email?.split('@').first ?? 'Passenger';

    return Scaffold(
      appBar: AppBar(title: const Text('Terminal Settings')),
      body: ListView(
        padding: const EdgeInsets.all(16),
        children: [
          Container(
            padding: const EdgeInsets.all(16),
            decoration: BoxDecoration(
              color: context.cardColor,
              borderRadius: BorderRadius.circular(16),
              border: Border.all(color: context.borderColor),
            ),
            child: Row(
              children: [
                CircleAvatar(
                  radius: 26,
                  backgroundColor: AppColors.headerYellow,
                  child: Text(
                    name[0].toUpperCase(),
                    style: const TextStyle(
                      fontSize: 20,
                      fontWeight: FontWeight.w900,
                      color: AppColors.lightText,
                    ),
                  ),
                ),
                const SizedBox(width: 14),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(name,
                          style: TextStyle(
                              fontSize: 17,
                              fontWeight: FontWeight.w800,
                              color: context.textColor)),
                      Text(user.email ?? '',
                          style: TextStyle(color: context.mutedColor)),
                    ],
                  ),
                ),
              ],
            ),
          ),
          const SizedBox(height: 16),
          Container(
            decoration: BoxDecoration(
              color: context.cardColor,
              borderRadius: BorderRadius.circular(16),
              border: Border.all(color: context.borderColor),
            ),
            child: Column(
              children: [
                BlocBuilder<ThemeCubit, ThemeMode>(
                  builder: (context, mode) {
                    final isDark = mode == ThemeMode.dark;
                    return SwitchListTile(
                      secondary: Icon(
                        isDark
                            ? Icons.dark_mode_rounded
                            : Icons.light_mode_rounded,
                        color: context.greenAccent,
                      ),
                      title: Text(
                        isDark ? 'Night Runway (Dark)' : 'Day Terminal (Light)',
                        style: TextStyle(
                            fontWeight: FontWeight.w700,
                            color: context.textColor),
                      ),
                      value: isDark,
                      activeColor: AppColors.primaryGreen,
                      onChanged: (_) =>
                          context.read<ThemeCubit>().toggleTheme(),
                    );
                  },
                ),
                const Divider(height: 1),
                ListTile(
                  leading: Icon(Icons.currency_exchange_rounded,
                      color: context.greenAccent),
                  title: Text('Currency',
                      style: TextStyle(
                          fontWeight: FontWeight.w700,
                          color: context.textColor)),
                  trailing: DropdownButton<String>(
                    value: currency,
                    underline: const SizedBox(),
                    items: const [
                      DropdownMenuItem(value: '₹', child: Text('₹ INR')),
                      DropdownMenuItem(value: '\$', child: Text('\$ USD')),
                      DropdownMenuItem(value: '€', child: Text('€ EUR')),
                    ],
                    onChanged: (v) {
                      if (v != null) onCurrencyChanged(v);
                    },
                  ),
                ),
                const Divider(height: 1),
                BlocBuilder<AnalyticsCubit, AnalyticsState>(
                  builder: (context, aState) {
                    return ListTile(
                      leading: Icon(Icons.local_gas_station_rounded,
                          color: context.greenAccent),
                      title: Text('Weekly & Monthly Limits',
                          style: TextStyle(
                              fontWeight: FontWeight.w700,
                              color: context.textColor)),
                      subtitle: Text(
                        'W: $currency${aState.limits.weeklyLimit.toStringAsFixed(0)}  •  M: $currency${aState.limits.monthlyLimit.toStringAsFixed(0)}',
                        style: TextStyle(color: context.mutedColor),
                      ),
                      trailing: const Icon(Icons.chevron_right_rounded),
                      onTap: () => _editLimits(context),
                    );
                  },
                ),
              ],
            ),
          ),
          const SizedBox(height: 24),
          ElevatedButton.icon(
            style: ElevatedButton.styleFrom(
              backgroundColor: AppColors.dangerRed,
            ),
            onPressed: () => context.read<AuthCubit>().signOut(),
            icon: const Icon(Icons.logout_rounded),
            label: const Text('Depart Terminal (Sign Out)'),
          ),
        ],
      ),
    );
  }
}