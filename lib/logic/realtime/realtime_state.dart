import 'package:equatable/equatable.dart';
import 'package:lab1_counter/domain/models/mqtt_telemetry.dart';
import 'package:lab1_counter/domain/models/network_node.dart';
import 'package:lab1_counter/domain/services/i_mqtt_service.dart';

class RealtimeState extends Equatable {
  const RealtimeState({
    required this.isOnline,
    required this.mqttStatus,
    required this.brokerHost,
    required this.topic,
    this.telemetry = const {},
    this.liveNodes = const {},
    this.lastTelemetryAt,
  });

  static const Duration staleDuration = Duration(seconds: 10);

  final bool isOnline;
  final MqttServiceStatus mqttStatus;
  final String brokerHost;
  final String topic;
  final Map<String, MqttTelemetry> telemetry;
  final Map<String, DateTime> liveNodes;
  final DateTime? lastTelemetryAt;

  bool get isReceivingData {
    final last = lastTelemetryAt;
    return isOnline &&
        mqttStatus == MqttServiceStatus.connected &&
        last != null &&
        DateTime.now().difference(last) < staleDuration;
  }

  bool isNodeLive(String id, {bool isFirst = false}) =>
      liveNodes.containsKey(id) || (isFirst && liveNodes.containsKey('_first'));

  List<NetworkNode> applyOverlay(List<NetworkNode> nodes) => [
    for (var i = 0; i < nodes.length; i++)
      (telemetry[nodes[i].id] ?? (i == 0 ? telemetry['_first'] : null))
              ?.applyTo(nodes[i]) ??
          nodes[i],
  ];

  RealtimeState copyWith({
    bool? isOnline,
    MqttServiceStatus? mqttStatus,
    Map<String, MqttTelemetry>? telemetry,
    Map<String, DateTime>? liveNodes,
    DateTime? lastTelemetryAt,
    bool clearLastTelemetry = false,
  }) {
    return RealtimeState(
      isOnline: isOnline ?? this.isOnline,
      mqttStatus: mqttStatus ?? this.mqttStatus,
      brokerHost: brokerHost,
      topic: topic,
      telemetry: telemetry ?? this.telemetry,
      liveNodes: liveNodes ?? this.liveNodes,
      lastTelemetryAt: clearLastTelemetry
          ? null
          : (lastTelemetryAt ?? this.lastTelemetryAt),
    );
  }

  @override
  List<Object?> get props => [
    isOnline,
    mqttStatus,
    brokerHost,
    topic,
    telemetry,
    liveNodes,
    lastTelemetryAt,
  ];
}
