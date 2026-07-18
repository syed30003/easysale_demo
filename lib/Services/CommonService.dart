


import 'dart:io';

import 'package:device_info_plus/device_info_plus.dart';
import 'package:flutter/foundation.dart';

class Commonservice {
 static String toTwoDecimal(dynamic value) {
    try {
      double number = double.tryParse(value.toString()) ?? 0.0;
      return number.toStringAsFixed(2);
    } catch (e) {
      if (kDebugMode) {
        print("Error in toTwoDecimal: $e");
      }
      return "0.00"; // Default if conversion fails
    }
  }

 static Future<String?> getDeviceId() async {
   DeviceInfoPlugin deviceInfo = DeviceInfoPlugin();

   if (Platform.isAndroid) {
     AndroidDeviceInfo androidInfo = await deviceInfo.androidInfo;
     // Android la recommended: ANDROID_ID
     return androidInfo.id; // OR androidInfo.androidId (newer versions)
   } else if (Platform.isIOS) {
     IosDeviceInfo iosInfo = await deviceInfo.iosInfo;
     return iosInfo.identifierForVendor; // iOS unique ID
   }
   return null;
 }

static String formatQuantity(num? quantity) {
   if (quantity == null) return '1';
   return quantity % 1 == 0 ? quantity.toInt().toString() : quantity.toString();
 }
 /// Converts a raw quantity to int if whole, or rounds to 3 decimals if fractional.
 static num formatQuantity2(dynamic rawQuantity) {
   if (rawQuantity == null) return 0;

   double quantity;

   if (rawQuantity is int) {
     quantity = rawQuantity.toDouble();
   } else if (rawQuantity is double) {
     quantity = rawQuantity;
   } else if (rawQuantity is String) {
     quantity = double.tryParse(rawQuantity) ?? 0.0;
   } else {
     return 0;
   }

   if (quantity % 1 == 0) {
     return quantity.toInt(); // whole number
   } else {
     // round to 3 decimals but do not pad with zeros
     final rounded = (quantity * 1000).round() / 1000;
     return rounded;
   }
 }



}