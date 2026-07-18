import 'package:pos/config/Approutes.dart';
import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';
import 'package:pos/config/language_provider.dart';

import '../Providers/AuthProvider.dart';
import '../config/AppColors.dart';
import '../config/const.dart';
import '../widgets/CommonWidget.dart';
import '../widgets/buttonsWidget.dart';
import '../widgets/textBoxWidget.dart';

// Main SignUpPage widget
class SignUpPage extends StatefulWidget { // Keep StatefulWidget for controllers & form key
  const SignUpPage({super.key});

  @override
  State<SignUpPage> createState() => _SignUpPageState();
}

class _SignUpPageState extends State<SignUpPage> {
  final _formKey = GlobalKey<FormState>();
  final TextEditingController nameController = TextEditingController();
  final TextEditingController emailController = TextEditingController();
  final TextEditingController passwordController = TextEditingController();
  final TextEditingController confirmPasswordController =
      TextEditingController();
  final TextEditingController mobileController = TextEditingController();
  final TextEditingController referralController = TextEditingController();
  final AuthNotifier authNotifier = AuthNotifier();
  final ValueNotifier<bool> _isLoading = ValueNotifier<bool>(false);

  @override
  void dispose() {
    // Dispose controllers
    nameController.dispose();
    emailController.dispose();
    passwordController.dispose();
    confirmPasswordController.dispose();
    mobileController.dispose();
    referralController.dispose();
    _isLoading.dispose();
    super.dispose();
  }

  Future<void> _signUp() async {
    if (_formKey.currentState?.validate() != true) {
      if (kDebugMode) print("Form is invalid!");
      return;
    }

    if (kDebugMode) print("Form is valid!");
    _isLoading.value = true;

    final isSignUpSuccessful = await authNotifier.signUp(
      userName: nameController.text,
      email: emailController.text,
      password: passwordController.text,
      confirmPassword: confirmPasswordController.text,
      mobileNo: mobileController.text,
      referral: referralController.text,
    );

    _isLoading.value = false;

    if (isSignUpSuccessful && mounted) {
      if (kDebugMode) print('User registered successfully!');
      Navigator.pushNamedAndRemoveUntil(
        context,
        Approutes.home,
        (Route<dynamic> route) => false,
      );
    } else {
      if (kDebugMode) print('Sign-up failed!');
      // Optionally show a failure message to the user
    }
  }

  @override
  Widget build(BuildContext context) {
    // Using ValueListenableBuilder to rebuild only the necessary parts when `_isLoading` changes.
    return ValueListenableBuilder<bool>(
      valueListenable: _isLoading,
      builder: (context, isLoading, child) {
        return CommonFrontFormWidget(
          isAppBar: false,
          formKey: _formKey,
          isLoading: isLoading,
          formFields: [
            _buildSignUpForm(),
          ],
          title: 'sign_up'.tr,
        );
      },
    );
  }

  // Extracted the form into a separate builder method for better readability.
  // Using ListView.builder for efficient rendering, even with a small number of items.
  Widget _buildSignUpForm() {
    // This list holds configuration for our form fields, making the ListView.builder cleaner.
    final formItems = <Widget>[
      CustomTextField(
        controller: nameController,
        labelText: 'customer_name'.tr,
        validator: (value) {
          if (value == null || value.isEmpty) {
            return 'Please enter your name';
          }
          return null;
        },
      ),
      CustomTextField(
        controller: emailController,
        labelText: 'email'.tr,
        validator: (value) {
          if (value == null || value.isEmpty) {
            return 'please_enter_email'.tr;
          }
          if (!ConstantVariables.emailRegExp.hasMatch(value)) {
            return 'please_enter_valid_email'.tr;
          }
          return null;
        },
      ),
      CustomTextField(
        controller: passwordController,
        labelText: 'password'.tr,
        isPassword: true,
        validator: (value) {
          if (value == null || value.isEmpty) {
            return 'please_enter_password'.tr;
          }
          return null;
        },
      ),
      CustomTextField(
        controller: confirmPasswordController,
        labelText: 'confirm_password'.tr,
        isPassword: true,
        validator: (value) {
          if (value == null || value.isEmpty) {
            return 'Please confirm your password';
          }
          if (passwordController.text != confirmPasswordController.text) {
            return 'Passwords do not match';
          }
          return null;
        },
      ),
      CustomTextField(
        controller: mobileController,
        labelText: 'mobile_no'.tr,
        inputType: TextInputType.phone,
        maxLength: 9,
        validator: (value) {
          if (value == null || value.isEmpty) {
            return 'please_enter_mobile'.tr;
          }
          if (value.length != 9) {
            return 'Please enter a valid mobile number';
          }
          return null;
        },
      ),
      CustomTextField(
        controller: referralController,
        labelText: 'referral_code'.tr,
        inputType: TextInputType.text,
        textCapitalization: TextCapitalization.characters,
        validator: (value) => null, // Simplified validator
      ),
      const SizedBox(height: 10), // Reduced spacing
      CommonButton(
        onPressed: _signUp,
        text: 'SIGN UP',
      ),
      const SizedBox(height: 10),
      Align(
        alignment: Alignment.centerRight,
        child: InkWell( // Using InkWell for visual feedback on tap
          onTap: () {
            Navigator.pushNamed(context, Approutes.customerscreen);
          },
          child: const Padding(
            padding: EdgeInsets.symmetric(vertical: 8.0),
            child: TextWithArrow(text: 'Already have an account?'),
          ),
        ),
      ),
    ];

    return ListView.builder(
      shrinkWrap: true,
      physics: const NeverScrollableScrollPhysics(),
      itemCount: formItems.length,
      itemBuilder: (context, index) {
        // Using a simple Column with spacing for cleaner layout than multiple SizedBox widgets.
        return Padding(
          padding: const EdgeInsets.only(bottom: 10.0),
          child: formItems[index],
        );
      },
    );
  }
}

// This is a placeholder for your TextWithArrow widget.
// It is extracted and given a const constructor for performance.
class TextWithArrow extends StatelessWidget {
  final String text;
  const TextWithArrow({super.key, required this.text});

  @override
  Widget build(BuildContext context) {
    return Row(
      mainAxisSize: MainAxisSize.min,
      children: [
        Text(
          text,
          style: const TextStyle(color: AppColors.primaryDarkColor),
        ),
        const SizedBox(width: 4),
        const Icon(
          Icons.arrow_forward,
          color: AppColors.primaryDarkColor,
          size: 16,
        ),
      ],
    );
  }
}
