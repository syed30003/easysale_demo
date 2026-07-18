import 'package:flutter/material.dart';
import 'package:pos/config/AppColors.dart';
import 'package:toastification/toastification.dart';

import '../main.dart';
enum ToastType { success, warning, danger }

class ToastificationService {
  static void showToast({
    required String description,
    ToastType type = ToastType.success, // Use enum for toast type
  }) {
    // Determine background color and icon based on the toast type
    Color backgroundColor;
    IconData icon;


    switch (type) {
      case ToastType.success:
        backgroundColor = Colors.green.withOpacity(0.8);
        icon = Icons.check_circle;
        break;
      case ToastType.warning:
        backgroundColor = Colors.orange.withOpacity(0.8);
        icon = Icons.warning;
        break;
      case ToastType.danger:
        backgroundColor = Colors.red.withOpacity(0.8);
        icon = Icons.error;
        break;
    }

    toastification.show(
      context: navigatorKey.currentContext, // Ensure non-null context
      title: Row(
        children: [
          Icon(icon, color: Colors.white),
          const SizedBox(width: 8),

          Text(
             type== ToastType.success ? "Success" : type== ToastType.danger ? "Error" : "Warning"
            ,
            style: const TextStyle(fontWeight: FontWeight.bold, fontSize: 16),
          ),
        ],
      ),
      description: Text(description, style: const TextStyle(color: Colors.white)),
      alignment: Alignment.bottomCenter, // Position at the bottom
      showProgressBar: true, // Enable progress bar
      backgroundColor: backgroundColor, // Apply color based on toast type
      animationDuration: const Duration(milliseconds: 300), // Animation speed
      animationBuilder: (context, animation, alignment, child) {
        return SlideTransition(
          position: Tween<Offset>(
            begin: const Offset(0, 1), // Start at bottom off-screen
            end: Offset.zero, // End at bottom-center
          ).animate(animation),
          child: child,
        );
      },
      autoCloseDuration: const Duration(seconds: 3),
      type: type== ToastType.success ? ToastificationType.success : type== ToastType.danger ? ToastificationType.error : ToastificationType.warning

      // Auto close in 3 seconds
    );
  }
 static void showCustomSnackBar( String message, {Color? color}) {
    ScaffoldMessenger.of(navigatorKey.currentContext!).showSnackBar(
      SnackBar(
        content: Text(message),
        backgroundColor: color ?? Colors.red,
        duration: const Duration(seconds: 2),
      ),
    );
  }
  static void showAlert(String message, String title) {
    showDialog(
      context: navigatorKey.currentContext!,
      builder: (BuildContext dialogContext) {
        return AlertDialog(
          title:  Text("${title}", style: TextStyle(color: AppColors.primaryDarkColor,fontWeight: FontWeight.bold),),
          content: Text(message),
          actions: [
            TextButton(
              onPressed: () => Navigator.pop(dialogContext),
              child:  Text("OK",style: TextStyle(color: AppColors.primaryDarkColor,fontWeight: FontWeight.bold),),
            ),
          ],
        );
      },
    );
  }

}
