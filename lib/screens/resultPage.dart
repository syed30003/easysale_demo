import 'package:flutter/material.dart';

enum MessageType { success, error, warning }

class ResultMessageScreen extends StatelessWidget {
  final String message;
  final MessageType type;

  const ResultMessageScreen(
      {super.key, required this.message, required this.type});

  @override
  Widget build(BuildContext context) {
    final (Color primary, Color background, IconData iconData, String title) =
        _getDisplayProps(type);
    return Scaffold(
      backgroundColor: background,
      body: Center(
        child: _ResultCard(
          primaryColor: primary,
          icon: iconData,
          title: title,
          message: message,
        ),
      ),
    );
  }

  // Helper to keep build method clean
  (Color, Color, IconData, String) _getDisplayProps(MessageType type) {
    switch (type) {
      case MessageType.success:
        return (
          const Color(0xFF27AE60), // primary
          const Color(0xFFE6F4EA), // background
          Icons.check,
          "Success",
        );
      case MessageType.error:
        return (
          const Color(0xFFD32F2F),
          const Color(0xFFFFEBEE),
          Icons.close,
          "Error",
        );
      case MessageType.warning:
        return (
          const Color(0xFFF57C00),
          const Color(0xFFFFF3E0),
          Icons.warning_amber_rounded,
          "Warning",
        );
    }
  }
}

/// A reusable, constant widget for the main card content.
class _ResultCard extends StatelessWidget {
  final Color primaryColor;
  final IconData icon;
  final String title;
  final String message;

  const _ResultCard({
    required this.primaryColor,
    required this.icon,
    required this.title,
    required this.message,
  });

  @override
  Widget build(BuildContext context) {
    // Using a simple Column as the layout is not complex enough to need Expanded.
    return Container(
      margin: const EdgeInsets.all(20),
      padding: const EdgeInsets.symmetric(vertical: 40, horizontal: 24),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(32),
        // Removed shadow for flatter, lighter design
      ),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          CircleAvatar(
            radius: 40,
            backgroundColor: primaryColor,
            child: Icon(icon, color: Colors.white, size: 40),
          ),
          const SizedBox(height: 24),
          Text(
            title,
            style: TextStyle(
              fontSize: 24,
              fontWeight: FontWeight.bold,
              color: primaryColor,
            ),
          ),
          const SizedBox(height: 12),
          Text(
            message,
            textAlign: TextAlign.center,
            style: const TextStyle(fontSize: 16, color: Colors.black87),
          ),
          const SizedBox(height: 32),
          ElevatedButton.icon(
            onPressed: () => Navigator.pop(context),
            style: ElevatedButton.styleFrom(
              foregroundColor: Colors.white,
              backgroundColor: primaryColor,
              padding: const EdgeInsets.symmetric(horizontal: 28, vertical: 14),
              shape: const StadiumBorder(), // A const-friendly alternative
              elevation: 0, // Flat design
            ),
            icon: const Icon(Icons.arrow_back),
            label: const Text("Go Back"),
          )
        ],
      ),
    );
  }
}
