import 'package:firebase_auth/firebase_auth.dart';
import 'package:firebase_core/firebase_core.dart';
import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'cubits/analytics_cubit.dart';
import 'cubits/auth_cubit.dart';
import 'cubits/group_cubit.dart';
import 'cubits/theme_cubit.dart';
import 'firebase_options.dart';
import 'screens/auth_screen.dart';
import 'screens/dashboard_screen.dart';
import 'screens/takeoff_transition_screen.dart';
import 'theme/app_theme.dart';

void main() async {
  WidgetsFlutterBinding.ensureInitialized();
  await Firebase.initializeApp(
    options: DefaultFirebaseOptions.currentPlatform,
  );
  runApp(const SplitGateApp());
}

class SplitGateApp extends StatelessWidget {
  const SplitGateApp({super.key});

  @override
  Widget build(BuildContext context) {
    return MultiBlocProvider(
      providers: [
        BlocProvider(create: (_) => ThemeCubit()),
        BlocProvider(create: (_) => AuthCubit()),
        BlocProvider(create: (_) => GroupCubit()),
        BlocProvider(create: (_) => AnalyticsCubit()),
      ],
      child: BlocBuilder<ThemeCubit, ThemeMode>(
        builder: (context, themeMode) {
          return MaterialApp(
            title: 'SplitGate',
            debugShowCheckedModeBanner: false,
            theme: AppTheme.lightTheme,
            darkTheme: AppTheme.darkTheme,
            themeMode: themeMode,
            home: BlocBuilder<AuthCubit, AuthState>(
              builder: (context, state) {
                if (state is Authenticated) {
                  return _BoardingGate(
                    key: ValueKey(state.user.uid),
                    user: state.user,
                  );
                }
                return const AuthScreen();
              },
            ),
          );
        },
      ),
    );
  }
}

/// Plays the runway-to-clouds takeoff sequence once after login/signup/launch.
class _BoardingGate extends StatefulWidget {
  final User user;
  const _BoardingGate({super.key, required this.user});

  @override
  State<_BoardingGate> createState() => _BoardingGateState();
}

class _BoardingGateState extends State<_BoardingGate> {
  bool _takeoffComplete = false;

  @override
  Widget build(BuildContext context) {
    final name = widget.user.displayName ??
        widget.user.email?.split('@').first ??
        'Captain';

    return AnimatedSwitcher(
      duration: const Duration(milliseconds: 420),
      child: _takeoffComplete
          ? DashboardScreen(user: widget.user)
          : TakeoffTransitionScreen(
              passengerName: name,
              onComplete: () {
                if (mounted) setState(() => _takeoffComplete = true);
              },
            ),
    );
  }
}