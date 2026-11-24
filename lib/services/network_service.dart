import 'dart:async';
import 'package:connectivity_plus/connectivity_plus.dart';

class NetworkService {
  static final NetworkService instance = NetworkService._internal();
  factory NetworkService() => instance;
  NetworkService._internal();

  final Connectivity _connectivity = Connectivity();

  final StreamController<bool> _connectionStreamController =
      StreamController<bool>.broadcast();
  Stream<bool> get onConnectionChanged => _connectionStreamController.stream;

  StreamSubscription<List<ConnectivityResult>>? _subscription;

  void initialize() {
    _subscription = _connectivity.onConnectivityChanged
        .listen((List<ConnectivityResult> results) {
      final bool isConnected = !results.contains(ConnectivityResult.none);
      _connectionStreamController.add(isConnected);
    });
  }

  Future<bool> checkInitialConnection() async {
    final results = await _connectivity.checkConnectivity();
    return !results.contains(ConnectivityResult.none);
  }

  void dispose() {
    _subscription?.cancel();
    _connectionStreamController.close();
  }
}
