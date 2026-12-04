import 'package:lab1_counter/domain/models/user_model.dart';

class AuthResponseDto {
  const AuthResponseDto({required this.token, required this.user});

  factory AuthResponseDto.fromJson(Map<String, dynamic> json) {
    final userJson = json['user'] as Map<String, dynamic>;
    return AuthResponseDto(
      token: json['token'] as String,
      user: UserModel(
        name: userJson['name'] as String,
        email: userJson['email'] as String,
        password: '',
      ),
    );
  }

  final String token;
  final UserModel user;
}
