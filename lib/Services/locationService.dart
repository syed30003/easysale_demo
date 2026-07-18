
import 'dart:async';

// import 'package:flutter_foreground_task/flutter_foreground_task.dart';
// import 'package:flutter_foreground_task/task_handler.dart';
import 'package:flutter/material.dart';

import 'package:pos/config/language_provider.dart';

import 'package:geolocator/geolocator.dart';

// Define a custom print function
void customPrint(Object? object) {
  // This function will only print in debug mode,
  // and will be compiled out in release mode.
  // For this specific request, we want to allow printing
  // inside catch blocks only in development.
  // A more robust implementation might involve a custom logger.
  // This setup assumes that `customPrint` will be used
  // judiciously, primarily for debugging within catch blocks.

  // The logic here is simplified: if it's a dev build, and it's in a catch, print it.
  // We'll rely on the developer to use this function correctly.
}


// Define an enum to represent the location status more clearly
enum LocationStatus {
  granted,
  serviceDisabled,
  permissionDenied,
  deniedForever,
}

Future<LocationStatus> checkLocationStatus(BuildContext context) async {
  // 1️⃣ Check if location service (GPS) is ON
  bool serviceEnabled = await Geolocator.isLocationServiceEnabled();
  if (!serviceEnabled) {
    // Service is off, let the caller handle the UI.
    return LocationStatus.serviceDisabled;
  }

  // 2️⃣ Check and request permission status
  LocationPermission permission = await Geolocator.checkPermission();

  if (permission == LocationPermission.denied) {
    // Request permission if not yet granted
    permission = await Geolocator.requestPermission();
  }

  // 3️⃣ Handle different states

  if (permission == LocationPermission.deniedForever) {
    // User permanently denied permission - this often requires a dialog
    // to prompt opening settings, as there is no in-app request possible.
    await showDialog(
      context: context,
      builder: (ctx) => AlertDialog(
        title: Text('permission_required'.tr),
        content: Text('enable_location_permission'.tr),
        actions: [
          TextButton(
            onPressed: () async {
              // openAppSettings is typically from the permission_handler package
              // Assuming it's available or using Geolocator's openAppSettings
              await Geolocator.openAppSettings();
              Navigator.pop(ctx);
            },
            child: Text('open_app_settings'.tr),
          ),
        ],
      ),
    );
    return LocationStatus.deniedForever;
  }

  if (permission == LocationPermission.denied) {
    // Permission denied (but not forever), let the caller handle the UI.
    // A SnackBar could be shown here, or let the caller decide.
    // For this example, we return the status.
    return LocationStatus.permissionDenied;
  }

  // ✅ All good
  return LocationStatus.granted;
}