import 'package:firebase_messaging/firebase_messaging.dart';
import 'package:flutter/foundation.dart';

Future<String?> generateToken() async {
  try {
    return await FirebaseMessaging.instance.getToken();
  } catch (e) {
    if (kDebugMode) {
      print('Failed to get FCM token: $e');
    }
    return null;
  }
}
