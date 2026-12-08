import 'dart:async';

import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:lab1_counter/domain/models/user_model.dart';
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

class RegistrationScreen extends StatefulWidget {
  const RegistrationScreen({super.key});

  @override
  State<RegistrationScreen> createState() => _RegistrationScreenState();
}

class _RegistrationScreenState extends State<RegistrationScreen> {
  final _formKey = GlobalKey<FormState>();
  final _nameCtrl = TextEditingController();
  final _emailCtrl = TextEditingController();
  final _passCtrl = TextEditingController();

  @override
  void dispose() {
    _nameCtrl.dispose();
    _emailCtrl.dispose();
    _passCtrl.dispose();
    super.dispose();
  }

  void _handleRegister() {
    if (!(_formKey.currentState?.validate() ?? false)) {
      return;
    }
    final user = UserModel(
      name: _nameCtrl.text.trim(),
      email: _emailCtrl.text.trim(),
      password: _passCtrl.text,
    );
    unawaited(context.read<AuthCubit>().register(user));
  }

  void _onAuthStateChanged(BuildContext context, AuthState state) {
    if (!(ModalRoute.of(context)?.isCurrent ?? false)) {
      return;
    }
    if (state is AuthAuthenticated) {
      unawaited(context.read<NodesCubit>().loadNodes());
      unawaited(context.read<RealtimeCubit>().start());
      unawaited(
        Navigator.pushNamedAndRemoveUntil(context, '/dashboard', (_) => false),
      );
    } else if (state is AuthError && state.isOffline) {
      showErrorSnackBar(context, state.message);
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: const Text('Реєстрація')),
      body: BlocConsumer<AuthCubit, AuthState>(
        listener: _onAuthStateChanged,
        builder: (context, state) {
          final isLoading = state is AuthLoading;
          final error = state is AuthError && !state.isOffline
              ? state.message
              : null;

          return AuthFormShell(
            title: 'Створити акаунт',
            subtitle: 'Додайте свої мережеві вузли для віддаленого контролю',
            child: Form(
              key: _formKey,
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  CustomTextField(
                    label: "Ім'я користувача",
                    hint: 'Ілля Крупський',
                    icon: Icons.person_outline,
                    controller: _nameCtrl,
                    validator: AuthValidator.validateName,
                  ),
                  const SizedBox(height: 16),
                  CustomTextField(
                    label: 'Електронна пошта',
                    hint: 'user@example.com',
                    icon: Icons.email_outlined,
                    controller: _emailCtrl,
                    keyboardType: TextInputType.emailAddress,
                    validator: AuthValidator.validateEmail,
                  ),
                  const SizedBox(height: 16),
                  CustomTextField(
                    label: 'Пароль',
                    hint: 'Мінімум 8 символів',
                    icon: Icons.lock_outline,
                    controller: _passCtrl,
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
                    label: 'Зареєструватися',
                    icon: Icons.person_add_outlined,
                    isLoading: isLoading,
                    onPressed: _handleRegister,
                  ),
                  const SizedBox(height: 12),
                  TextButton(
                    onPressed: isLoading
                        ? null
                        : () {
                            context.read<AuthCubit>().clearError();
                            Navigator.pop(context);
                          },
                    child: const Text('Вже є акаунт? Повернутися до входу'),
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
