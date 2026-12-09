import 'dart:async';

import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:lab1_counter/di/service_locator.dart';
import 'package:lab1_counter/domain/models/user_model.dart';
import 'package:lab1_counter/domain/repositories/i_auth_repository.dart';
import 'package:lab1_counter/domain/services/i_network_service.dart';
import 'package:lab1_counter/logic/auth/auth_cubit.dart';
import 'package:lab1_counter/logic/flashlight/flashlight_cubit.dart';
import 'package:lab1_counter/logic/nodes/nodes_cubit.dart';
import 'package:lab1_counter/logic/realtime/realtime_cubit.dart';
import 'package:lab1_counter/ui/screens/dashboard_screen.dart';
import 'package:lab1_counter/ui/screens/login_screen.dart';
import 'package:lab1_counter/ui/screens/registration_screen.dart';
import 'package:lab1_counter/ui/screens/user_profile_screen.dart';
import 'package:lab1_counter/ui/theme/app_theme.dart';
import 'package:material_ui/material_ui.dart';

Future<void> main() async {
  WidgetsFlutterBinding.ensureInitialized();
  setupServiceLocator();

  UserModel? currentUser;
  try {
    currentUser = await sl<IAuthRepository>().getCurrentUser();
  } on Exception {
    currentUser = null;
  }
  final hasInternet = await sl<INetworkService>().hasInternetConnection();

  runApp(
    NetPulseApp(
      initialUser: currentUser,
      initialRoute: currentUser != null ? '/dashboard' : '/login',
      initialIsOnline: hasInternet,
    ),
  );
}

class NetPulseApp extends StatelessWidget {
  const NetPulseApp({
    this.initialUser,
    this.initialRoute = '/login',
    this.initialIsOnline = true,
    super.key,
  });

  final UserModel? initialUser;
  final String initialRoute;
  final bool initialIsOnline;

  @override
  Widget build(BuildContext context) {
    final loggedIn = initialUser != null;

    return MultiBlocProvider(
      providers: [
        BlocProvider<AuthCubit>(
          create: (_) => sl<AuthCubit>()..initSession(initialUser),
        ),
        BlocProvider<NodesCubit>(
          create: (_) {
            final cubit = sl<NodesCubit>();
            if (loggedIn) {
              unawaited(cubit.loadNodes());
            }
            return cubit;
          },
        ),
        BlocProvider<RealtimeCubit>(
          create: (_) {
            final cubit = sl<RealtimeCubit>()
              ..setInitialOnline(initialIsOnline);
            if (loggedIn) {
              unawaited(cubit.start());
            }
            return cubit;
          },
        ),
        BlocProvider<FlashlightCubit>(create: (_) => sl<FlashlightCubit>()),
      ],
      child: MaterialApp(
        title: 'NetPulse IoT',
        debugShowCheckedModeBanner: false,
        theme: AppTheme.darkTheme,
        scrollBehavior: const _NoStretchScrollBehavior(),
        initialRoute: initialRoute,
        routes: {
          '/login': (_) => const LoginScreen(),
          '/register': (_) => const RegistrationScreen(),
          '/dashboard': (_) => const DashboardScreen(),
          '/profile': (_) => const UserProfileScreen(),
        },
      ),
    );
  }
}

class _NoStretchScrollBehavior extends MaterialScrollBehavior {
  const _NoStretchScrollBehavior();

  @override
  Widget buildOverscrollIndicator(
    BuildContext context,
    Widget child,
    ScrollableDetails details,
  ) {
    return GlowingOverscrollIndicator(
      axisDirection: details.direction,
      color: AppTheme.accent,
      child: child,
    );
  }
}
