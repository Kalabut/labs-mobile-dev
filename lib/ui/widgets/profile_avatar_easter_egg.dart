import 'dart:async';

import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:lab1_counter/logic/flashlight/flashlight_cubit.dart';
import 'package:lab1_counter/logic/flashlight/flashlight_state.dart';
import 'package:lab1_counter/ui/theme/app_theme.dart';
import 'package:material_ui/material_ui.dart';

class ProfileAvatarEasterEgg extends StatelessWidget {
  const ProfileAvatarEasterEgg({super.key});

  Future<void> _showUnsupportedDialog(
    BuildContext context,
    String message,
  ) async {
    await showDialog<void>(
      context: context,
      builder: (ctx) => AlertDialog(
        title: const Row(
          children: [
            Icon(Icons.flashlight_off, color: AppTheme.warning),
            SizedBox(width: 10),
            Expanded(child: Text('Ліхтарик недоступний')),
          ],
        ),
        content: Text(message),
        actions: [
          FilledButton(
            onPressed: () => Navigator.pop(ctx),
            child: const Text('Зрозуміло'),
          ),
        ],
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    return BlocConsumer<FlashlightCubit, FlashlightState>(
      listenWhen: (prev, curr) =>
          curr.errorMessage != null && prev.errorCounter != curr.errorCounter,
      listener: (context, state) {
        if (state.errorMessage != null) {
          unawaited(_showUnsupportedDialog(context, state.errorMessage!));
        }
      },
      builder: (context, state) {
        return GestureDetector(
          onLongPress: () =>
              unawaited(context.read<FlashlightCubit>().toggle()),
          child: AnimatedContainer(
            duration: const Duration(milliseconds: 200),
            padding: const EdgeInsets.all(3),
            decoration: BoxDecoration(
              shape: BoxShape.circle,
              border: Border.all(
                color: state.isOn ? AppTheme.warning : Colors.transparent,
                width: 2.5,
              ),
              boxShadow: state.isOn
                  ? [
                      BoxShadow(
                        color: AppTheme.warning.withValues(alpha: 0.45),
                        blurRadius: 16,
                      ),
                    ]
                  : null,
            ),
            child: CircleAvatar(
              radius: 44,
              backgroundColor: AppTheme.surface,
              child: Icon(
                state.isOn ? Icons.flashlight_on : Icons.person,
                size: 44,
                color: state.isOn ? AppTheme.warning : AppTheme.accent,
              ),
            ),
          ),
        );
      },
    );
  }
}
