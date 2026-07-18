import 'package:flutter/material.dart';

import '../config/AppColors.dart';


class CommonButton extends StatelessWidget {
  final String text;
  final Future<void> Function()? onPressed; // Accepts Future<void> function
  final Color textColor;
  final IconData? icon;
  final Color backgroundColor;
  final double horizontalPadding;
  final double verticalPadding;
  final TextStyle textStyle;

  const CommonButton({
    required this.text,
    required this.onPressed,
    this.icon,
    this.backgroundColor = AppColors.primaryDarkColor, // Default color if not provided
    this.horizontalPadding = 50,
    this.verticalPadding = 15,
    this.textStyle = const TextStyle(fontSize: 16, color: Colors.white),
    this.textColor=Colors.white
  });

  @override
  Widget build(BuildContext context) {
    return ElevatedButton(
      onPressed: onPressed,
      style: ElevatedButton.styleFrom(
        backgroundColor: backgroundColor,
        padding: const EdgeInsets.symmetric(vertical: 15),
        textStyle: const TextStyle(fontSize: 16),
        shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(8)),
      ),

      // style: ElevatedButton.styleFrom(
      //   backgroundColor: backgroundColor,
      //   padding: EdgeInsets.symmetric(
      //     horizontal: horizontalPadding,
      //     vertical: verticalPadding,
      //   ),
      // ),
      child: Center(
          child: Text(
            "${text}",
            style: textStyle.copyWith(
              color: textColor,
              fontWeight: FontWeight.bold, // Makes text bold
              //   ),,
            ),
          )),
      // child: Text(
      //   text,
      //   style: textStyle.copyWith(
      //     fontWeight: FontWeight.bold, // Makes text bold
      //   ),
      // ),
    );
  }
}
// class CommonButton extends StatelessWidget {
//   final String text;
//   final Future<void> Function()? onPressed; // Accepts Future<void> function
//   final Color textColor;
//   final Color backgroundColor;
//   final double horizontalPadding;
//   final double verticalPadding;
//   final TextStyle textStyle;
//
//   const CommonButton({
//     required this.text,
//     required this.onPressed,
//     this.backgroundColor = AppColors.primaryDarkColor, // Default color if not provided
//     this.horizontalPadding = 50,
//     this.verticalPadding = 15,
//     this.textStyle = const TextStyle(fontSize: 16, color: Colors.white),
//     this.textColor=Colors.white
//   });
//
//   @override
//   Widget build(BuildContext context) {
//     return ElevatedButton(
//       onPressed: onPressed,
//       style: ElevatedButton.styleFrom(
//         backgroundColor: backgroundColor,
//         padding: const EdgeInsets.symmetric(vertical: 15),
//         textStyle: const TextStyle(fontSize: 16),
//         shape: RoundedRectangleBorder(
//             borderRadius: BorderRadius.circular(8)),
//       ),
//
//       // style: ElevatedButton.styleFrom(
//       //   backgroundColor: backgroundColor,
//       //   padding: EdgeInsets.symmetric(
//       //     horizontal: horizontalPadding,
//       //     vertical: verticalPadding,
//       //   ),
//       // ),
//       child: Center(
//         child: Text(
//           "${text}",
//           style: textStyle.copyWith(
//             color: textColor,
//         fontWeight: FontWeight.bold, // Makes text bold
//     //   ),,
//         ),
//       )),
//       // child: Text(
//       //   text,
//       //   style: textStyle.copyWith(
//       //     fontWeight: FontWeight.bold, // Makes text bold
//       //   ),
//       // ),
//     );
//   }
// }

class SmallButton extends StatelessWidget {
  final String text;
  final VoidCallback onPressed;
  final Color backgroundColor;
  final double horizontalPadding;
  final double verticalPadding;
  final TextStyle textStyle;
  final double borderRadius;

  const SmallButton({
    required this.text,
    required this.onPressed,
    this.backgroundColor = AppColors.secondaryDarkColor, // Replace with AppColors.primaryDarkColor if needed
    this.horizontalPadding = 8.0,
    this.verticalPadding = 4.0,
    this.textStyle = const TextStyle(color: Colors.white),
    this.borderRadius = 10.0, // Medium border radius
  });


  @override
  Widget build(BuildContext context) {
    return ElevatedButton(
      onPressed: onPressed,
      style: ElevatedButton.styleFrom(
        backgroundColor: backgroundColor,
        padding: EdgeInsets.symmetric(
          horizontal: horizontalPadding,
          vertical: verticalPadding,
        ),
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(borderRadius),
        ),
      ),
      child: Text(text, style:AppColors.secondaryDarkColor== this.backgroundColor? TextStyle(color: AppColors.primaryDarkColor,fontWeight: FontWeight.bold) :textStyle),

    );
  }
}

class MyStyleButton {
 static Widget buildActionButton(IconData icon, String text, Color color, VoidCallback onPressed) {
    return OutlinedButton.icon(
      icon: Icon(icon, size: 20, color: color),
      label: Text(
        text,
        style: TextStyle(
          color: color,
          fontWeight: FontWeight.bold,
        ),
      ),
      style: OutlinedButton.styleFrom(
        padding: EdgeInsets.symmetric(horizontal: 18, vertical: 12),
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
        side: BorderSide(color: color, width: 2), // Outline color
        foregroundColor: color,
      ),
      onPressed: onPressed,
    );
  }
}



