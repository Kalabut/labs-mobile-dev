import 'package:lab1_counter/domain/services/i_flashlight_service.dart';
import 'package:my_flashlight_plugin/my_flashlight_plugin.dart';

class PluginFlashlightService implements IFlashlightService {
  const PluginFlashlightService();

  @override
  Future<bool> toggle() => MyFlashlightPlugin.toggle();

  @override
  Future<void> turnOff() => MyFlashlightPlugin.turnOff();
}
