import 'dart:async';

import 'package:flutter_test/flutter_test.dart';
import 'package:lab1_counter/data/repositories/local_auth_repository.dart';
import 'package:lab1_counter/data/repositories/local_network_node_repository.dart';
import 'package:lab1_counter/domain/models/mqtt_telemetry.dart';
import 'package:lab1_counter/domain/services/i_mqtt_service.dart';
import 'package:lab1_counter/domain/services/i_network_service.dart';
import 'package:lab1_counter/main.dart';
import 'package:material_ui/material_ui.dart';
import 'package:shared_preferences/shared_preferences.dart';

class _FakeNetworkService implements INetworkService {
  _FakeNetworkService({bool initialOnline = true}) : _isOnline = initialOnline;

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
  void dispose() {
    unawaited(_controller.close());
  }
}

class _FakeMqttService implements IMqttService {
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

void main() {
  testWidgets(
    'Full auth, MQTT telemetry, offline banner and logout confirmation flow',
    (WidgetTester tester) async {
      SharedPreferences.setMockInitialValues({});
      final authRepo = LocalAuthRepository();
      final nodeRepo = LocalNetworkNodeRepository();
      final networkService = _FakeNetworkService();
      final mqttService = _FakeMqttService();
      addTearDown(networkService.dispose);
      addTearDown(mqttService.dispose);

      await tester.pumpWidget(
        NetPulseApp(
          authRepository: authRepo,
          nodeRepository: nodeRepo,
          networkService: networkService,
          mqttService: mqttService,
        ),
      );

      // 1. LoginScreen -> RegistrationScreen
      expect(find.text('Вхід у NetPulse'), findsOneWidget);
      await tester.tap(find.text('Немає акаунту? Зареєструватися'));
      await tester.pumpAndSettle();

      // 2. Fill valid registration form
      expect(find.text('Створити акаунт'), findsOneWidget);
      final fields = find.byType(TextFormField);
      await tester.enterText(fields.at(0), 'Ілля Крупський');
      await tester.enterText(fields.at(1), 'illia@example.com');
      await tester.enterText(fields.at(2), 'password123');
      await tester.tap(find.text('Зареєструватися'));
      await tester.pumpAndSettle();

      // 3. DashboardScreen receives live MQTT telemetry for an existing node
      expect(find.text('NetPulse • Мережа'), findsOneWidget);
      expect(find.text('Брокер підключено • очікування даних'), findsOneWidget);
      mqttService.emitTelemetry(
        '{"nodeId": "node-1", "rssiDbm": -39, "pingMs": 2, '
        '"channelLoad": 25, "clientsCount": 14}',
      );
      await tester.pumpAndSettle();
      expect(find.text('-39 dBm'), findsOneWidget);
      expect(find.text('2 мс'), findsOneWidget);
      expect(find.text('LIVE'), findsOneWidget);

      // 4. Realtime offline banner on connectivity loss
      networkService.setOnline(false);
      await tester.pumpAndSettle();
      expect(
        find.text(
          "Немає інтернет-з'єднання — режим обмеженої функціональності",
        ),
        findsOneWidget,
      );

      // 5. UserProfileScreen -> Confirmation Dialog -> Logout
      await tester.tap(find.byIcon(Icons.account_circle_outlined));
      await tester.pumpAndSettle();
      expect(find.text('Ілля Крупський'), findsOneWidget);
      expect(find.text('illia@example.com'), findsOneWidget);

      await tester.tap(find.text('Вийти з акаунту'));
      await tester.pumpAndSettle();
      expect(find.text('Підтвердження виходу'), findsOneWidget);

      await tester.tap(find.text('Вийти'));
      await tester.pumpAndSettle();
      expect(find.text('Вхід у NetPulse'), findsOneWidget);
    },
  );

  testWidgets('Blocks login when offline', (WidgetTester tester) async {
    SharedPreferences.setMockInitialValues({});
    final authRepo = LocalAuthRepository();
    final nodeRepo = LocalNetworkNodeRepository();
    final networkService = _FakeNetworkService(initialOnline: false);
    final mqttService = _FakeMqttService();
    addTearDown(networkService.dispose);
    addTearDown(mqttService.dispose);

    await tester.pumpWidget(
      NetPulseApp(
        authRepository: authRepo,
        nodeRepository: nodeRepo,
        networkService: networkService,
        mqttService: mqttService,
        initialIsOnline: false,
      ),
    );

    final fields = find.byType(TextFormField);
    await tester.enterText(fields.at(0), 'illia@example.com');
    await tester.enterText(fields.at(1), 'password123');
    await tester.tap(find.text('Увійти'));
    await tester.pumpAndSettle();

    expect(
      find.text("Немає інтернет-з'єднання. Вхід заблоковано в офлайн-режимі."),
      findsOneWidget,
    );
    expect(find.text('Вхід у NetPulse'), findsOneWidget);
  });
}