class CustomButtonWithIcon extends StatelessWidget {
  final String label;
  final IconData icon;
  final VoidCallback onPressed;
  final Color? backgroundColor;

  const CustomButtonWithIcon({
    Key? key,
    required this.label,
    required this.icon,
    required this.onPressed,
    this.backgroundColor,
  }) : super(key: key);

  @override
  Widget build(BuildContext context) {
    return ElevatedButton.icon(
      onPressed: onPressed,
      style: ElevatedButton.styleFrom(
        backgroundColor: backgroundColor ?? AppColors.primaryDarkColor,
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(10),
        ),
        padding: EdgeInsets.symmetric(horizontal: 20, vertical: 12),
      ),
      icon: Icon(icon, color: Colors.white),
      label: Text(
        label,
        style: TextStyle(
          fontSize: 16,
          fontWeight: FontWeight.bold,
          color: Colors.white,
        ),
      ),
    );
  }
}


class CommonOutlinedIconButton extends StatelessWidget {
  final VoidCallback onPressed;
  final IconData icon;
  final String label;
  final Color? color;
  final double borderRadius;
  final EdgeInsets padding;
  final double iconSize;
  final double fontSize;

  const CommonOutlinedIconButton({
    super.key,
    required this.onPressed,
    required this.icon,
    required this.label,
    this.color,
    this.borderRadius = 20,
    this.padding = const EdgeInsets.symmetric(horizontal: 14, vertical: 10),
    this.iconSize = 18,
    this.fontSize = 14,
  });

  @override
  Widget build(BuildContext context) {
    final effectiveColor = color ?? Theme.of(context).colorScheme.primary;

    return OutlinedButton.icon(
      onPressed: onPressed,
      icon: Icon(icon, size: iconSize, color: effectiveColor),
      label: Text(
        label,
        style: TextStyle(
          fontSize: fontSize,
          fontWeight: FontWeight.w500,
          color: effectiveColor,
        ),
      ),
      style: OutlinedButton.styleFrom(
        foregroundColor: effectiveColor,
        side: BorderSide(color: effectiveColor, width: 1.2),
        padding: padding,
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(borderRadius),
        ),
      ),
    );
  }
}


class ButtonBelowTextWidget extends StatelessWidget {
  final VoidCallback onTap;
  final IconData icon;
  final Color iconColor;
  final String text;
  final Color textColor;
  final Color backgroundColor;

  const ButtonBelowTextWidget({
    Key? key,
    required this.onTap,
    this.icon = Icons.print,
    this.iconColor = Colors.black,
    this.text = 'Print',
    this.textColor = Colors.black,
    this.backgroundColor = const Color(0xFFE0E0E0), // default grey[200]
  }) : super(key: key);

  @override
  Widget build(BuildContext context) {
    return GestureDetector(
      onTap: onTap,
      child: Container(
        padding: const EdgeInsets.all(8),
        decoration: BoxDecoration(
          color: backgroundColor,
          borderRadius: BorderRadius.circular(8),
        ),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Icon(icon, color: iconColor, size: 30),
            const SizedBox(height: 4),
            Text(
              text,
              style: TextStyle(fontSize: 12, color: textColor),
            ),
          ],
        ),
      ),
    );
  }
}





class CustomButton extends StatelessWidget {
  final String? text;
  final IconData? icon;
  final VoidCallback? onPressed;

  // Customization
  final Color? buttonColor;
  final Color? textColor;
  final Color? iconColor;
  final double borderRadius;
  final EdgeInsetsGeometry padding;
  final double elevation;
  final double iconSize;
  final TextStyle? textStyle;
  final BorderSide? border;

  const CustomButton({
    Key? key,
    this.text,
    this.icon,
    required this.onPressed,
    this.buttonColor,
    this.textColor,
    this.iconColor,
    this.borderRadius = 8.0,
    this.padding = const EdgeInsets.symmetric(horizontal: 16.0, vertical: 12.0),
    this.elevation = 2.0,
    this.iconSize = 20.0,
    this.textStyle,
    this.border,
  }) : super(key: key);

  @override
  Widget build(BuildContext context) {
    final hasIcon = icon != null;
    final hasText = text != null && text!.isNotEmpty;

    return ElevatedButton(
      onPressed: onPressed,
      style: ElevatedButton.styleFrom(
        backgroundColor: buttonColor ?? AppColors.primaryDarkColor,
        padding: padding,
        elevation: elevation,
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(borderRadius),
          side: border ?? BorderSide.none,
        ),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          if (hasIcon)
            Icon(icon, size: iconSize, color: iconColor ?? Colors.white),
          if (hasIcon && hasText) SizedBox(width: 8),
          if (hasText)
            Text(
              text!,
              style: textStyle ??
                  TextStyle(
                    color: textColor ?? Colors.white,
                    fontSize: 16,
                    fontWeight: FontWeight.w500,
                  ),
            ),
        ],
      ),
    );
  }
}
class CustomButton2 extends StatelessWidget {
  /// The callback function to be executed when the button is tapped.
  final VoidCallback onTap;

