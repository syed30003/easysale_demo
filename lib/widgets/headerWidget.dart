import 'package:flutter/material.dart';
import 'package:modal_progress_hud_nsn/modal_progress_hud_nsn.dart';
import 'package:pos/DataStruncture/LoginData.dart';
import 'package:pos/Services/storageService.dart';
import 'package:pos/config/AppColors.dart';
import 'package:pos/config/AssetsPath.dart';
import 'package:pos/config/language_provider.dart';

// ValueNotifier for holding user data, allowing widgets to listen for changes.
final ValueNotifier<UserModel?> loggedInUserNotifier = ValueNotifier(null);

class CommonScaffold extends StatelessWidget {
  final Widget child;
  final bool isAppBar;
  final bool isLoading;
  const CommonScaffold({super.key, required this.child, this.isAppBar = true, this.isLoading = false});
  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: isAppBar
          ? AppBar(
        backgroundColor: Colors.white,
        elevation: 0,
        leading: IconButton(
          icon: const Icon(Icons.arrow_back, color: Colors.black),
          onPressed: () {},
        ),
      )
          : null,
      body: ModalProgressHUD(
        inAsyncCall: isLoading,
        progressIndicator: const Center(
          child: CircularProgressIndicator(
            strokeWidth: 5.0, // SizedBox is not strictly necessary here
          ),
        ),
        // Let the child widget handle its own SafeArea and padding if needed.
        // This provides more flexibility.
        // The original implementation forced padding and a safe area on all children.
        child: child,
      ),
    );
  }
}

/// Optimized AppBar that uses a ValueListenableBuilder to reactively update
/// user information without needing a StatefulWidget or setState().
class CustomAppBar extends StatelessWidget implements PreferredSizeWidget {
  const CustomAppBar({super.key});

  // Asynchronous method to fetch user data and update the notifier.
  static Future<void> fetchLoggedInData() async {
    loggedInUserNotifier.value = await SessionStorageService.getUserInfo();
  }

  // Helper function to capitalize strings.
  String _capitalizeFirst(String? input) => (input?.isNotEmpty ?? false) ? '${input![0].toUpperCase()}${input.substring(1)}' : '';

  @override
  Widget build(BuildContext context) {
    return AppBar(
      title: Image.asset(
        ImagesPath.applogo1, // No need for string interpolation here
        width: 120,
      ),
      backgroundColor: Colors.white,
      elevation: 0.0,
      automaticallyImplyLeading: false,
      actions: [
        // We wrap the ValueListenableBuilder with a FutureBuilder.
        // This ensures fetchLoggedInData is called once if the initial data is null.
        FutureBuilder(
          // Call fetchLoggedInData only if the notifier's value is currently null.
          future: loggedInUserNotifier.value == null ? fetchLoggedInData() : null,
          builder: (context, snapshot) {
            // The actual UI is still driven by the ValueListenableBuilder,
            // which will rebuild when the fetch completes and updates the notifier.
            return ValueListenableBuilder<UserModel?>(
              valueListenable: loggedInUserNotifier,
              builder: (context, user, child) {
                // If the data is still loading (snapshot is waiting), show a placeholder.
                if (snapshot.connectionState == ConnectionState.waiting && user == null) {
                  return const Padding(
                    padding: EdgeInsets.only(right: 16.0),
                    child: Center(child: SizedBox(width: 20, height: 20, child: CircularProgressIndicator(strokeWidth: 2))),
                  );
                }
                return _UserInfo(user: user, capitalizeFirst: _capitalizeFirst);
              },
            );
          },
        ),
        /*ValueListenableBuilder<UserModel?>(
          valueListenable: loggedInUserNotifier,
          builder: (context, user, child) {
            return _UserInfo(user: user, capitalizeFirst: _capitalizeFirst);
          },*/
      ],
      iconTheme: const IconThemeData(size: 30),
    );
  }

  @override
  Size get preferredSize => const Size.fromHeight(kToolbarHeight);
}

/// A private, reusable widget to display user information.
/// Using a const constructor allows Flutter to cache this widget and avoid rebuilding it unnecessarily.
class _UserInfo extends StatelessWidget {
  const _UserInfo({
    required this.user,
    required this.capitalizeFirst,
  });

