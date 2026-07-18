import 'package:flutter/material.dart';
import 'package:pos/config/AppColors.dart';

/// A stateless, optimized confirmation dialog.
///
/// Uses flat colors and const widgets for better performance.
/// Avoids `StatefulWidget` and animations for a lighter build.
class CustomConfirmationDialog extends StatelessWidget {
  final String title;
  final String content;
  final String confirmText;
  final String cancelText;
  final VoidCallback onConfirm;
  final VoidCallback? onCancel;

  /// Creates a confirmation dialog.
  const CustomConfirmationDialog({
    super.key,
    required this.title,
    required this.content,
    required this.confirmText,
    required this.cancelText,
    required this.onConfirm,
    this.onCancel,
  });

  @override
  Widget build(BuildContext context) {
    return AlertDialog(
      title: Text(
        title,
        style: const TextStyle(
          fontWeight: FontWeight.bold,
          fontSize: 18,
          color: Colors.black,
        ),
      ),
      content: Text(content, style: const TextStyle(fontWeight: FontWeight.w500)),
      actions: [
        TextButton(
          onPressed: onCancel ?? () => Navigator.of(context).pop(),
          child: Text(cancelText, style: const TextStyle(fontWeight: FontWeight.bold)),
        ),
        ElevatedButton(
          style: ElevatedButton.styleFrom(
            backgroundColor: AppColors.primaryDarkColor, // Use a flat color
            foregroundColor: Colors.white, // Define text color for the button
            elevation: 0, // Remove shadow
          ),
          onPressed: () {
            Navigator.of(context).pop(); // Always pop before confirming
            onConfirm();
          },
          child: Text(confirmText, style: const TextStyle(fontWeight: FontWeight.bold)),
        ),
      ],
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.all(Radius.circular(12.0)),
      ),
      backgroundColor: Colors.white,
      elevation: 4.0, // Reduced elevation
    );
  }
}

/// A stateless, optimized custom dialog widget.
///
/// Features a clean, flat design, uses `const` widgets and constructors,
/// and avoids unnecessary animations and state management for better performance.
class CustomDialog extends StatelessWidget {
  final String title;
  final Widget content;
  final List<Widget> actions;
  final VoidCallback? onClose;

  /// Creates a custom dialog.
  const CustomDialog({
    super.key,
    required this.title,
    required this.content,
    required this.actions,
    this.onClose,
  });

  @override
  Widget build(BuildContext context) {
    return AlertDialog(
      backgroundColor: Colors.white,
      elevation: 4.0, // Reduced elevation
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.all(Radius.circular(12.0)),
      ),
      // Use titlePadding to manage space and avoid an extra Container
      titlePadding: const EdgeInsets.fromLTRB(0, 0, 8.0, 0),
      title: _DialogTitleBar(
        title: title,
        onClose: onClose ?? () => Navigator.of(context).pop(),
      ),
      content: content, // Let AlertDialog handle scrolling if needed
      actions: actions,
    );
  }
}

