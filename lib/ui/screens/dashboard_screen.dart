import 'dart:async';

import 'package:lab1_counter/data/services/realtime_monitor.dart';
import 'package:lab1_counter/domain/models/network_node.dart';
import 'package:lab1_counter/domain/repositories/i_network_node_repository.dart';
import 'package:lab1_counter/domain/services/i_mqtt_service.dart';
import 'package:lab1_counter/domain/services/i_network_service.dart';
import 'package:lab1_counter/ui/widgets/async_error_view.dart';
import 'package:lab1_counter/ui/widgets/dashboard_content.dart';
import 'package:lab1_counter/ui/widgets/node_form_dialog.dart';
import 'package:lab1_counter/ui/widgets/offline_banner.dart';
import 'package:material_ui/material_ui.dart';

class DashboardScreen extends StatefulWidget {
  const DashboardScreen({
    required this.nodeRepository,
    required this.networkService,
    required this.mqttService,
    this.initialIsOnline = true,
    super.key,
  });

  final INetworkNodeRepository nodeRepository;
  final INetworkService networkService;
  final IMqttService mqttService;
  final bool initialIsOnline;

  @override
  State<DashboardScreen> createState() => _DashboardScreenState();
}

class _DashboardScreenState extends State<DashboardScreen> {
  late final RealtimeMonitor _monitor;
  late Future<List<NetworkNode>> _nodesFuture;

  @override
  void initState() {
    super.initState();
    _monitor = RealtimeMonitor(
      networkService: widget.networkService,
      mqttService: widget.mqttService,
      initialIsOnline: widget.initialIsOnline,
    );
    _nodesFuture = widget.nodeRepository.getNodes();
    unawaited(_monitor.start());
  }

  @override
  void dispose() {
    _monitor.dispose();
    super.dispose();
  }

  Future<void> _reloadNodes() {
    final future = widget.nodeRepository.getNodes();
    setState(() {
      _nodesFuture = future;
    });
    return future.then((_) {}, onError: (_) {});
  }

  Future<void> _mutate(Future<void> Function() call, {String? nodeId}) async {
    try {
      await call();
      _monitor.clearOverlay(nodeId);
      if (mounted) {
        await _reloadNodes();
      }
    } on Exception catch (e) {
      if (mounted) {
        showErrorSnackBar(context, e);
      }
    }
  }

  Future<void> _saveNode([NetworkNode? existing]) async {
    final node = await showDialog<NetworkNode>(
      context: context,
      builder: (_) => NodeFormDialog(existingNode: existing),
    );
    if (node != null) {
      final repo = widget.nodeRepository;
      await _mutate(
        () => existing == null ? repo.addNode(node) : repo.updateNode(node),
        nodeId: existing?.id,
      );
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: const Text('NetPulse • Мережа'),
        actions: [
          IconButton(icon: const Icon(Icons.refresh), onPressed: _reloadNodes),
          IconButton(
            icon: const Icon(Icons.account_circle_outlined),
            onPressed: () => Navigator.pushNamed(context, '/profile'),
          ),
        ],
      ),
      floatingActionButton: FloatingActionButton(
        onPressed: _saveNode,
        child: const Icon(Icons.add),
      ),
      body: ListenableBuilder(
        listenable: _monitor,
        builder: (context, _) => Column(
          children: [
            if (!_monitor.isOnline) const OfflineBanner(),
            Expanded(
              child: FutureBuilder<List<NetworkNode>>(
                future: _nodesFuture,
                builder: (context, snap) {
                  if (snap.connectionState == ConnectionState.waiting) {
                    return const Center(child: CircularProgressIndicator());
                  }
                  if (snap.hasError) {
                    return AsyncErrorView(
                      message: formatError(snap.error!),
                      onRetry: _reloadNodes,
                    );
                  }
                  return DashboardContent(
                    nodes: _monitor.applyOverlay(snap.data ?? []),
                    monitor: _monitor,
                    onRefresh: _reloadNodes,
                    onEdit: _saveNode,
                    onDelete: (n) => _mutate(
                      () => widget.nodeRepository.deleteNode(n.id),
                      nodeId: n.id,
                    ),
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
