import 'dart:async';

import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:lab1_counter/domain/models/mqtt_telemetry.dart';
import 'package:lab1_counter/domain/services/i_mqtt_service.dart';
import 'package:lab1_counter/domain/services/i_network_service.dart';
import 'package:lab1_counter/logic/realtime/realtime_state.dart';

class RealtimeCubit extends Cubit<RealtimeState> {
  RealtimeCubit({
    required this._networkService,
    required IMqttService mqttService,
  }) : _mqttService = mqttService,
       super(
         RealtimeState(
           isOnline: true,
           mqttStatus: mqttService.currentStatus,
           brokerHost: mqttService.brokerHost,
           topic: mqttService.topic,
         ),
       );

  final INetworkService _networkService;
  final IMqttService _mqttService;
  StreamSubscription<bool>? _connectivitySub;
  StreamSubscription<MqttServiceStatus>? _statusSub;
  StreamSubscription<MqttTelemetry>? _telemetrySub;
  Timer? _staleTimer;

  void setInitialOnline(bool isOnline) =>
      _safeEmit(state.copyWith(isOnline: isOnline));

  Future<void> start() async {
    await _cancelSubscriptions();
    _statusSub = _mqttService.statusStream.listen((status) {
      if (status != MqttServiceStatus.connected) {
        _clearLive(mqttStatus: status);
      } else {
        _safeEmit(state.copyWith(mqttStatus: status));
      }
    });
    _telemetrySub = _mqttService.telemetryStream.listen(_onTelemetry);
    _connectivitySub = _networkService.onConnectivityChanged.listen((online) {
      if (!online) {
        _clearLive(isOnline: false);
        unawaited(_mqttService.disconnect());
      } else {
        _safeEmit(state.copyWith(isOnline: true));
        unawaited(_mqttService.connect());
      }
    });

    final online = await _networkService.hasInternetConnection();
    if (isClosed) {
      return;
    }
    _safeEmit(state.copyWith(isOnline: online));
    await (online ? _mqttService.connect() : _mqttService.disconnect());
  }

  Future<void> stop() async {
    await _cancelSubscriptions();
    _clearLive(mqttStatus: MqttServiceStatus.disconnected);
    await _mqttService.disconnect();
  }

  void reconnectMqtt() => unawaited(_mqttService.connect());

  void clearOverlay(String? nodeId) {
    if (nodeId == null) {
      return;
    }
    _safeEmit(
      state.copyWith(
        telemetry: Map.unmodifiable({...state.telemetry}..remove(nodeId)),
        liveNodes: Map.unmodifiable({...state.liveNodes}..remove(nodeId)),
      ),
    );
  }

  void _onTelemetry(MqttTelemetry data) {
    final key = data.nodeId ?? '_first';
    _staleTimer ??= Timer.periodic(const Duration(seconds: 2), (_) => _prune());
    _safeEmit(
      state.copyWith(
        telemetry: Map.unmodifiable({...state.telemetry, key: data}),
        liveNodes: Map.unmodifiable({...state.liveNodes, key: data.receivedAt}),
        lastTelemetryAt: data.receivedAt,
      ),
    );
  }

  void _prune() {
    final now = DateTime.now();
    final nextLive = {...state.liveNodes}
      ..removeWhere(
        (_, ts) => now.difference(ts) >= RealtimeState.staleDuration,
      );
    final last = state.lastTelemetryAt;
    if (nextLive.isEmpty) {
      _staleTimer?.cancel();
      _staleTimer = null;
    }
    _safeEmit(
      state.copyWith(
        liveNodes: Map.unmodifiable(nextLive),
        clearLastTelemetry:
            last != null && now.difference(last) >= RealtimeState.staleDuration,
      ),
    );
  }

  void _clearLive({bool? isOnline, MqttServiceStatus? mqttStatus}) {
    _staleTimer?.cancel();
    _staleTimer = null;
    _safeEmit(
      state.copyWith(
        isOnline: isOnline,
        mqttStatus: mqttStatus,
        liveNodes: const {},
        clearLastTelemetry: true,
      ),
    );
  }

  Future<void> _cancelSubscriptions() async {
    _staleTimer?.cancel();
    _staleTimer = null;
    await _connectivitySub?.cancel();
    await _statusSub?.cancel();
    await _telemetrySub?.cancel();
    _connectivitySub = _statusSub = _telemetrySub = null;
  }

  void _safeEmit(RealtimeState next) {
    if (!isClosed) {
      emit(next);
    }
  }

  @override
  Future<void> close() async {
    await _cancelSubscriptions();
    return super.close();
  }
}
