import 'package:flutter/material.dart';

import 'package:flutter/foundation.dart';
import '../Providers/AuthProvider.dart';
import '../Services/toastService.dart';
import '../config/const.dart';
import '../widgets/CommonWidget.dart';
import '../widgets/buttonsWidget.dart';
import '../widgets/lebelWidget.dart';
import '../widgets/textBoxWidget.dart';
import 'package:pos/config/language_provider.dart';




// Main SignUpPage widget
// class ForgotPasswordPage extends StatelessWidget {
class ForgotPasswordPage extends StatefulWidget {
  const ForgotPasswordPage({super.key});

  @override
  State<ForgotPasswordPage> createState() => _ForgotPasswordPageState();
}

class _ForgotPasswordPageState extends State<ForgotPasswordPage> {
  @override


  bool isLoading = false;
  final _formKey = GlobalKey<FormState>();
  final AuthNotifier authNotifier = AuthNotifier();
  final TextEditingController emailController = TextEditingController();
  final TextEditingController passwordController = TextEditingController();
  @override
  Widget build(BuildContext context) {
    return CommonFrontFormWidget(
      isAppBar: false,

      formKey: _formKey,
        isLoading:isLoading,
      formFields: [
        Text('forgot_password_instruction'.tr),
        SizedBox(height: 10),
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
        SizedBox(height: 10),

        SizedBox(height: 20),
        Container(
          width: double.infinity,
          child: CommonButton(
              onPressed: () async{
                setState(() {
                  isLoading=true;
                });
                if (_formKey.currentState?.validate() == true) {
                  // Handle successful validation
                  if (kDebugMode) {
                    print("Form is valid!");
                  }
              final result =    await  authNotifier.sendForgotPasswordLink( emailController.text,);
                 if(result == true){
                   ToastificationService.showToast(
                     description: 'reset_password_link_sent'.tr,
                     type: ToastType.success,
                   );
                 }
                } else {
                  if (kDebugMode) {
                    print("Form is invalid!");
                  }
                }
                setState(() {
                  isLoading=false;
                });
              },
              text:'send'.tr

          ),
        ),
        SizedBox(height: 20),
        Align(
          alignment: Alignment.topRight,
          child: GestureDetector(
    onTap: (){
    Navigator.pop(context);
    },
    child:  TextWithArrow(text:'back_to_login'.tr)),
        ),], title: 'forgot_password'.tr,
    );

  }
}