import 'package:pos/config/AppColors.dart';
import 'package:pos/config/AssetsPath.dart';
import 'package:flutter/material.dart';

import 'CommonWidget.dart';

/// A widget that displays text with an arrow icon next to it.
class TextWithArrow extends StatelessWidget {
   final String text;

  const TextWithArrow({Key? key, required this.text}) : super(key: key);
  @override
  Widget build(BuildContext context) {
    return Row(
      mainAxisSize: MainAxisSize.min,
      children: [
          Text(
          text,
          style: TextStyle(fontSize: 14,fontWeight: FontWeight.bold,color: AppColors.darkGray), // Assuming AppColors.darkGray is const
        ),
        const SizedBox(width: 5),
        Image.asset( '${ImagesPath.rightArrow}',  width: 14, height: 14, ),      ],
    );
  }
}


/// A widget that displays a label with an optional icon. Optimized for performance.
class BeautifulLabelWidget extends StatelessWidget {
  final String text;
  final IconData? icon;
  final Color color;
  final double iconSize;

  const BeautifulLabelWidget({
    Key? key,
    required this.text,
     this.icon,
    this.color = AppColors.primaryDarkColor,
    this.iconSize = 24.0,
  }) : super(key: key);

  @override
  Widget build(BuildContext context) {
    return Row(
      mainAxisSize: MainAxisSize.min,
      children: [
        if (icon != null) ...[
          Icon(
            icon,
            color: color,
            size: iconSize,
          ),
          const SizedBox(width: 8.0),
        ],
        Text(
          text,
          style: TextStyle(fontSize: 16.0, fontWeight: FontWeight.bold, color: color),
        ),
      ],
    );
  }
}




class SubMenuscreen extends StatelessWidget {
  final String screenTitle;
  final List<MenuItem> menuItems;

  const SubMenuscreen({
    Key? key,
    required this.screenTitle,
    required this.menuItems,
  }) : super(key: key);

  @override
  Widget build(BuildContext context) {
    return PublicScaffold(
      title: screenTitle, // Assuming PublicScaffold handles const correctly
      body: Container(
        child: MenuListWidget(menuItems: menuItems),
      ),
      isDrawerBar: false,
      isBottomNavigationBar: false,
      isOfflineScreen: true,
    );
  }
}

class MenuListWidget extends StatelessWidget {
  final List<MenuItem> menuItems;
  const MenuListWidget({Key? key, required this.menuItems}) : super(key: key);
  @override
  Widget build(BuildContext context) {
    return ListView.separated(
      padding: const EdgeInsets.all(4),
      itemCount: menuItems.length,
      separatorBuilder: (context, index) => SizedBox(height: 12),
      itemBuilder: (context, index) {
        final item = menuItems[index];
        return GestureDetector(
          onTap: () {
            if (item.routeName != null && item.routeName!.isNotEmpty) {
              Navigator.pushNamed(context, item.routeName!);
            } else if (item.clickAction != null) {
              item.clickAction!(context);
            }
          },
          child: _MenuItemCard(item: item),
        );
      },
    );
  }
}

/// A reusable, optimized card widget for displaying a menu item.
class _MenuItemCard extends StatelessWidget {
  const _MenuItemCard({Key? key, required this.item}) : super(key: key);

  final MenuItem item;

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.symmetric(vertical: 10, horizontal: 10),
      decoration: const BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.all(Radius.circular(16.0)),
        // Removed shadow for performance, using a simple border instead.
        // Use shadows sparingly if required by design.
      ),
      child: Row(
        children: [
          Container(
            padding: const EdgeInsets.all(10),
            decoration: BoxDecoration(
              shape: BoxShape.circle,
              color: AppColors.primaryDarkColor.withOpacity(0.1),
            ),
            child: Icon(item.menuIcon, size: 28, color: AppColors.primaryDarkColor),
          ),
          const SizedBox(width: 16),
          Expanded(
            child: Text(
              item.menuName,
              style: const TextStyle(fontSize: 18, fontWeight: FontWeight.bold, color: Colors.black87),
            ),
          ),
          const Icon(Icons.arrow_forward_ios, size: 18, color: Colors.grey),
        ],
      ),
    );
  }
}







