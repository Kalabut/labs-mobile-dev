import 'dart:async';

import 'package:flutter/foundation.dart';
import 'package:lab1_counter/domain/models/mqtt_telemetry.dart';
import 'package:lab1_counter/domain/models/network_node.dart';
import 'package:lab1_counter/domain/services/i_mqtt_service.dart';
import 'package:lab1_counter/domain/services/i_network_service.dart';

class RealtimeMonitor extends ChangeNotifier {
  RealtimeMonitor({
    required this._networkService,
    required IMqttService mqttService,
    required bool initialIsOnline,
  }) : _mqttService = mqttService,
       _isOnline = initialIsOnline,
       _mqttStatus = mqttService.currentStatus;

  static const _staleDuration = Duration(seconds: 10);

  final INetworkService _networkService;
  final IMqttService _mqttService;
  final Map<String, MqttTelemetry> _telemetry = {};
  final Map<String, DateTime> _liveNodes = {};

  DateTime? _lastTelemetryAt;
  bool _isOnline;
  MqttServiceStatus _mqttStatus;
  bool _disposed = false;

  StreamSubscription<bool>? _connectivitySub;
  StreamSubscription<MqttServiceStatus>? _statusSub;
  StreamSubscription<MqttTelemetry>? _telemetrySub;
  Timer? _staleTimer;

  bool get isOnline => _isOnline;
  MqttServiceStatus get mqttStatus => _mqttStatus;
  DateTime? get lastTelemetryAt => _lastTelemetryAt;
  String get brokerHost => _mqttService.brokerHost;
  String get topic => _mqttService.topic;

  bool get isReceivingData {
    final last = _lastTelemetryAt;
    return _isOnline &&
        _mqttStatus == MqttServiceStatus.connected &&
        last != null &&
        DateTime.now().difference(last) < _staleDuration;
  }

  bool isNodeLive(String id, {bool isFirst = false}) =>
      _liveNodes.containsKey(id) ||
      (isFirst && _liveNodes.containsKey('_first'));

  List<NetworkNode> applyOverlay(List<NetworkNode> nodes) => [
    for (var i = 0; i < nodes.length; i++)
      (_telemetry[nodes[i].id] ?? (i == 0 ? _telemetry['_first'] : null))
              ?.applyTo(nodes[i]) ??
          nodes[i],
  ];

  void clearOverlay(String? nodeId) {
    if (nodeId == null) {
      return;
    }
    _telemetry.remove(nodeId);
    _liveNodes.remove(nodeId);
    _notify();
  }

  Future<void> start() async {
    _statusSub = _mqttService.statusStream.listen((status) {
      _mqttStatus = status;
      if (status != MqttServiceStatus.connected) {
        _clearLive();
      }
      _notify();
    });

    _telemetrySub = _mqttService.telemetryStream.listen(_onTelemetry);
    _connectivitySub = _networkService.onConnectivityChanged.listen((online) {
      _isOnline = online;
      if (!online) {
        _clearLive();
        unawaited(_mqttService.disconnect());
      } else {
        unawaited(_mqttService.connect());
      }
      _notify();
    });

    final online = await _networkService.hasInternetConnection();
    if (_disposed) {
      return;
    }
    _isOnline = online;
    _notify();
    await (online ? _mqttService.connect() : _mqttService.disconnect());
  }

  void reconnectMqtt() => unawaited(_mqttService.connect());

  void _onTelemetry(MqttTelemetry data) {
    final key = data.nodeId ?? '_first';
    _telemetry[key] = data;
    _liveNodes[key] = data.receivedAt;
    _lastTelemetryAt = data.receivedAt;
    _staleTimer ??= Timer.periodic(const Duration(seconds: 2), (_) => _prune());
    _notify();
  }

  void _prune() {
    final now = DateTime.now();
    _liveNodes.removeWhere((_, ts) => now.difference(ts) >= _staleDuration);
    if (_lastTelemetryAt != null &&
        now.difference(_lastTelemetryAt!) >= _staleDuration) {
      _lastTelemetryAt = null;
    }
    if (_liveNodes.isEmpty) {
      _staleTimer?.cancel();
      _staleTimer = null;
    }
    _notify();
  }

  void _clearLive() {
    _staleTimer?.cancel();
    _staleTimer = null;
    _liveNodes.clear();
    _lastTelemetryAt = null;
  }

  void _notify() {
    if (!_disposed) {
      notifyListeners();
    }
  }

  @override
  void dispose() {
    _disposed = true;
    _staleTimer?.cancel();
    _connectivitySub?.cancel();
    _statusSub?.cancel();
    _telemetrySub?.cancel();
    super.dispose();
  }
}
