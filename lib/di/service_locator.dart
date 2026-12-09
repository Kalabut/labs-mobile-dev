import 'package:get_it/get_it.dart';
import 'package:lab1_counter/data/repositories/local_auth_repository.dart';
import 'package:lab1_counter/data/repositories/local_network_node_repository.dart';
import 'package:lab1_counter/data/repositories/remote_auth_repository.dart';
import 'package:lab1_counter/data/repositories/remote_network_node_repository.dart';
import 'package:lab1_counter/data/services/api_client.dart';
import 'package:lab1_counter/data/services/connectivity_network_service.dart';
import 'package:lab1_counter/data/services/hivemq_mqtt_service.dart';
import 'package:lab1_counter/data/services/plugin_flashlight_service.dart';
import 'package:lab1_counter/data/services/token_storage.dart';
import 'package:lab1_counter/domain/repositories/i_auth_repository.dart';
import 'package:lab1_counter/domain/repositories/i_network_node_repository.dart';
import 'package:lab1_counter/domain/services/i_flashlight_service.dart';
import 'package:lab1_counter/domain/services/i_mqtt_service.dart';
import 'package:lab1_counter/domain/services/i_network_service.dart';
import 'package:lab1_counter/logic/auth/auth_cubit.dart';
import 'package:lab1_counter/logic/flashlight/flashlight_cubit.dart';
import 'package:lab1_counter/logic/nodes/nodes_cubit.dart';
import 'package:lab1_counter/logic/realtime/realtime_cubit.dart';

final GetIt sl = GetIt.instance;

void setupServiceLocator() {
  if (sl.isRegistered<TokenStorage>()) {
    return;
  }

  sl
    ..registerLazySingleton<TokenStorage>(TokenStorage.new)
    ..registerLazySingleton<ApiClient>(
      () => ApiClient(tokenStorage: sl<TokenStorage>()),
    )
    ..registerLazySingleton<LocalAuthRepository>(LocalAuthRepository.new)
    ..registerLazySingleton<LocalNetworkNodeRepository>(
      LocalNetworkNodeRepository.new,
    )
    ..registerLazySingleton<IAuthRepository>(
      () => RemoteAuthRepository(
        apiClient: sl<ApiClient>(),
        tokenStorage: sl<TokenStorage>(),
        localCache: sl<LocalAuthRepository>(),
      ),
    )
    ..registerLazySingleton<INetworkNodeRepository>(
      () => RemoteNetworkNodeRepository(
        apiClient: sl<ApiClient>(),
        localCache: sl<LocalNetworkNodeRepository>(),
      ),
    )
    ..registerLazySingleton<INetworkService>(ConnectivityNetworkService.new)
    ..registerLazySingleton<IMqttService>(HiveMqMqttService.new)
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
    )
    ..registerLazySingleton<IFlashlightService>(PluginFlashlightService.new);
}
