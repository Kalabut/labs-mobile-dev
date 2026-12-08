import 'dart:async';

import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:lab1_counter/domain/models/network_node.dart';
import 'package:lab1_counter/logic/auth/auth_cubit.dart';
import 'package:lab1_counter/logic/nodes/nodes_cubit.dart';
import 'package:lab1_counter/logic/nodes/nodes_state.dart';
import 'package:lab1_counter/logic/realtime/realtime_cubit.dart';
import 'package:lab1_counter/logic/realtime/realtime_state.dart';
import 'package:lab1_counter/ui/widgets/async_error_view.dart';
import 'package:lab1_counter/ui/widgets/dashboard_content.dart';
import 'package:lab1_counter/ui/widgets/node_form_dialog.dart';
import 'package:lab1_counter/ui/widgets/offline_banner.dart';
import 'package:material_ui/material_ui.dart';

class DashboardScreen extends StatelessWidget {
  const DashboardScreen({super.key});

  Future<void> _saveNode(BuildContext context, [NetworkNode? existing]) async {
    final node = await showDialog<NetworkNode>(
      context: context,
      builder: (_) => NodeFormDialog(existingNode: existing),
    );
    if (node == null || !context.mounted) {
      return;
    }
    final nodesCubit = context.read<NodesCubit>();
    final realtimeCubit = context.read<RealtimeCubit>();
    final ok = existing == null
        ? await nodesCubit.addNode(node)
        : await nodesCubit.updateNode(node);
    if (ok) {
      realtimeCubit.clearOverlay(existing?.id);
    }
  }

  Future<void> _deleteNode(BuildContext context, NetworkNode node) async {
    final realtimeCubit = context.read<RealtimeCubit>();
    final ok = await context.read<NodesCubit>().deleteNode(node.id);
    if (ok) {
      realtimeCubit.clearOverlay(node.id);
    }
  }

  void _openProfile(BuildContext context) {
    unawaited(context.read<AuthCubit>().loadProfile());
    unawaited(Navigator.pushNamed(context, '/profile'));
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: const Text('NetPulse • Мережа'),
        actions: [
          IconButton(
            icon: const Icon(Icons.refresh),
            onPressed: () => unawaited(context.read<NodesCubit>().loadNodes()),
          ),
          IconButton(
            icon: const Icon(Icons.account_circle_outlined),
            onPressed: () => _openProfile(context),
          ),
        ],
      ),
      floatingActionButton: FloatingActionButton(
        onPressed: () => unawaited(_saveNode(context)),
        child: const Icon(Icons.add),
      ),
      body: BlocBuilder<RealtimeCubit, RealtimeState>(
        builder: (context, realtime) => Column(
          children: [
            if (!realtime.isOnline) const OfflineBanner(),
            Expanded(
              child: BlocConsumer<NodesCubit, NodesState>(
                listenWhen: (prev, curr) =>
                    curr is NodesLoaded &&
                    curr.actionError != null &&
                    (prev is! NodesLoaded ||
                        prev.errorCounter != curr.errorCounter),
                listener: (context, state) {
                  if (state is NodesLoaded && state.actionError != null) {
                    showErrorSnackBar(context, state.actionError!);
                  }
                },
                builder: (context, state) {
                  if (state is NodesInitial || state is NodesLoading) {
                    return const Center(child: CircularProgressIndicator());
                  }
                  if (state is NodesError) {
                    return AsyncErrorView(
                      message: state.message,
                      onRetry: () =>
                          unawaited(context.read<NodesCubit>().loadNodes()),
                    );
                  }
                  final loaded = state as NodesLoaded;
                  return DashboardContent(
                    nodes: realtime.applyOverlay(loaded.nodes),
                    realtime: realtime,
                    onRefresh: () => context.read<NodesCubit>().loadNodes(
                      showLoading: false,
                    ),
                    onReconnect: context.read<RealtimeCubit>().reconnectMqtt,
                    onEdit: (n) => unawaited(_saveNode(context, n)),
                    onDelete: (n) => unawaited(_deleteNode(context, n)),
                  );
                },
              ),
            ),
          ],
        ),
      ),
    );
  }
}
