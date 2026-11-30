import 'dart:async';

import 'package:lab1_counter/domain/models/mqtt_telemetry.dart';
import 'package:lab1_counter/domain/models/network_node.dart';
import 'package:lab1_counter/domain/repositories/i_network_node_repository.dart';
import 'package:lab1_counter/domain/services/i_mqtt_service.dart';
import 'package:lab1_counter/domain/services/i_network_service.dart';
import 'package:lab1_counter/ui/theme/app_theme.dart';
import 'package:lab1_counter/ui/widgets/network_node_card.dart';
import 'package:lab1_counter/ui/widgets/network_summary_card.dart';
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
  static const _staleDuration = Duration(seconds: 10);
  static const _gridDelegate = SliverGridDelegateWithFixedCrossAxisCount(
    crossAxisCount: 2,
    crossAxisSpacing: 12,
    mainAxisSpacing: 12,
    mainAxisExtent: 142,
  );

  List<NetworkNode> _nodes = [];
  final Map<String, DateTime> _liveNodes = {};
  DateTime? _lastTelemetryAt;
  bool _isLoading = true;
  late bool _isOnline;
  late MqttServiceStatus _mqttStatus;

  StreamSubscription<bool>? _connectivitySubscription;
  StreamSubscription<MqttServiceStatus>? _mqttStatusSubscription;
  StreamSubscription<MqttTelemetry>? _mqttTelemetrySubscription;
  Timer? _staleTimer;

  bool get _isReceivingData {
    final last = _lastTelemetryAt;
    if (!_isOnline ||
        _mqttStatus != MqttServiceStatus.connected ||
        last == null) {
      return false;
    }
    return DateTime.now().difference(last) < _staleDuration;
  }

  @override
  void initState() {
    super.initState();
    _isOnline = widget.initialIsOnline;
    _mqttStatus = widget.mqttService.currentStatus;
    _loadNodes();
    _initRealtimeServices();
  }

  Future<void> _initRealtimeServices() async {
    _mqttStatusSubscription = widget.mqttService.statusStream.listen((status) {
      if (!mounted) {
        return;
      }
      setState(() {
        _mqttStatus = status;
        if (status != MqttServiceStatus.connected) {
          _clearLiveIndicators();
        }
      });
    });

    _mqttTelemetrySubscription = widget.mqttService.telemetryStream.listen(
      _applyTelemetry,
    );

    _connectivitySubscription = widget.networkService.onConnectivityChanged
        .listen((isOnline) {
          if (!mounted) {
            return;
          }
          setState(() {
            _isOnline = isOnline;
            if (!isOnline) {
              _clearLiveIndicators();
            }
          });
          if (isOnline) {
            unawaited(widget.mqttService.connect());
          } else {
            unawaited(widget.mqttService.disconnect());
          }
        });

    final hasInternet = await widget.networkService.hasInternetConnection();
    if (!mounted) {
      return;
    }
    setState(() => _isOnline = hasInternet);

    if (hasInternet) {
      await widget.mqttService.connect();
    } else {
      await widget.mqttService.disconnect();
    }
  }

  void _applyTelemetry(MqttTelemetry data) {
    if (!mounted || _nodes.isEmpty) {
      return;
    }

    final targetIndex = data.nodeId == null
        ? 0
        : _nodes.indexWhere((node) => node.id == data.nodeId);
    if (targetIndex == -1) {
      return;
    }

    final targetNode = _nodes[targetIndex];
    final updatedNode = data.applyTo(targetNode);

    setState(() {
      _nodes = [
        for (var i = 0; i < _nodes.length; i++)
          if (i == targetIndex) updatedNode else _nodes[i],
      ];
      _liveNodes[targetNode.id] = data.receivedAt;
      _lastTelemetryAt = data.receivedAt;
    });

    _scheduleStaleCheck();
  }

  void _clearLiveIndicators() {
    _staleTimer?.cancel();
    _staleTimer = null;
    _liveNodes.clear();
    _lastTelemetryAt = null;
  }

  void _scheduleStaleCheck() {
    _staleTimer?.cancel();
    if (_liveNodes.isEmpty) {
      return;
    }

    final earliest = _liveNodes.values.reduce((a, b) => a.isBefore(b) ? a : b);
    final delay = earliest.add(_staleDuration).difference(DateTime.now());
    _staleTimer = Timer(
      delay.isNegative ? Duration.zero : delay,
      _pruneStaleTelemetry,
    );
  }

  void _pruneStaleTelemetry() {
    if (!mounted) {
      return;
    }

    final now = DateTime.now();
    setState(() {
      _liveNodes.removeWhere(
        (_, receivedAt) => now.difference(receivedAt) >= _staleDuration,
      );
      if (_lastTelemetryAt != null &&
          now.difference(_lastTelemetryAt!) >= _staleDuration) {
        _lastTelemetryAt = null;
      }
    });

    _scheduleStaleCheck();
  }

  @override
  void dispose() {
    _staleTimer?.cancel();
    _connectivitySubscription?.cancel();
    _mqttStatusSubscription?.cancel();
    _mqttTelemetrySubscription?.cancel();
    super.dispose();
  }

  Future<void> _loadNodes() async {
    setState(() => _isLoading = true);
    final nodes = await widget.nodeRepository.getNodes();
    if (!mounted) {
      return;
    }
    setState(() {
      _nodes = nodes;
      _isLoading = false;
    });
  }

  Future<void> _addNode() async {
    final created = await showDialog<NetworkNode>(
      context: context,
      builder: (_) => const NodeFormDialog(),
    );
    if (created == null) {
      return;
    }
    await widget.nodeRepository.addNode(created);
    await _loadNodes();
  }

  Future<void> _editNode(NetworkNode node) async {
    final updated = await showDialog<NetworkNode>(
      context: context,
      builder: (_) => NodeFormDialog(existingNode: node),
    );
    if (updated == null) {
      return;
    }
    await widget.nodeRepository.updateNode(updated);
    await _loadNodes();
  }

  Future<void> _deleteNode(NetworkNode node) async {
    _liveNodes.remove(node.id);
    await widget.nodeRepository.deleteNode(node.id);
    await _loadNodes();
  }

  @override
  Widget build(BuildContext context) {
    final onlineNodes = _nodes
        .where((n) => n.status != NodeStatus.offline)
        .toList();
    final totalClients = _nodes.fold<int>(0, (s, n) => s + n.clientsCount);
    final avgPing = onlineNodes.isEmpty
        ? 0
        : onlineNodes.fold<int>(0, (s, n) => s + n.pingMs) ~/
              onlineNodes.length;

    return Scaffold(
      appBar: AppBar(
        title: const Text('NetPulse • Мережа'),
        actions: [
          IconButton(
            tooltip: 'Профіль',
            icon: const Icon(Icons.account_circle_outlined),
            onPressed: () => Navigator.pushNamed(context, '/profile'),
          ),
        ],
      ),
      floatingActionButton: FloatingActionButton(
        tooltip: 'Додати вузол',
        onPressed: _addNode,
        child: const Icon(Icons.add),
      ),
      body: Column(
        children: [
          if (!_isOnline) const OfflineBanner(),
          Expanded(
            child: _isLoading
                ? const Center(child: CircularProgressIndicator())
                : LayoutBuilder(
                    builder: (context, constraints) {
                      final isTablet = constraints.maxWidth >= 600;
                      final double padding = isTablet ? 24 : 16;

                      return SingleChildScrollView(
                        padding: EdgeInsets.all(padding),
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            NetworkSummaryCard(
                              onlineCount: onlineNodes.length,
                              totalCount: _nodes.length,
                              avgPingMs: avgPing,
                              totalClients: totalClients,
                              brokerHost: widget.mqttService.brokerHost,
                              topic: widget.mqttService.topic,
                              mqttStatus: _mqttStatus,
                              isOnline: _isOnline,
                              isReceivingData: _isReceivingData,
                              lastUpdatedAt: _lastTelemetryAt,
                              onReconnect: () =>
                                  unawaited(widget.mqttService.connect()),
                            ),
                            const SizedBox(height: 20),
                            Text(
                              'Мережеві вузли (${_nodes.length})',
                              style: Theme.of(context).textTheme.titleMedium
                                  ?.copyWith(
                                    color: AppTheme.textSecondary,
                                    fontWeight: FontWeight.w600,
                                  ),
                            ),
                            const SizedBox(height: 12),
                            if (isTablet)
                              GridView.builder(
                                shrinkWrap: true,
                                physics: const NeverScrollableScrollPhysics(),
                                itemCount: _nodes.length,
                                gridDelegate: _gridDelegate,
                                itemBuilder: (_, index) {
                                  final node = _nodes[index];
                                  return NetworkNodeCard(
                                    node: node,
                                    isLive: _liveNodes.containsKey(node.id),
                                    onEdit: () => _editNode(node),
                                    onDelete: () => _deleteNode(node),
                                  );
                                },
                              )
                            else
                              ListView.separated(
                                shrinkWrap: true,
                                physics: const NeverScrollableScrollPhysics(),
                                itemCount: _nodes.length,
                                separatorBuilder: (_, _) =>
                                    const SizedBox(height: 10),
                                itemBuilder: (_, index) {
                                  final node = _nodes[index];
                                  return NetworkNodeCard(
                                    node: node,
                                    isLive: _liveNodes.containsKey(node.id),
                                    onEdit: () => _editNode(node),
                                    onDelete: () => _deleteNode(node),
                                  );
                                },
                              ),
                            const SizedBox(height: 72),
                          ],
                        ),
                      );
                    },
                  ),
          ),
        ],
      ),
    );
  }
}
