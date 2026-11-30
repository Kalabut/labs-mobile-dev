import 'dart:convert';

import 'package:lab1_counter/domain/models/network_node.dart';

class MqttTelemetry {
  const MqttTelemetry({
    required this.topic,
    required this.rawPayload,
    required this.receivedAt,
    this.nodeId,
    this.rssiDbm,
    this.pingMs,
    this.channelLoad,
    this.clientsCount,
    this.status,
  });

  factory MqttTelemetry.fromPayload({
    required String topic,
    required String rawPayload,
  }) {
    final now = DateTime.now();
    final trimmed = rawPayload.trim();

    try {
      final decoded = jsonDecode(trimmed);
      if (decoded is Map<String, dynamic>) {
        return MqttTelemetry(
          topic: topic,
          rawPayload: trimmed,
          receivedAt: now,
          nodeId: decoded['nodeId']?.toString() ?? decoded['node']?.toString(),
          rssiDbm:
              (decoded['rssiDbm'] as num?)?.toInt() ??
              (decoded['signal'] as num?)?.toInt(),
          pingMs:
              (decoded['pingMs'] as num?)?.toInt() ??
              (decoded['latency'] as num?)?.toInt(),
          channelLoad:
              (decoded['channelLoad'] as num?)?.toInt() ??
              (decoded['load'] as num?)?.toInt(),
          clientsCount:
              (decoded['clientsCount'] as num?)?.toInt() ??
              (decoded['clients'] as num?)?.toInt(),
          status: _parseStatus(decoded['status']?.toString()),
        );
      }
      if (decoded is num) {
        return MqttTelemetry(
          topic: topic,
          rawPayload: trimmed,
          receivedAt: now,
          pingMs: decoded.toInt(),
        );
      }
    } on FormatException {
      // Звичайний текстовий payload
    }

    return MqttTelemetry(
      topic: topic,
      rawPayload: trimmed,
      receivedAt: now,
      pingMs: int.tryParse(trimmed),
    );
  }

  final String topic;
  final String rawPayload;
  final DateTime receivedAt;
  final String? nodeId;
  final int? rssiDbm;
  final int? pingMs;
  final int? channelLoad;
  final int? clientsCount;
  final NodeStatus? status;

  NetworkNode applyTo(NetworkNode node) {
    final nextRssi = rssiDbm ?? node.rssiDbm;
    final nextPing = pingMs ?? node.pingMs;
    final nextLoad = channelLoad ?? node.channelLoad;
    final nextClients = clientsCount ?? node.clientsCount;
    final nextStatus =
        status ??
        _deriveStatus(
          rssiDbm: nextRssi,
          pingMs: nextPing,
          channelLoad: nextLoad,
        );

    return node.copyWith(
      rssiDbm: nextRssi,
      pingMs: nextPing,
      channelLoad: nextLoad,
      clientsCount: nextClients,
      status: nextStatus,
    );
  }

  static NodeStatus? _parseStatus(String? raw) {
    if (raw == null) {
      return null;
    }
    for (final value in NodeStatus.values) {
      if (value.name == raw.toLowerCase()) {
        return value;
      }
    }
    return null;
  }

  static NodeStatus _deriveStatus({
    required int rssiDbm,
    required int pingMs,
    required int channelLoad,
  }) {
    if (rssiDbm <= -90 || (pingMs == 0 && channelLoad == 0)) {
      return NodeStatus.offline;
    }
    if (pingMs >= 80 || channelLoad >= 80 || rssiDbm <= -75) {
      return NodeStatus.warning;
    }
    return NodeStatus.online;
  }
}
