import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:lab1_counter/domain/services/i_flashlight_service.dart';
import 'package:lab1_counter/logic/flashlight/flashlight_state.dart';
import 'package:my_flashlight_plugin/my_flashlight_plugin.dart';

class FlashlightCubit extends Cubit<FlashlightState> {
  FlashlightCubit({required this._flashlightService})
    : super(const FlashlightState());

  final IFlashlightService _flashlightService;

  Future<void> toggle() async {
    try {
      final enabled = await _flashlightService.toggle();
      _safeEmit(state.copyWith(isOn: enabled, clearError: true));
    } on FlashlightException catch (error) {
      _safeEmit(
        state.copyWith(
          isOn: false,
          errorMessage: error.message,
          errorCounter: state.errorCounter + 1,
        ),
      );
    } on Exception catch (error) {
      _safeEmit(
        state.copyWith(
          isOn: false,
          errorMessage: error.toString().replaceFirst('Exception: ', ''),
          errorCounter: state.errorCounter + 1,
        ),
      );
    }
  }

  Future<void> turnOff() async {
    await _flashlightService.turnOff();
    _safeEmit(state.copyWith(isOn: false, clearError: true));
  }

  void _safeEmit(FlashlightState next) {
    if (!isClosed) {
      emit(next);
    }
  }

  @override
  Future<void> close() async {
    await _flashlightService.turnOff();
    return super.close();
  }
}
