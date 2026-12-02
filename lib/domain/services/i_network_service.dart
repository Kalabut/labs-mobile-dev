abstract interface class INetworkService {
  Future<bool> hasInternetConnection();
  Stream<bool> get onConnectivityChanged;
  void dispose();
}
