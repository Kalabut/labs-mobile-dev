import 'package:lab1_counter/domain/models/user_model.dart';
import 'package:lab1_counter/domain/repositories/i_auth_repository.dart';
import 'package:lab1_counter/domain/services/i_mqtt_service.dart';
import 'package:lab1_counter/ui/theme/app_theme.dart';
import 'package:lab1_counter/ui/widgets/async_error_view.dart';
import 'package:lab1_counter/ui/widgets/offline_banner.dart';
import 'package:lab1_counter/ui/widgets/primary_button.dart';
import 'package:lab1_counter/ui/widgets/profile_info_tile.dart';
import 'package:material_ui/material_ui.dart';

class UserProfileScreen extends StatefulWidget {
  const UserProfileScreen({
    required this.authRepository,
    required this.mqttService,
    super.key,
  });

  final IAuthRepository authRepository;
  final IMqttService mqttService;

  @override
  State<UserProfileScreen> createState() => _UserProfileScreenState();
}

class _UserProfileScreenState extends State<UserProfileScreen> {
  late Future<UserModel?> _userFuture;

  @override
  void initState() {
    super.initState();
    _userFuture = widget.authRepository.getCurrentUser();
  }

  void _reload() {
    setState(() {
      _userFuture = widget.authRepository.getCurrentUser();
    });
  }

  Future<void> _confirmAndLogout() async {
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
    if (confirmed != true || !mounted) {
      return;
    }
    await widget.mqttService.disconnect();
    await widget.authRepository.logout();
    if (mounted) {
      await Navigator.pushNamedAndRemoveUntil(context, '/login', (_) => false);
    }
  }

  Widget _buildProfile(UserModel? user, TextTheme textTheme) {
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
                  user?.name ?? 'Гість',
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
                  value: user?.email ?? 'Не авторизовано',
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
                  onPressed: _confirmAndLogout,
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
      body: FutureBuilder<UserModel?>(
        future: _userFuture,
        builder: (context, snapshot) {
          if (snapshot.connectionState == ConnectionState.waiting) {
            return const Center(child: CircularProgressIndicator());
          }
          if (snapshot.hasError) {
            return AsyncErrorView(
              message: formatError(snapshot.error!),
              onRetry: _reload,
            );
          }
          return _buildProfile(snapshot.data, Theme.of(context).textTheme);
        },
      ),
    );
  }
}
