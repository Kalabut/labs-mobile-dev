import 'dart:async';

import 'package:connectivity_plus/connectivity_plus.dart';

import 'package:lab1_counter/domain/services/i_network_service.dart';

class ConnectivityNetworkService implements INetworkService {
  ConnectivityNetworkService({Connectivity? connectivity})
    : _connectivity = connectivity ?? Connectivity();

  final Connectivity _connectivity;
  final StreamController<bool> _controller = StreamController<bool>.broadcast();
  StreamSubscription<List<ConnectivityResult>>? _subscription;
  bool _isDisposed = false;

  bool _hasConnection(List<ConnectivityResult> results) {
    return results.any((result) => result != ConnectivityResult.none);
  }

  void _ensureListening() {
    if (_subscription != null || _isDisposed) {
      return;
    }
    _subscription = _connectivity.onConnectivityChanged.listen((results) {
      if (!_isDisposed && !_controller.isClosed) {
        _controller.add(_hasConnection(results));
      }
    });
  }

  @override
  Future<bool> hasInternetConnection() async {
    final results = await _connectivity.checkConnectivity();
    return _hasConnection(results);
  }

  @override
  Stream<bool> get onConnectivityChanged {
    _ensureListening();
    return _controller.stream.distinct();
  }

  @override
  void dispose() {
    _isDisposed = true;
    _subscription?.cancel();
    _subscription = null;
    if (!_controller.isClosed) {
      _controller.close();
    }
  }
}
