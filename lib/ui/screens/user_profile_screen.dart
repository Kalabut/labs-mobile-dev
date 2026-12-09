import 'dart:async';

import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:lab1_counter/domain/models/user_model.dart';
import 'package:lab1_counter/logic/auth/auth_cubit.dart';
import 'package:lab1_counter/logic/auth/auth_state.dart';
import 'package:lab1_counter/logic/nodes/nodes_cubit.dart';
import 'package:lab1_counter/logic/realtime/realtime_cubit.dart';
import 'package:lab1_counter/ui/theme/app_theme.dart';
import 'package:lab1_counter/ui/widgets/async_error_view.dart';
import 'package:lab1_counter/ui/widgets/primary_button.dart';
import 'package:lab1_counter/ui/widgets/profile_info_tile.dart';
import 'package:material_ui/material_ui.dart';

class UserProfileScreen extends StatelessWidget {
  const UserProfileScreen({super.key});

  Future<void> _confirmAndLogout(BuildContext context) async {
    final confirmed = await showDialog<bool>(
      context: context,
      builder: (ctx) => AlertDialog(
        title: const Text('Підтвердження виходу'),
        content: const Text('Завершити поточну сесію та вийти з акаунту?'),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(ctx, false),
            child: const Text('Скасувати'),
          ),
          FilledButton(
            style: FilledButton.styleFrom(backgroundColor: AppTheme.offline),
            onPressed: () => Navigator.pop(ctx, true),
            child: const Text('Вийти'),
          ),
        ],
      ),
    );
    if (confirmed == true && context.mounted) {
      unawaited(context.read<AuthCubit>().logout());
    }
  }

  Widget _buildProfile(BuildContext context, UserModel user) {
    final textTheme = Theme.of(context).textTheme;
    return SafeArea(
      child: Center(
        child: SingleChildScrollView(
          padding: const EdgeInsets.all(20),
          child: ConstrainedBox(
            constraints: const BoxConstraints(maxWidth: 520),
            child: Column(
              spacing: 8,
              children: [
                const CircleAvatar(
                  radius: 44,
                  backgroundColor: AppTheme.surface,
                  child: Icon(Icons.person, size: 44, color: AppTheme.accent),
                ),
                Text(
                  user.name,
                  style: textTheme.titleLarge?.copyWith(
                    fontWeight: FontWeight.bold,
                  ),
                ),
                Text(
                  'Адміністратор домашньої Mesh-мережі',
                  style: textTheme.bodyMedium?.copyWith(
                    color: AppTheme.textSecondary,
                  ),
                ),
                const SizedBox(height: 12),
                ProfileInfoTile(
                  icon: Icons.email_outlined,
                  title: 'Електронна пошта',
                  value: user.email,
                ),
                const ProfileInfoTile(
                  icon: Icons.speed,
                  title: 'Поріг тривоги пінгу',
                  value: '> 100 мс',
                ),
                const ProfileInfoTile(
                  icon: Icons.wifi_tethering,
                  title: 'Мінімальний сигнал RSSI',
                  value: '-75 dBm',
                ),
                const SizedBox(height: 12),
                PrimaryButton(
                  label: 'Вийти з акаунту',
                  icon: Icons.logout,
                  onPressed: () => unawaited(_confirmAndLogout(context)),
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
    return Scaffold(
      appBar: AppBar(title: const Text('Профіль користувача')),
      body: BlocConsumer<AuthCubit, AuthState>(
        listener: (context, state) {
          if (state is AuthUnauthenticated) {
            unawaited(context.read<RealtimeCubit>().stop());
            context.read<NodesCubit>().reset();
            unawaited(
              Navigator.pushNamedAndRemoveUntil(
                context,
                '/login',
                (_) => false,
              ),
            );
          }
        },
        builder: (context, state) {
          if (state is AuthLoading || state is AuthInitial) {
            return const Center(child: CircularProgressIndicator());
          }
          if (state is AuthError) {
            return AsyncErrorView(
              message: state.message,
              onRetry: () => unawaited(context.read<AuthCubit>().loadProfile()),
            );
          }
          if (state is AuthAuthenticated) {
            return _buildProfile(context, state.user);
          }
          return const Center(child: CircularProgressIndicator());
        },
      ),
    );
  }
}
