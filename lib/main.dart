import 'package:lab1_counter/data/repositories/local_auth_repository.dart';
import 'package:lab1_counter/data/repositories/local_network_node_repository.dart';
import 'package:lab1_counter/data/repositories/remote_auth_repository.dart';
import 'package:lab1_counter/data/repositories/remote_network_node_repository.dart';
import 'package:lab1_counter/data/services/api_client.dart';
import 'package:lab1_counter/data/services/connectivity_network_service.dart';
import 'package:lab1_counter/data/services/hivemq_mqtt_service.dart';
import 'package:lab1_counter/data/services/token_storage.dart';
import 'package:lab1_counter/domain/models/user_model.dart';
import 'package:lab1_counter/domain/repositories/i_auth_repository.dart';
import 'package:lab1_counter/domain/repositories/i_network_node_repository.dart';
import 'package:lab1_counter/domain/services/i_mqtt_service.dart';
import 'package:lab1_counter/domain/services/i_network_service.dart';
import 'package:lab1_counter/ui/screens/dashboard_screen.dart';
import 'package:lab1_counter/ui/screens/login_screen.dart';
import 'package:lab1_counter/ui/screens/registration_screen.dart';
import 'package:lab1_counter/ui/screens/user_profile_screen.dart';
import 'package:lab1_counter/ui/theme/app_theme.dart';
import 'package:material_ui/material_ui.dart';

Future<void> main() async {
  WidgetsFlutterBinding.ensureInitialized();
  final tokenStorage = TokenStorage();
  final apiClient = ApiClient(tokenStorage: tokenStorage);
  final localAuth = LocalAuthRepository();
  final localNodes = LocalNetworkNodeRepository();

  final IAuthRepository authRepository = RemoteAuthRepository(
    apiClient: apiClient,
    tokenStorage: tokenStorage,
    localCache: localAuth,
  );
  final INetworkNodeRepository nodeRepository = RemoteNetworkNodeRepository(
    apiClient: apiClient,
    localCache: localNodes,
  );
  final INetworkService networkService = ConnectivityNetworkService();
  final IMqttService mqttService = HiveMqMqttService();

  UserModel? currentUser;
  try {
    currentUser = await authRepository.getCurrentUser();
  } on Exception {
    currentUser = null;
  }
  final hasInternet = await networkService.hasInternetConnection();

  runApp(
    NetPulseApp(
      authRepository: authRepository,
      nodeRepository: nodeRepository,
      networkService: networkService,
      mqttService: mqttService,
      initialRoute: currentUser != null ? '/dashboard' : '/login',
      initialIsOnline: hasInternet,
    ),
  );
}

class NetPulseApp extends StatelessWidget {
  const NetPulseApp({
    required this.authRepository,
    required this.nodeRepository,
    required this.networkService,
    required this.mqttService,
    this.initialRoute = '/login',
    this.initialIsOnline = true,
    super.key,
  });

  final IAuthRepository authRepository;
  final INetworkNodeRepository nodeRepository;
  final INetworkService networkService;
  final IMqttService mqttService;
  final String initialRoute;
  final bool initialIsOnline;

  @override
  Widget build(BuildContext context) {
    return MaterialApp(
      title: 'NetPulse IoT',
      debugShowCheckedModeBanner: false,
      theme: AppTheme.darkTheme,
      scrollBehavior: const _NoStretchScrollBehavior(),
      initialRoute: initialRoute,
      routes: {
        '/login': (_) => LoginScreen(
          authRepository: authRepository,
          networkService: networkService,
        ),
        '/register': (_) => RegistrationScreen(
          authRepository: authRepository,
          networkService: networkService,
        ),
        '/dashboard': (_) => DashboardScreen(
          nodeRepository: nodeRepository,
          networkService: networkService,
          mqttService: mqttService,
          initialIsOnline: initialIsOnline,
        ),
        '/profile': (_) => UserProfileScreen(
          authRepository: authRepository,
          mqttService: mqttService,
        ),
      },
    );
  }
}

class _NoStretchScrollBehavior extends MaterialScrollBehavior {
  const _NoStretchScrollBehavior();

  @override
  Widget buildOverscrollIndicator(
    BuildContext context,
    Widget child,
    ScrollableDetails details,
  ) {
    return GlowingOverscrollIndicator(
      axisDirection: details.direction,
      color: AppTheme.accent,
      child: child,
    );
  }
}