// class MenuListWidget extends StatelessWidget {
//   final List<MenuItem> menuItems;
//
//   const MenuListWidget({Key? key, required this.menuItems}) : super(key: key);
//
//   @override
//   Widget build(BuildContext context) {
//     return ListView.builder(
//       itemCount: menuItems.length,
//       itemBuilder: (context, index) {
//         final item = menuItems[index];
//
//         return Card(
//           margin: EdgeInsets.symmetric(horizontal: 3, vertical: 5),
//           elevation: 3,
//           child: ListTile(
//             leading: Icon(item.menuIcon, size: 30, color: Colors.blue),
//             title: Text(item.menuName, style: TextStyle(fontSize: 18, fontWeight: FontWeight.bold)),
//             trailing: Icon(Icons.arrow_forward_ios, size: 18, color: Colors.grey),
//             onTap: () {
//               if (item.routeName != null && item.routeName!.isNotEmpty) {
//                 Navigator.pushNamed(context, item.routeName!);
//               } else if (item.clickAction != null) {
//                 item.clickAction!(context);
//               }
//             },
//           ),
//         );
//       },
//     );
//   }
// }


class MenuItem { // This class is a data model, so it doesn't need a const constructor.
  final String menuName;
  final IconData menuIcon;
  final String? routeName;
  final void Function(BuildContext)? clickAction;

  MenuItem({
    required this.menuName,
    required this.menuIcon,
    this.routeName,
    this.clickAction,
  });
}




class PlaceholderScreen extends StatelessWidget {
  final String title;
  const PlaceholderScreen({required this.title});

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: Text(title)), // Assuming title is dynamic
      body: Center(child: Text('$title Screen', style: TextStyle(fontSize: 24))),
    );
  }
}






/// An optimized widget displaying a cart icon with a notification badge.
class CartIconWithBadge extends StatelessWidget {
  final int itemCount; // The number of items in the cart

  const CartIconWithBadge({
    Key? key,
    required this.itemCount,
  }) : super(key: key);

  @override
  Widget build(BuildContext context) {
    return Stack(
      clipBehavior: Clip.none,
      children: [
        const Icon(
          Icons.shopping_cart,
          size: 38,
          color: Color(0xB3000000), // Use const Color for optimization
        ),
        if (itemCount > 0) // Display badge if the itemCount is greater than 0
          Positioned(
            right: -4,
            top: -4,
            child: Container(
              padding: const EdgeInsets.all(4),
              decoration: const BoxDecoration(
                color: Colors.redAccent,
                shape: BoxShape.circle,
              ),
              constraints: const BoxConstraints(
                minWidth: 22,
                minHeight: 22,
              ),
              child: Center(
                child: Text(
                  '$itemCount', // Display the item count
                  style: const TextStyle(
                    color: Colors.white,
                    fontSize: 12,
                    fontWeight: FontWeight.bold,
                  ),
                ),
              ),
            ),
          ),
      ],
    );
  }
}


/// A screen to display when no data is available, with optional image.
class NoDataFoundScreen extends StatelessWidget {
  final bool isShowImage;
  final String title;
  final String message;
  final String? imagePath; // Path to your centered image
  const NoDataFoundScreen({
    Key? key,
    this.isShowImage=true,
    this.title = "No Data Found", // Default title
    this.message = "We couldn't find any records. Please try again later.", // Default message
    this.imagePath, // Ensure an image path is always provided
  }) : super(key: key);

  @override
  Widget build(BuildContext context) {
    return  Center(
        child: Padding(
          padding: const EdgeInsets.symmetric(horizontal: 20.0),
          child: Column(
            mainAxisAlignment: MainAxisAlignment.center,
            crossAxisAlignment: CrossAxisAlignment.center,
            children: [
              if(isShowImage)
                ...[
                  Image.asset(
                    imagePath ?? ImagesPath.no_data_found,
                    height: 200,
                    fit: BoxFit.contain,
                  ),
                  const SizedBox(height: 20),
                ],

              // Title (Dynamic or Default)
              Text(
                title,
                style: const TextStyle(
                  fontSize: 22,
                  fontWeight: FontWeight.bold,
                  color: Colors.black87,
                ),
                textAlign: TextAlign.center,
              ),
              const SizedBox(height: 10),
              // Message (Dynamic or Default)
              Text(
                message,
                style: const TextStyle(
                  fontSize: 16,
                  color: Colors.black54,
                ),
                textAlign: TextAlign.center,
              ),
            ],
          ),
        ),
      );
  }
}
