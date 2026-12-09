import 'dart:async';

import 'package:lab1_counter/domain/models/mqtt_telemetry.dart';
import 'package:lab1_counter/domain/services/i_flashlight_service.dart';
import 'package:lab1_counter/domain/services/i_mqtt_service.dart';
import 'package:lab1_counter/domain/services/i_network_service.dart';
import 'package:my_flashlight_plugin/my_flashlight_plugin.dart';

class FakeNetworkService implements INetworkService {
  FakeNetworkService({bool initialOnline = true}) : _isOnline = initialOnline;

  bool _isOnline;
  final StreamController<bool> _controller = StreamController<bool>.broadcast();

  void setOnline(bool value) {
    _isOnline = value;
    if (!_controller.isClosed) {
      _controller.add(value);
    }
  }

  @override
  Future<bool> hasInternetConnection() async => _isOnline;

  @override
  Stream<bool> get onConnectivityChanged => _controller.stream;

  @override
  void dispose() => unawaited(_controller.close());
}

class FakeMqttService implements IMqttService {
  final StreamController<MqttServiceStatus> _statusController =
      StreamController<MqttServiceStatus>.broadcast();
  final StreamController<MqttTelemetry> _telemetryController =
      StreamController<MqttTelemetry>.broadcast();
  MqttServiceStatus _status = MqttServiceStatus.disconnected;

  @override
  String get brokerHost => 'broker.hivemq.com';

  @override
  int get port => 1883;

  @override
  String get topic => 'netpulse/kyalabut/telemetry';

  @override
  MqttServiceStatus get currentStatus => _status;

  @override
  Stream<MqttServiceStatus> get statusStream => _statusController.stream;

  @override
  Stream<MqttTelemetry> get telemetryStream => _telemetryController.stream;

  void emitTelemetry(String rawPayload) {
    if (!_telemetryController.isClosed) {
      _telemetryController.add(
        MqttTelemetry.fromPayload(topic: topic, rawPayload: rawPayload),
      );
    }
  }

  @override
  Future<void> connect() async {
    _status = MqttServiceStatus.connected;
    if (!_statusController.isClosed) {
      _statusController.add(_status);
    }
  }

  @override
  Future<void> disconnect() async {
    _status = MqttServiceStatus.disconnected;
    if (!_statusController.isClosed) {
      _statusController.add(_status);
    }
  }

  @override
  void dispose() {
    unawaited(_statusController.close());
    unawaited(_telemetryController.close());
  }
}

class FakeFlashlightService implements IFlashlightService {
  FakeFlashlightService({this.supported = true});

  final bool supported;
  bool isOn = false;

  @override
  Future<bool> toggle() async {
    if (!supported) {
      throw const FlashlightException(
        type: FlashlightErrorType.unsupportedPlatform,
        message:
            'Керування апаратним ліхтариком підтримується лише на Android.',
      );
    }
    isOn = !isOn;
    return isOn;
  }

  @override
  Future<void> turnOff() async {
    isOn = false;
  }
}
