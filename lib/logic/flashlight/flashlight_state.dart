import 'package:equatable/equatable.dart';

class FlashlightState extends Equatable {
  const FlashlightState({
    this.isOn = false,
    this.errorMessage,
    this.errorCounter = 0,
  });

  final bool isOn;
  final String? errorMessage;
  final int errorCounter;

  FlashlightState copyWith({
    bool? isOn,
    String? errorMessage,
    int? errorCounter,
    bool clearError = false,
  }) {
    return FlashlightState(
      isOn: isOn ?? this.isOn,
      errorMessage: clearError ? null : (errorMessage ?? this.errorMessage),
      errorCounter: errorCounter ?? this.errorCounter,
    );
  }

  @override
  List<Object?> get props => [isOn, errorMessage, errorCounter];
}