  /// The icon to display on the button (optional).
  final IconData? icon;

  /// The text to display on the button (optional).
  final String? text;

  /// The background color of the button (optional).
  final Color? buttonColor;

  /// The color of the icon and text (optional).
  final Color? textColor;

  /// A boolean to control the loading state of the button.
  /// If true, a CircularProgressIndicator and loadingText will be shown.
   bool isLoading;

  /// The text to display when the button is in a loading state (optional).
  final String? loadingText;

  /// Creates a CustomButton.
  ///
  /// Requires an [onTap] callback.
  /// Either [icon] or [text] (or both) must be provided.
   CustomButton2({
    Key? key,
    required this.onTap,
    this.icon,
    this.text,
    this.buttonColor,
    this.textColor,
    this.isLoading = false,
    this.loadingText,
  }) : super(key: key);
  @override
  Widget build(BuildContext context) {
    // Assert that if not in a loading state, either an icon or text must be provided.
    // The loading state is handled by the loadingText property.
    assert(isLoading || icon != null || text != null, 'CustomButton must have either an icon or text when not in a loading state.');

    return InkWell(
      // The onTap function is null when the button is loading, disabling it.
      onTap: isLoading ? null : onTap,
      borderRadius: BorderRadius.circular(12.0),
      child: Container(
        padding: const EdgeInsets.symmetric(horizontal: 20.0, vertical: 12.0),
        decoration: BoxDecoration(
          color: buttonColor ?? AppColors.primaryDarkColor,
          borderRadius: BorderRadius.circular(12.0),
          boxShadow: [
            BoxShadow(
              color: AppColors.lightGrey.withOpacity(0.5),
              spreadRadius: 2,
              blurRadius: 5,
              offset: const Offset(0, 3),
            ),
          ],
        ),
        child: Row(
          mainAxisSize: MainAxisSize.min, // Wrap content to the smallest size
          children: [
            // Display loading indicator if the button is in a loading state
            if (isLoading) ...[
              const SizedBox(
                width: 24,
                height: 24,
                child: CircularProgressIndicator(
                  strokeWidth: 2.0,
                  valueColor: AlwaysStoppedAnimation<Color>(Colors.white),
                ),
              ),
              if (loadingText != null)
                const SizedBox(width: 8),
              if (loadingText != null)
                Text(
                  loadingText!,
                  style: TextStyle(
                    color: textColor ?? Colors.white,
                    fontWeight: FontWeight.bold,
                    fontSize: 16,
                  ),
                ),
            ] else ...[
              // Display icon if it's not loading and an icon is provided
              if (icon != null)
                Icon(
                  icon,
                  color: textColor ?? Colors.white,
                  size: 24,
                ),

              // Add space between the icon and text if both are present
              if (icon != null && text != null)
                const SizedBox(width: 8),

              // Display text if it's not loading and text is provided
              if (text != null)
                Text(
                  text!,
                  style: TextStyle(
                    color: textColor ?? Colors.white,
                    fontWeight: FontWeight.bold,
                    fontSize: 16,
                  ),
                ),
            ],
          ],
        ),
      ),
    );
  }
}



// loader_widget.dart

class LoaderWidget extends StatefulWidget {
  const LoaderWidget({Key? key}) : super(key: key);

  @override
  _LoaderWidgetState createState() => _LoaderWidgetState();
}

class _LoaderWidgetState extends State<LoaderWidget>
    with SingleTickerProviderStateMixin {
  late AnimationController _controller;
  late Animation<double> _animation;

  @override
  void initState() {
    super.initState();
    _controller = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 1000),
    )..repeat(reverse: true);
    _animation = Tween<double>(begin: 0.8, end: 1.2).animate(
      CurvedAnimation(parent: _controller, curve: Curves.easeInOut),
    );
  }

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return Center(
      child: AnimatedBuilder(
        animation: _animation,
        builder: (context, child) {
          return Transform.scale(
            scale: _animation.value,
            child: Container(
              width: 50,
              height: 50,
              decoration: BoxDecoration(
                color: Colors.blue.withOpacity(0.5),
                shape: BoxShape.circle,
              ),
              child: Center(
                child: CircularProgressIndicator(
                  strokeWidth: 3,
                  valueColor: AlwaysStoppedAnimation<Color>(AppColors.primaryDarkColor),
                ),
              ),
            ),
          );
        },
      ),
    );
  }
}

// class LoaderWidget extends StatelessWidget {
//   const LoaderWidget({
//     Key? key,
//     this.color,
//     this.strokeWidth = 4.0,
//   }) : super(key: key);
//
//   final Color? color;
//   final double strokeWidth;
//
//   @override
//   Widget build(BuildContext context) {
//     return Center(
//       child: CircularProgressIndicator(
//         valueColor: color != null
//             ? AlwaysStoppedAnimation<Color>(color!)
//             : null,
//         strokeWidth: strokeWidth,
//       ),
//     );
//   }
// }