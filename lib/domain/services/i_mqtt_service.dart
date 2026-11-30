import 'package:lab1_counter/domain/models/mqtt_telemetry.dart';

enum MqttServiceStatus { disconnected, connecting, connected, error }

abstract interface class IMqttService {
  String get brokerHost;
  int get port;
  String get topic;
  MqttServiceStatus get currentStatus;

  Stream<MqttServiceStatus> get statusStream;
  Stream<MqttTelemetry> get telemetryStream;

  Future<void> connect();
  Future<void> disconnect();
  void dispose();
}
