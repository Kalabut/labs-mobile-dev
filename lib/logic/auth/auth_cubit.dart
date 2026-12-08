import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:lab1_counter/domain/models/api_exception.dart';
import 'package:lab1_counter/domain/models/user_model.dart';
import 'package:lab1_counter/domain/repositories/i_auth_repository.dart';
import 'package:lab1_counter/domain/services/i_mqtt_service.dart';
import 'package:lab1_counter/domain/services/i_network_service.dart';
import 'package:lab1_counter/logic/auth/auth_state.dart';

class AuthCubit extends Cubit<AuthState> {
  AuthCubit({
    required this._authRepository,
    required this._networkService,
    required this._mqttService,
  }) : super(const AuthInitial());

  final IAuthRepository _authRepository;
  final INetworkService _networkService;
  final IMqttService _mqttService;

  void initSession(UserModel? user) => _safeEmit(
    user != null ? AuthAuthenticated(user) : const AuthUnauthenticated(),
  );

  void clearError() {
    if (state is AuthError) {
      _safeEmit(const AuthUnauthenticated());
    }
  }

  Future<void> login(String email, String password) async {
    _safeEmit(const AuthLoading());
    if (!await _networkService.hasInternetConnection()) {
      _safeEmit(
        const AuthError(
          "Немає інтернет-з'єднання. Вхід заблоковано в офлайн-режимі.",
          isOffline: true,
        ),
      );
      return;
    }

    try {
      final user = await _authRepository.login(email, password);
      _safeEmit(
        user == null
            ? const AuthError('Невірна електронна пошта або пароль')
            : AuthAuthenticated(user),
      );
    } on Exception catch (error) {
      _safeEmit(AuthError(_extractMessage(error)));
    }
  }

  Future<void> register(UserModel user) async {
    _safeEmit(const AuthLoading());
    if (!await _networkService.hasInternetConnection()) {
      _safeEmit(
        const AuthError('Реєстрація недоступна офлайн.', isOffline: true),
      );
      return;
    }

    try {
      await _authRepository.register(user);
      final current = await _authRepository.getCurrentUser();
      _safeEmit(AuthAuthenticated(current ?? user));
    } on Exception catch (error) {
      _safeEmit(AuthError(_extractMessage(error)));
    }
  }

  Future<void> loadProfile() async {
    _safeEmit(const AuthLoading());
    try {
      final user = await _authRepository.getCurrentUser();
      _safeEmit(
        user != null ? AuthAuthenticated(user) : const AuthUnauthenticated(),
      );
    } on Exception catch (error) {
      _safeEmit(AuthError(_extractMessage(error)));
    }
  }

  Future<void> logout() async {
    _safeEmit(const AuthLoading());
    await _mqttService.disconnect();
    await _authRepository.logout();
    _safeEmit(const AuthUnauthenticated());
  }

  String _extractMessage(Exception error) => error is ApiException
      ? error.message
      : error.toString().replaceFirst('Exception: ', '');

  void _safeEmit(AuthState next) {
    if (!isClosed) {
      emit(next);
    }
  }
}