// class CustomDialog extends StatelessWidget {
//   final String title;
//   final Widget content;
//   final List<Widget> actions;
//   final VoidCallback? onClose;
//
//   const CustomDialog({
//     Key? key,
//     required this.title,
//     required this.content,
//     required this.actions,
//     this.onClose,
//   }) : super(key: key);
//
//   @override
//   Widget build(BuildContext context) {
//     return AlertDialog(
//       backgroundColor: Colors.white,
//       title:Container(
//
//               decoration: BoxDecoration(
//                   borderRadius: BorderRadius.circular(8), // Adjust this value for ~8% effect
//                   shape: BoxShape.rectangle,
//                 gradient: LinearGradient(
//                   colors: [AppColors.primaryDarkColor, AppColors.primaryDarkColor],
//                   begin: Alignment.topLeft,
//                   end: Alignment.bottomRight,
//                 )),
//         child:  Row(
//           mainAxisAlignment: MainAxisAlignment.spaceBetween,
//           children: [
//             // Title with Clean Background
//             Container(
//               padding: const EdgeInsets.symmetric(horizontal: 16.0, vertical: 8.0),
//               // decoration: BoxDecoration(
//               //   color: Colors.grey.shade200, // Light background color
//               //   borderRadius: BorderRadius.circular(8.0),
//               // ),
//               child: Text(
//                 title,
//                 style: const TextStyle(
//                   fontWeight: FontWeight.bold,
//                   fontSize: 18,
//                   color: Colors.white,
//                   letterSpacing: 0.5,
//                 ),
//               ),
//             ),
//             // Close Button (Simple and Clean)
//             IconButton(
//               icon: const Icon(Icons.close, color: Colors.white),
//               onPressed: onClose ?? () => Navigator.of(context).pop(),
//             ),
//           ],
//         ),
//       ),
//
//
//
//       // title: Row(
//       //   mainAxisAlignment: MainAxisAlignment.spaceBetween,
//       //   children: [
//       //     Container(
//       //       padding: const EdgeInsets.symmetric(horizontal: 16.0, vertical: 8.0),
//       //       decoration: BoxDecoration(
//       //         gradient: LinearGradient(
//       //           colors: [AppColors.primarylight, AppColors.primaryDarkColor],
//       //           begin: Alignment.topLeft,
//       //           end: Alignment.bottomRight,
//       //         ),
//       //         borderRadius: BorderRadius.circular(12.0),
//       //         boxShadow: [
//       //           BoxShadow(
//       //             color: Colors.black.withOpacity(0.2),
//       //             offset: const Offset(2, 4),
//       //             blurRadius: 6.0,
//       //           ),
//       //         ],
//       //       ),
//       //       child: Row(
//       //         mainAxisAlignment: MainAxisAlignment.spaceBetween,
//       //
//       //         children: [
//       //           Icon(Icons.star, color: Colors.white, size: 20), // Optional Icon
//       //           const SizedBox(width: 8),
//       //           Text(
//       //             title,
//       //             style: const TextStyle(
//       //               fontWeight: FontWeight.bold,
//       //               fontSize: 18,
//       //               color: Colors.white,
//       //               letterSpacing: 0.5,
//       //             ),
//       //           ),
//       //
//       //         ],
//       //       ),
//       //     ),
//       //     IconButton(
//       //       icon: const Icon(Icons.close),
//       //       onPressed: onClose ?? () => Navigator.of(context).pop(),
//       //     ),
//       //
//       //     // Text(
//       //     //   title,
//       //     //   style: const TextStyle(
//       //     //     fontSize: 20,
//       //     //     fontWeight: FontWeight.bold,
//       //     //   ),
//       //     // ),
//       //     // IconButton(
//       //     //   icon: const Icon(Icons.close),
//       //     //   onPressed: onClose ?? () => Navigator.of(context).pop(),
//       //     // ),
//       //   ],
//       // ),
//       content: SingleChildScrollView(
//         child: Container(
//
//           child:  content,
//         )
//
//       ),
//       actions: actions,
//       shape: RoundedRectangleBorder(
//         borderRadius: BorderRadius.circular(12.0),
//       ),
//     );
//   }
// }

/// A reusable, const-constructible widget for the dialog title bar.
class _DialogTitleBar extends StatelessWidget {
  final String title;
  final VoidCallback onClose;

  const _DialogTitleBar({required this.title, required this.onClose});

  @override
  Widget build(BuildContext context) {
    // Using a simpler Container with a flat color instead of a gradient
    return Container(
      padding: const EdgeInsets.only(left: 16.0),
      color: AppColors.primaryDarkColor,
      child: Row(
        mainAxisAlignment: MainAxisAlignment.spaceBetween,
        children: [
          // Use Expanded to allow title to take available space and wrap if needed
          Expanded(
            child: Text(
              title,
              style: const TextStyle(
                fontWeight: FontWeight.bold,
                fontSize: 18,
                color: Colors.white,
                letterSpacing: 0.5,
              ),
              overflow: TextOverflow.ellipsis,
            ),
          ),
          IconButton(icon: const Icon(Icons.close, color: Colors.white), onPressed: onClose),
        ],
      ),
    );
  }
}


// class CustomDialog extends StatelessWidget {
//   final String title;
//   final Widget content;
//   final List<Widget> actions;
//   final VoidCallback? onClose;
//
//   const CustomDialog({
//     Key? key,
//     required this.title,
//     required this.content,
//     required this.actions,
//     this.onClose,
//   }) : super(key: key);
//
//   @override
//   Widget build(BuildContext context) {
//     return Dialog(
//       shape: RoundedRectangleBorder(
//         borderRadius: BorderRadius.circular(12.0),
//       ),
//       child: Padding(
//         padding: const EdgeInsets.all(16.0),
//         child: Column(
//           mainAxisSize: MainAxisSize.max,
//           children: [
//             // Title Row with Close Icon
//             Row(
//               mainAxisAlignment: MainAxisAlignment.spaceBetween,
//               children: [
//                 Text(
//                   title,
//                   style: const TextStyle(
//                     fontSize: 20,
//                     fontWeight: FontWeight.bold,
//                   ),
//                 ),
//                 IconButton(
//                   icon: const Icon(Icons.close),
//                   onPressed: onClose ?? () => Navigator.of(context).pop(),
//                 ),
//               ],
//             ),
//             const Divider(height: 20, thickness: 1),
//             // Content Section - Wrapped in SingleChildScrollView
//             Expanded(
//               child: SingleChildScrollView(
//                 child: content,  // Now scrollable content
//               ),
//             ),
//             const SizedBox(height: 16),
//             // Actions Section
//             Row(
//               mainAxisAlignment: MainAxisAlignment.end,
//               children: actions,
//             ),
//           ],
//         ),
//       ),
//     );
//   }
// }

