import 'package:flutter_test/flutter_test.dart';
import 'package:lab1_counter/data/repositories/local_auth_repository.dart';
import 'package:lab1_counter/data/repositories/local_network_node_repository.dart';
import 'package:lab1_counter/di/service_locator.dart';
import 'package:lab1_counter/domain/repositories/i_auth_repository.dart';
import 'package:lab1_counter/domain/repositories/i_network_node_repository.dart';
import 'package:lab1_counter/domain/services/i_flashlight_service.dart';
import 'package:lab1_counter/domain/services/i_mqtt_service.dart';
import 'package:lab1_counter/domain/services/i_network_service.dart';
import 'package:lab1_counter/logic/auth/auth_cubit.dart';
import 'package:lab1_counter/logic/flashlight/flashlight_cubit.dart';
import 'package:lab1_counter/logic/nodes/nodes_cubit.dart';
import 'package:lab1_counter/logic/realtime/realtime_cubit.dart';
import 'package:lab1_counter/main.dart';
import 'package:material_ui/material_ui.dart';
import 'package:shared_preferences/shared_preferences.dart';

import 'test_fakes.dart';

Future<(FakeNetworkService, FakeMqttService)> _registerTestDependencies({
  bool initialOnline = true,
  IFlashlightService? flashlightService,
}) async {
  SharedPreferences.setMockInitialValues({});
  final networkService = FakeNetworkService(initialOnline: initialOnline);
  final mqttService = FakeMqttService();
  await sl.reset();
  sl
    ..registerLazySingleton<IAuthRepository>(LocalAuthRepository.new)
    ..registerLazySingleton<INetworkNodeRepository>(
      LocalNetworkNodeRepository.new,
    )
    ..registerSingleton<INetworkService>(networkService)
    ..registerSingleton<IMqttService>(mqttService)
    ..registerSingleton<IFlashlightService>(
      flashlightService ?? FakeFlashlightService(),
    )
    ..registerFactory<AuthCubit>(
      () => AuthCubit(
        authRepository: sl<IAuthRepository>(),
        networkService: sl<INetworkService>(),
        mqttService: sl<IMqttService>(),
      ),
    )
    ..registerFactory<NodesCubit>(
      () => NodesCubit(nodeRepository: sl<INetworkNodeRepository>()),
    )
    ..registerFactory<RealtimeCubit>(
      () => RealtimeCubit(
        networkService: sl<INetworkService>(),
        mqttService: sl<IMqttService>(),
      ),
    )
    ..registerFactory<FlashlightCubit>(
      () => FlashlightCubit(flashlightService: sl<IFlashlightService>()),
    );
  addTearDown(sl.reset);
  addTearDown(networkService.dispose);
  addTearDown(mqttService.dispose);
  return (networkService, mqttService);
}

void main() {
  testWidgets(
    'Full auth, MQTT telemetry, offline banner and logout confirmation flow',
    (WidgetTester tester) async {
      final (networkService, mqttService) = await _registerTestDependencies();

      await tester.pumpWidget(const NetPulseApp());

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
    await _registerTestDependencies(initialOnline: false);

    await tester.pumpWidget(const NetPulseApp(initialIsOnline: false));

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
