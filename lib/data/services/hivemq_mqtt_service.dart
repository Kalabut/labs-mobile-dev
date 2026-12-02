import 'dart:async';

import 'package:lab1_counter/domain/models/mqtt_telemetry.dart';
import 'package:lab1_counter/domain/services/i_mqtt_service.dart';
import 'package:mqtt_client/mqtt_client.dart';
import 'package:mqtt_client/mqtt_server_client.dart';

class HiveMqMqttService implements IMqttService {
  HiveMqMqttService({
    this.brokerHost = 'broker.hivemq.com',
    this.port = 1883,
    this.topic = 'netpulse/kyalabut/telemetry',
  });

  @override
  final String brokerHost;

  @override
  final int port;

  @override
  final String topic;

  final StreamController<MqttServiceStatus> _statusController =
      StreamController<MqttServiceStatus>.broadcast();
  final StreamController<MqttTelemetry> _telemetryController =
      StreamController<MqttTelemetry>.broadcast();

  MqttServerClient? _client;
  StreamSubscription<dynamic>? _updatesSubscription;
  MqttServiceStatus _currentStatus = MqttServiceStatus.disconnected;
  bool _isDisposed = false;

  @override
  MqttServiceStatus get currentStatus => _currentStatus;

  @override
  Stream<MqttServiceStatus> get statusStream => _statusController.stream;

  @override
  Stream<MqttTelemetry> get telemetryStream => _telemetryController.stream;

  void _emitStatus(MqttServiceStatus status) {
    _currentStatus = status;
    if (!_isDisposed && !_statusController.isClosed) {
      _statusController.add(status);
    }
  }

  @override
  Future<void> connect() async {
    if (_isDisposed ||
        _currentStatus == MqttServiceStatus.connecting ||
        _currentStatus == MqttServiceStatus.connected) {
      return;
    }

    _emitStatus(MqttServiceStatus.connecting);

    final clientId = 'netpulse_${DateTime.now().millisecondsSinceEpoch}';
    final client = MqttServerClient(brokerHost, clientId)
      ..port = port
      ..logging(on: false)
      ..keepAlivePeriod = 20
      ..connectTimeoutPeriod = 5000
      ..onConnected = () {
        _emitStatus(MqttServiceStatus.connected);
      }
      ..onDisconnected = () {
        if (_currentStatus != MqttServiceStatus.error) {
          _emitStatus(MqttServiceStatus.disconnected);
        }
      };

    client.connectionMessage = MqttConnectMessage()
        .withClientIdentifier(clientId)
        .startClean()
        .withWillQos(MqttQos.atMostOnce);

    _client = client;

    try {
      await client.connect();
    } catch (_) {
      client.disconnect();
      _emitStatus(MqttServiceStatus.error);
      return;
    }

    if (client.connectionStatus?.state != MqttConnectionState.connected) {
      client.disconnect();
      _emitStatus(MqttServiceStatus.error);
      return;
    }

    client.subscribe(topic, MqttQos.atMostOnce);

    await _updatesSubscription?.cancel();
    _updatesSubscription = client.updates?.listen((messages) {
      if (messages.isEmpty || _isDisposed || _telemetryController.isClosed) {
        return;
      }

      final received = messages.first;
      final message = received.payload;
      if (message is! MqttPublishMessage) {
        return;
      }

      final payload = MqttPublishPayload.bytesToStringAsString(
        message.payload.message,
      );

      _telemetryController.add(
        MqttTelemetry.fromPayload(topic: received.topic, rawPayload: payload),
      );
    });
  }

  @override
  Future<void> disconnect() async {
    await _updatesSubscription?.cancel();
    _updatesSubscription = null;
    _client?.disconnect();
    _client = null;
    _emitStatus(MqttServiceStatus.disconnected);
  }

  @override
  void dispose() {
    _isDisposed = true;
    _updatesSubscription?.cancel();
    _updatesSubscription = null;
    _client?.disconnect();
    _client = null;
    if (!_statusController.isClosed) {
      _statusController.close();
    }
    if (!_telemetryController.isClosed) {
      _telemetryController.close();
    }
  }
}
