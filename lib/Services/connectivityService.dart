import 'dart:async';
import 'package:connectivity_plus/connectivity_plus.dart';
import 'package:flutter/foundation.dart';

class ConnectivityService {
  final Connectivity _connectivity = Connectivity();
  StreamSubscription<List<ConnectivityResult>>? _connectivitySubscription;
  Function(List<ConnectivityResult>)? _onConnectivityChanged;

  /// Initialize the service with an optional listener
  void startListening({Function(List<ConnectivityResult>)? onConnectivityChanged}) {
    _onConnectivityChanged = onConnectivityChanged;
    _connectivitySubscription = _connectivity.onConnectivityChanged.listen(
      (List<ConnectivityResult> result) {
        if (_onConnectivityChanged != null) {
          _onConnectivityChanged!(result);
        }
      },
      onError: (e) {
        if (kDebugMode) {
          print('Error listening to connectivity changes: $e');
        }
      },
    );
  }

  /// Stop listening for connectivity changes
  void stopListening() {
    _connectivitySubscription?.cancel();
    _connectivitySubscription = null;
  }

  /// Check the current connectivity status
  Future<List<ConnectivityResult>> checkConnectivity() async {
    try {
      return await _connectivity.checkConnectivity();
    } catch (e) {
      if (kDebugMode) {
        print('Error checking connectivity: $e');
      }
      return [ConnectivityResult.none]; // Return a default value on error
    }
  }
}