  final UserModel? user;
  final String Function(String?) capitalizeFirst;

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.only(right: 16.0),
      child: Column(
        mainAxisAlignment: MainAxisAlignment.center,
        crossAxisAlignment: CrossAxisAlignment.end,
        children: [
          _UserInfoRow(icon: Icons.person, text: capitalizeFirst(user?.employeeName)),
          const SizedBox(height: 2),
          _UserInfoRow(
            icon: Icons.location_on,
            iconColor: Colors.red,
            text: 'Branch: ${capitalizeFirst(user?.branchName)}',

            // text: 'Branch: ${capitalizeFirst(user?.branchName)}',
            style: const TextStyle(color: Colors.red, fontSize: 12, fontWeight: FontWeight.bold),
          ),
        ],
      ),
    );
  }
}

/// A private, reusable widget for a row containing an icon and text.
class _UserInfoRow extends StatelessWidget {
  const _UserInfoRow({
    required this.icon,
    required this.text,
    this.iconColor = Colors.black,
    this.style = const TextStyle(color: Colors.black, fontSize: 14),
  });

  final IconData icon;
  final Color iconColor;
  final String text;
  final TextStyle style;

  @override
  Widget build(BuildContext context) {
    return Row(
      children: [
        Icon(icon, size: 16, color: iconColor),
        const SizedBox(width: 4),
        Text(text, style: style),
      ],
    );
  }

  @override
  Size get preferredSize => const Size.fromHeight(kToolbarHeight);
}

class CustomAppBar2 extends StatelessWidget implements PreferredSizeWidget {
  final String title;
  final Color backgroundColor;
  final Color iconColor;
  final double elevation;
  final Widget? action; // Add an optional action widget

  const CustomAppBar2({
    super.key,
    required this.title,
    this.backgroundColor = AppColors.primarylight,
    this.iconColor = Colors.white,
    this.elevation = 0.0,
    this.action, // Accept the action widget
  });

  @override
  Widget build(BuildContext context) {
    return AppBar(
      leadingWidth: 100,
      title: Text(
        title,
        style: const TextStyle(
          color: Colors.white,
          fontWeight: FontWeight.w800,
          fontSize: 20,
        ),
      ),
      // Simplified the leading widget tree by removing nested Container and SizedBox.
      leading: TextButton.icon(
        onPressed: () {
          Navigator.pop(context);
        },
        icon: const Icon(Icons.chevron_left, color: AppColors.primaryDarkColor, size: 24),
        label:  Text(
          'back'.tr,
          style: TextStyle(
            color: AppColors.primaryDarkColor,
            fontSize: 16,
            fontWeight: FontWeight.bold,
          ),
        ),
        style: TextButton.styleFrom(
          alignment: Alignment.centerLeft,
          padding: const EdgeInsets.only(left: 10), // Simplified padding
          backgroundColor: AppColors.secondaryDarkColor,
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(6), // light border radius
          ),
        ),
      ),




      backgroundColor: backgroundColor,
      elevation: elevation,
      // iconTheme: IconThemeData(size: 20, color: Colors.white), // Set custom size
      actions: action != null ? [action!] : [], // Add the action widget if provided
    );
  }

  @override
  Size get preferredSize => const Size.fromHeight(kToolbarHeight);
}


class CustomBottomNavigationBar extends StatelessWidget {
  final int currentIndex;
  final Function(int) onTap;

  const CustomBottomNavigationBar({super.key, required this.currentIndex, required this.onTap});

  @override
  Widget build(BuildContext context) {
    return BottomNavigationBar(
      type: BottomNavigationBarType.fixed, // Good for performance with more items
      currentIndex: currentIndex,
      onTap: onTap,
      items:  [
        BottomNavigationBarItem(
          icon: Icon(Icons.home),
          label: 'home'.tr,
        ),
        BottomNavigationBarItem(
          icon: Icon(Icons.category),
          label: 'categories'.tr,
        ),
        BottomNavigationBarItem(
          icon: Icon(Icons.shopping_cart),
          label: 'cart'.tr,
        ),
        BottomNavigationBarItem(
          icon: Icon(Icons.favorite),
          label: 'favorites'.tr,
        ),
        BottomNavigationBarItem(
          icon: Icon(Icons.person),
          label: 'profile'.tr,
        ),
      ],
    );
  }
}







