import 'dart:async';
import 'package:pos/Providers/AuthProvider.dart';
import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';
import '../Services/toastService.dart';
import '../config/AppColors.dart';
import '../config/Approutes.dart';
import '../widgets/CommonWidget.dart';
import '../widgets/buttonsWidget.dart';
import '../widgets/textBoxWidget.dart';
import 'package:url_launcher/url_launcher.dart';
import 'package:pos/config/language_provider.dart';
// Main SignUpPage widget
// class SignInPage extends StatelessWidget {
class SignInPage extends StatefulWidget {
  const SignInPage({super.key});
  @override
  State<SignInPage> createState() => _SignInPageState();
}

class _SignInPageState extends State<SignInPage> {
  @override
  bool isLoading = false;
  final _formKey = GlobalKey<FormState>();
  final AuthNotifier authNotifier = AuthNotifier();
  final TextEditingController emailController = TextEditingController();
  final TextEditingController passwordController = TextEditingController();
  @override
  Widget build(BuildContext context) {
    return
      CommonFrontFormWidget(
      isAppBar: false,
      formKey: _formKey,
      isLoading: isLoading,
      formFields: [
        CustomTextField(
          controller: emailController,
          inputType: TextInputType.emailAddress,
       labelText: 'username'.tr,
validator: (value) {
  if (value == null || value.isEmpty) {
    return 'please_enter_username'.tr;
  }
            // if (!ConstantVariables.emailRegExp.hasMatch(value)) { return 'please_enter_valid_email'.tr; }
            return null;
          },
        ),
        SizedBox(height: 10),
        CustomTextField(
          maxLength: 4,
          inputType: TextInputType.number,
          controller: passwordController,
      labelText: 'password'.tr,
validator: (value) {
  if (value == null || value.isEmpty) {
    return 'please_enter_password'.tr;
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
                // Navigator.pushNamedAndRemoveUntil(
                //   context,
                //   '${Approutes.home}',
                //       (Route<dynamic> route) => false,
                // );
                if (_formKey.currentState?.validate() == true) {
                  // Handle successful validation
                  if (kDebugMode) {
                    print("Form is valid!");
                  }
                // await  authNotifier.login(emailController.text, passwordController.text);
                 final loginRes= await  authNotifier.login(username: emailController.text, password: passwordController.text);
                  if(loginRes == true){
                    Navigator.pushNamedAndRemoveUntil(
                      context,
                      '${Approutes.home}',
                          (Route<dynamic> route) => false,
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
             text: 'login'.tr,


          ),
        ),
        // SizedBox(height: 20),
    //     Align(
    //       alignment: Alignment.topRight,
    //       child:  GestureDetector(
    // onTap: (){
    //   Navigator.pushNamed(context, Approutes.forgotPassword);
    // },
    //         child: TextWithArrow(text:'Forgot your password?'),
    // )
    //
    //     ),
        SizedBox(height: 20),
        // Align(
        //     alignment: Alignment.topRight,
        //     child:  GestureDetector(
        //       onTap: (){
        //         Navigator.pushNamed(context, Approutes.generateOtp);
        //       },
        //       child: TextWithArrow(text:'sign_in_otp_title'.tr),
        //     )
        //
        // ),
        // Expanded(
        //     child: Column(
        //       mainAxisAlignment: MainAxisAlignment.center,
        //       crossAxisAlignment: CrossAxisAlignment.center,
        //   children: [
        //     Text(
        //       "Seamless Sales, Smart Transactions",
        //       textAlign: TextAlign.center,
        //       style: TextStyle(
        //         fontSize: 18,
        //         fontWeight: FontWeight.bold,
        //         color: Colors.black87,
        //       ),
        //     ),
        //     SizedBox(height: 5),
        //     Text(
        //       "Powered by Touch Icon Automation",
        //       textAlign: TextAlign.center,
        //       style: TextStyle(
        //         fontSize: 14,
        //         fontWeight: FontWeight.w500,
        //         color: Colors.blueAccent,
        //       ),
        //     ),
        //   ],
        // ))

      ], title: 'sign_in_title'.tr,

    );

  }
}
class SignInWithOtpPage extends StatefulWidget {
  const SignInWithOtpPage({super.key});

  @override
  State<SignInWithOtpPage> createState() => _SignInWithOtpPageState();
}

class _SignInWithOtpPageState extends State<SignInWithOtpPage> {
  bool isLoading = false;
  bool isOtpSent = false;
  int remainingTime = 30;
  Timer? _timer;

  final _formKey = GlobalKey<FormState>();
  final AuthNotifier authNotifier = AuthNotifier();
  final TextEditingController usernameController = TextEditingController();

  void startTimer() {
    setState(() {
      remainingTime = 30;
      isOtpSent = true;
    });
    _timer?.cancel(); // Cancel previous timer if any
    _timer = Timer.periodic(const Duration(seconds: 1), (timer) {
      setState(() {
        if (remainingTime > 0) {
          remainingTime--;
        } else {
          isOtpSent = false;
          _timer?.cancel();
        }
      });
    });
  }

  @override
  void dispose() {
    _timer?.cancel();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return CommonFrontFormWidget(
      isAppBar: false,
      formKey: _formKey,
      isLoading: isLoading,
      formFields: [
        CustomTextField(
          controller: usernameController,
          inputType: TextInputType.text,
       labelText: 'mobile_number'.tr,
validator: (value) {
  if (value == null || value.isEmpty) {
    return 'please_enter_mobile'.tr;
  }
  if (value.length != 10) {
    return 'valid_mobile'.tr;
  }
            // if (!ConstantVariables.emailRegExp.hasMatch(value) &&
            // !ConstantVariables.mobileRegExp.hasMatch(value)) {
            //   return 'Please enter a valid email or mobile number';
            // }
            return null;
          },
        ),
         SizedBox(height: 20),
        Container(
          width: double.infinity,
          child: CommonButton(
            onPressed: isOtpSent
                ? null // Disable button if OTP is already sent
                : () async {
              if (_formKey.currentState?.validate() == true) {
                setState(() {
                  isLoading = true;
                });

                final result = await authNotifier.login(username: usernameController.text,password: '', type: 'generateotp');
                if (result == true) {
                  ToastificationService.showToast(
                    description: 'otp_sent_success'.tr,
                    type: ToastType.success,
                  );
                  Navigator.push(
                    context,
                    MaterialPageRoute(
                      builder: (context) => OtpEntryPage(username: usernameController.text),
                    ),
                  );

                  startTimer();
                } else {
                  ToastificationService.showToast(
                    description: 'otp_send_failed'.tr,
                    type: ToastType.warning,
                  );
                }

                setState(() {
                  isLoading = false;
                });
              }
            },
text: isOtpSent ? '${'resend_otp'.tr} $remainingTime s' : 'generate_otp'.tr,
          ),
        ),
        const SizedBox(height: 20),
      ],
title: 'sign_in_otp_title'.tr,
    );
  }
}




class OtpEntryPage extends StatefulWidget {
  final String username;

  const OtpEntryPage({super.key, required this.username});

  @override
  State<OtpEntryPage> createState() => _OtpEntryPageState();
}

class _OtpEntryPageState extends State<OtpEntryPage> {
  final List<TextEditingController> _controllers = List.generate(
      4, (index) => TextEditingController()); // Create controllers for each box
  final _formKey = GlobalKey<FormState>();
  bool isLoading = false;
  final AuthNotifier authNotifier = AuthNotifier();
 Future <void> onOtpComplete(String otp) async{
   setState(() {
     isLoading =true;
   });
  final verifyOTPRes= await  authNotifier.login(username: widget.username, password: otp, type: "verifyotp");
  if(verifyOTPRes==true) {
      Navigator.pushNamedAndRemoveUntil(
        context,
        '${Approutes.home}',
        (Route<dynamic> route) => false,
      );
    }
    // Handle OTP submission
    if (kDebugMode) {
      print("OTP entered: $otp");
    }
    // Navigate to the next screen or perform verification here
   setState(() {
     isLoading =false;
   });
  }

  @override
  void dispose() {
    for (var controller in _controllers) {
      controller.dispose();
    }
    super.dispose();
  }
  @override
  Widget build(BuildContext context) {
    return   CommonFrontFormWidget(
      isAppBar: false,
      formKey: _formKey,
      isLoading: isLoading,
      formFields: [
               Text(
                'enter_otp'.tr,

                textAlign: TextAlign.center,
                style: TextStyle(fontSize: 18,color: AppColors.primaryDarkColor),
              ),
              const SizedBox(height: 20),
              Row(
                mainAxisAlignment: MainAxisAlignment.spaceBetween,
                children: List.generate(4, (index) {
                  return SizedBox(
                    width: 50,
                    child: TextFormField(
                      controller: _controllers[index],
                      textAlign: TextAlign.center,
                      keyboardType: TextInputType.number,
                      maxLength: 1,
                      style: const TextStyle(fontSize: 24),
                      decoration: InputDecoration(
                        counterText: '', // Remove counter
                        border: OutlineInputBorder(
                          borderRadius: BorderRadius.circular(8),
                        ),
                      ),
                      onChanged: (value) {
                        if (value.isNotEmpty && index < 3) {
                          FocusScope.of(context).nextFocus();
                        } else if (value.isEmpty && index > 0) {
                          FocusScope.of(context).previousFocus();
                        }
                        if (index == 3 && value.isNotEmpty) {
                          String otp = _controllers.map((c) => c.text).join();
                          if (otp.length == 4) {
                            onOtpComplete(otp);
                          }
                        }
                      },
                      validator: (value) {
                        if (value == null || value.isEmpty) {
                          return '';
                        }
                        return null;
                      },
                    ),
                  );
                }),
              ),
              const SizedBox(height: 30),
              SizedBox(
                width: double.infinity,
                child: CommonButton(
                  onPressed:_formKey.currentState?.validate() == false ? null : () async{
                    if (_formKey.currentState?.validate() == true) {
                      String otp = _controllers.map((c) => c.text).join();
                      onOtpComplete(otp);
                    }

                  },
text: 'verify_otp'.tr,
                ),
              ),
            ],title: 'otp_title'.tr,
          );
  }
}






class WelcomeScreenUI extends StatefulWidget {
  const WelcomeScreenUI({super.key});

  @override
  State<WelcomeScreenUI> createState() => _WelcomeScreenUIState();
}

class _WelcomeScreenUIState extends State<WelcomeScreenUI>
    with SingleTickerProviderStateMixin {
  late AnimationController _controller;
  late Animation<double> _animation;
  bool _isHovered = false;

  // PageController for tracking PageView
  late PageController _pageController;
  int _currentPageIndex = 0;

  @override
  void initState() {
    super.initState();
    _controller = AnimationController(
      vsync: this,
      duration: const Duration(seconds: 2),
    )..repeat(reverse: true);
    _animation = Tween<double>(begin: -5, end: 5).animate(
      CurvedAnimation(parent: _controller, curve: Curves.easeInOut),
    );

    // Initialize PageController
    _pageController = PageController(initialPage: 0);
    _pageController.addListener(() {
      setState(() {
        _currentPageIndex = _pageController.page?.round() ?? 0;
      });
    });
  }

  @override
  void dispose() {
    _controller.dispose();
    _pageController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: Colors.white,
      body: SafeArea(
        child: SingleChildScrollView(
          padding: const EdgeInsets.all(24),
          child: Column(
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              // Logo and Welcome with Animation
              _buildAnimatedWelcomeHeader(),
              const SizedBox(height: 40),

              // Support Section with Enhanced Cards
              _buildSupportSection(),
              const SizedBox(height: 40),

              // POS Features Preview with Dot Indicators
              _buildPOSFeaturesPreview(),

              // Renewal Plan Container (Added at the End)
              _buildRenewalPlanContainer(),
            ],
          ),
        ),
      ),
    );
  }

  Widget _buildAnimatedWelcomeHeader() {
    return Column(
      children: [
        // Logo with subtle animation
        AnimatedBuilder(
          animation: _animation,
          builder: (context, child) {
            return Transform.translate(
              offset: Offset(0, _animation.value),
              // Uncomment and replace with your logo image path
              // child: Image.asset(
              //   'assets/welcome.png',
              //   height: 120,
              //   width: 120,
              // ),
            );
          },
        ),
        const SizedBox(height: 20),
        // Welcome text with fade-in animation
        AnimatedOpacity(
          opacity: 1.0,
          duration: const Duration(seconds: 1),
          child: Column(
            children: [
              Text(
                'hi_nandha'.tr,

                style: TextStyle(
                  fontSize: 28,
                  fontWeight: FontWeight.w300,
                  color: Colors.blue.shade800,
                ),
              ),
              Text(
                'welcome_pos'.tr,
                style: TextStyle(
                  fontSize: 32,
                  fontWeight: FontWeight.bold,
                  color: Colors.blue.shade900,
                ),
              ),
            ],
          ),
        ),
      ],
    );
  }

  Widget _buildSupportSection() {
    return Container(
      padding: const EdgeInsets.all(20),
      decoration: BoxDecoration(
        gradient: LinearGradient(
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
          colors: [Colors.blue.shade50, Colors.blue.shade100],
        ),
        borderRadius: BorderRadius.circular(16),
        boxShadow: [
          BoxShadow(
            color: Colors.black.withOpacity(0.1),
            blurRadius: 10,
            spreadRadius: 2,
          ),
        ],
      ),
      child: Column(
        children: [
          // Section Header with Icon
          Row(
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              Icon(Icons.support_agent, color: Colors.blue.shade800, size: 28),
              const SizedBox(width: 10),
              Text(
                'support_contacts'.tr,
                style: TextStyle(
                  fontSize: 22,
                  fontWeight: FontWeight.bold,
                  color: Colors.blue.shade800,
                ),
              ),
            ],
          ),
          const SizedBox(height: 20),
          // Enhanced Contact Cards
          _buildContactCard(
            icon: Icons.phone,
            title: 'primary_support'.tr,
            number: "+91 9360601962",
            color: Colors.green,
          ),
          const SizedBox(height: 15),
          _buildContactCard(
            icon: Icons.phone,
            title: 'secondary_support'.tr,
            number: "+91 9360601962",
            color: Colors.green,
          ),
          const SizedBox(height: 15),
          _buildContactCard(
            icon: Icons.email,
            title: 'email_support'.tr,
            number: "support@easysale.com",
            color: Colors.blue,
          ),
        ],
      ),
    );
  }

  Widget _buildContactCard({
    required IconData icon,
    required String title,
    required String number,
    required Color color,
  }) {
    return MouseRegion(
      onEnter: (_) => setState(() => _isHovered = true),
      onExit: (_) => setState(() => _isHovered = false),
      child: AnimatedContainer(
        duration: const Duration(milliseconds: 300),
        transform: Matrix4.translationValues(0, _isHovered ? -5 : 0, 0),
        child: Card(
          elevation: _isHovered ? 6 : 3,
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(12),
          ),
          child: InkWell(
            borderRadius: BorderRadius.circular(12),
            onTap: () async {
              if (icon == Icons.phone) {
                final Uri phoneUri = Uri.parse("tel:$number");
                await launchUrl(phoneUri);
              } else if (icon == Icons.email) {
                final Uri emailUri = Uri.parse("mailto:$number");
                await launchUrl(emailUri);
              }
            },
            child: Padding(
              padding: const EdgeInsets.all(16.0),
              child: Row(
                children: [
                  Container(
                    padding: const EdgeInsets.all(10),
                    decoration: BoxDecoration(
                      color: color.withOpacity(0.1),
                      shape: BoxShape.circle,
                    ),
                    child: Icon(icon, color: color, size: 24),
                  ),
                  const SizedBox(width: 16),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          title,
                          style: const TextStyle(
                            fontWeight: FontWeight.bold,
                            fontSize: 16,
                          ),
                        ),
                        const SizedBox(height: 4),
                        Text(
                          number,
                          style: TextStyle(
                            fontSize: 15,
                            color: Colors.grey.shade700,
                          ),
                        ),
                      ],
                    ),
                  ),
                  Icon(Icons.chevron_right, color: Colors.grey.shade400),
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }

  Widget _buildPOSFeaturesPreview() {
    return Column(
      children: [
        Text(
          'key_features'.tr,
          style: TextStyle(
            fontSize: 24,
            fontWeight: FontWeight.bold,
            color: Colors.blue.shade800,
          ),
        ),
        const SizedBox(height: 20),
        SizedBox(
          height: 200,
          child: PageView(
            controller: _pageController,
            children: [
              _buildFeatureCard(
                icon: Icons.point_of_sale,
                title: 'easy_checkout'.tr,
                description: 'easy_checkout_desc'.tr,
              ),
              _buildFeatureCard(
                icon: Icons.inventory,
                title: 'inventory_mgmt'.tr,
                description: 'inventory_mgmt_desc'.tr,
              ),
              _buildFeatureCard(
                icon: Icons.analytics,
                title: 'sales_reports'.tr,
                description: 'sales_reports_desc'.tr,
              ),
            ],
          ),
        ),
        const SizedBox(height: 10),
        // Dot Indicators
        Row(
          mainAxisAlignment: MainAxisAlignment.center,
          children: List.generate(
            3, // Number of pages in PageView
                (index) => Padding(
              padding: const EdgeInsets.symmetric(horizontal: 4),
              child: CircleAvatar(
                radius: 4,
                backgroundColor: _currentPageIndex == index
                    ? Colors.blue.shade800
                    : Colors.grey.shade300,
              ),
            ),
          ),
        ),
      ],
    );
  }

  Widget _buildFeatureCard({
    required IconData icon,
    required String title,
    required String description,
  }) {
    return Card(
      elevation: 4,
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(16),
      ),
      child: Padding(
        padding: const EdgeInsets.all(20.0),
        child: Column(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            Icon(icon, size: 50, color: Colors.blue.shade800),
            const SizedBox(height: 16),
            Text(
              title,
              style: TextStyle(
                fontSize: 20,
                fontWeight: FontWeight.bold,
                color: Colors.blue.shade800,
              ),
            ),
            const SizedBox(height: 8),
            Text(
              description,
              style: TextStyle(
                fontSize: 16,
                color: Colors.black,
                fontWeight: FontWeight.bold,
              ),
              textAlign: TextAlign.center,
            ),
          ],
        ),
      ),
    );
  }

  // Renewal Plan Container (Newly Added)
  Widget _buildRenewalPlanContainer() {
    return Container(
      margin: const EdgeInsets.symmetric(vertical: 24),
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: Colors.orange.shade50,
        borderRadius: BorderRadius.circular(12),
        border: Border.all(color: Colors.orange.shade300, width: 1),
        boxShadow: [
          BoxShadow(
            color: Colors.black.withOpacity(0.05),
            blurRadius: 8,
            spreadRadius: 2,
          ),
        ],
      ),
      child: Row(
        mainAxisAlignment: MainAxisAlignment.spaceBetween,
        children: [
          Flexible(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  'renew_plan'.tr,
                  style: TextStyle(
                    fontSize: 18,
                    fontWeight: FontWeight.bold,
                    color: Colors.orange.shade800,
                  ),
                ),
                const SizedBox(height: 8),
                Text(
                  'renew_desc'.tr,
                  style: TextStyle(
                    fontSize: 14,
                    color: Colors.grey.shade700,
                  ),
                ),
              ],
            ),
          ),
          const SizedBox(width: 16),
          ElevatedButton(
            onPressed: () {
              // Placeholder for renewal action
            },
            style: ElevatedButton.styleFrom(
              backgroundColor: Colors.orange.shade800,
              padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 8),
              shape: RoundedRectangleBorder(
                borderRadius: BorderRadius.circular(8),
              ),
            ),
            child: Text(
              'renew_now'.tr,
              style: TextStyle(fontSize: 14, fontWeight: FontWeight.bold, color: Colors.white),
            ),
          ),
        ],
      ),
    );
  }
}