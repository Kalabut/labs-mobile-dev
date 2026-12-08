abstract interface class IFlashlightService {
  Future<bool> toggle();
  Future<void> turnOff();
}
