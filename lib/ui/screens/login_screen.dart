import 'dart:async';

import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:lab1_counter/domain/validators/auth_validator.dart';
import 'package:lab1_counter/logic/auth/auth_cubit.dart';
import 'package:lab1_counter/logic/auth/auth_state.dart';
import 'package:lab1_counter/logic/nodes/nodes_cubit.dart';
import 'package:lab1_counter/logic/realtime/realtime_cubit.dart';
import 'package:lab1_counter/ui/theme/app_theme.dart';
import 'package:lab1_counter/ui/widgets/auth_form_shell.dart';
import 'package:lab1_counter/ui/widgets/custom_text_field.dart';
import 'package:lab1_counter/ui/widgets/offline_banner.dart';
import 'package:lab1_counter/ui/widgets/primary_button.dart';
import 'package:material_ui/material_ui.dart';

class LoginScreen extends StatefulWidget {
  const LoginScreen({super.key});

  @override
  State<LoginScreen> createState() => _LoginScreenState();
}

class _LoginScreenState extends State<LoginScreen> {
  final _formKey = GlobalKey<FormState>();
  final _emailController = TextEditingController();
  final _passwordController = TextEditingController();

  @override
  void dispose() {
    _emailController.dispose();
    _passwordController.dispose();
    super.dispose();
  }

  void _handleLogin() {
    if (!(_formKey.currentState?.validate() ?? false)) {
      return;
    }
    unawaited(
      context.read<AuthCubit>().login(
        _emailController.text,
        _passwordController.text,
      ),
    );
  }

  void _onAuthStateChanged(BuildContext context, AuthState state) {
    if (!(ModalRoute.of(context)?.isCurrent ?? false)) {
      return;
    }
    if (state is AuthAuthenticated) {
      unawaited(context.read<NodesCubit>().loadNodes());
      unawaited(context.read<RealtimeCubit>().start());
      unawaited(Navigator.pushReplacementNamed(context, '/dashboard'));
    } else if (state is AuthError && state.isOffline) {
      showErrorSnackBar(context, state.message);
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      body: BlocConsumer<AuthCubit, AuthState>(
        listener: _onAuthStateChanged,
        builder: (context, state) {
          final isLoading = state is AuthLoading;
          final error = state is AuthError && !state.isOffline
              ? state.message
              : null;

          return AuthFormShell(
            title: 'Вхід у NetPulse',
            subtitle: 'Моніторинг та керування вузлами бездротової мережі',
            child: Form(
              key: _formKey,
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  CustomTextField(
                    label: 'Електронна пошта',
                    hint: 'user@example.com',
                    icon: Icons.email_outlined,
                    controller: _emailController,
                    keyboardType: TextInputType.emailAddress,
                    validator: AuthValidator.validateEmail,
                  ),
                  const SizedBox(height: 16),
                  CustomTextField(
                    label: 'Пароль',
                    hint: 'Введіть пароль',
                    icon: Icons.lock_outline,
                    controller: _passwordController,
                    obscureText: true,
                    validator: AuthValidator.validatePassword,
                  ),
                  if (error != null) ...[
                    const SizedBox(height: 12),
                    Text(
                      error,
                      textAlign: TextAlign.center,
                      style: const TextStyle(color: AppTheme.offline),
                    ),
                  ],
                  const SizedBox(height: 24),
                  PrimaryButton(
                    label: 'Увійти',
                    icon: Icons.login,
                    isLoading: isLoading,
                    onPressed: _handleLogin,
                  ),
                  const SizedBox(height: 12),
                  TextButton(
                    onPressed: isLoading
                        ? null
                        : () {
                            context.read<AuthCubit>().clearError();
                            unawaited(
                              Navigator.pushNamed(context, '/register'),
                            );
                          },
                    child: const Text('Немає акаунту? Зареєструватися'),
                  ),
                ],
              ),
            ),
          );
        },
      ),
    );
  }
}
