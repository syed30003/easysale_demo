import 'dart:async';
import 'dart:io';
import 'dart:ui';
import 'package:in_app_update/in_app_update.dart';
import 'package:pos/DataStruncture/LoginData.dart';
import 'package:pos/Services/storageService.dart';
import 'package:pos/config/Approutes.dart';
import 'package:pos/config/AssetsPath.dart';
import 'package:pos/screens/CategoryScreen.dart';
import 'package:pos/screens/SignInScreen.dart';
import 'package:pos/screens/customer_screen.dart';
import 'package:pos/screens/homeScreen.dart';
import 'package:pos/screens/item_Screen.dart';
import 'package:pos/screens/price_master.dart';
import 'package:pos/screens/taxSettingScreen.dart';
import 'package:pos/widgets/buttonsWidget.dart';
import 'package:flutter/material.dart';
import 'package:toastification/toastification.dart';
import 'package:google_fonts/google_fonts.dart';
import 'Providers/HomeProvider.dart';
import 'Services/apiService.dart';
import 'config/AppColors.dart';
import 'config/app_provider.dart';
import 'package:connectivity_plus/connectivity_plus.dart';
import 'package:provider/provider.dart';
import 'package:firebase_core/firebase_core.dart';
import 'firebase_options.dart';
import 'package:permission_handler/permission_handler.dart';
import 'package:animated_text_kit/animated_text_kit.dart';
import 'package:hive_flutter/hive_flutter.dart';
import 'package:provider/provider.dart';
import 'package:pos/config/language_provider.dart';

final GlobalKey<NavigatorState> navigatorKey = GlobalKey<NavigatorState>();

void main() async {
  WidgetsFlutterBinding.ensureInitialized();
  FlutterError.onError = (FlutterErrorDetails details) {
    FlutterError.presentError(details);
    debugPrint('Flutter startup error: ${details.exceptionAsString()}');
    debugPrintStack(stackTrace: details.stack);
  };
  PlatformDispatcher.instance.onError = (Object error, StackTrace stack) {
    debugPrint('Platform startup error: $error');
    debugPrintStack(stackTrace: stack);
    return false;
  };
  GoogleFonts.config.allowRuntimeFetching = true;
  try {
    await Firebase.initializeApp(
      options: DefaultFirebaseOptions.currentPlatform,
    ); // 🔴 REQUIRED
    await Hive.initFlutter();

    await SessionStorageService.init();
    // Initialize the single ApiService instance
    await ApiService().initServices();

    if (!Hive.isBoxOpen('settingsBox')) {
      await Hive.openBox('settingsBox');
    }
    if (!Hive.isBoxOpen('printer_settings')) {
      await Hive.openBox('printer_settings');
    }

    // Start listening for connectivity changes
    await listenForConnectivityChanges();

    runApp(AppProviders(child: const MyApp()));
  } catch (error, stackTrace) {
    debugPrint('App initialization failed: $error');
    debugPrintStack(stackTrace: stackTrace);
    runApp(
      MaterialApp(
        debugShowCheckedModeBanner: false,
        home: Scaffold(
          backgroundColor: Colors.white,
          body: Padding(
            padding: const EdgeInsets.all(24),
            child: Center(
              child: Column(
                mainAxisSize: MainAxisSize.min,
                children: [
                  const Icon(Icons.error_outline, color: Colors.red, size: 56),
                  const SizedBox(height: 16),
                  const Text(
                    'Startup failed',
                    textAlign: TextAlign.center,
                    style: TextStyle(fontSize: 24, fontWeight: FontWeight.w700),
                  ),
                  const SizedBox(height: 12),
                  Text(
                    '$error',
                    textAlign: TextAlign.center,
                    style: const TextStyle(color: Colors.black87),
                  ),
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }
}

Future<void> listenForConnectivityChanges() async {
  Connectivity()
      .onConnectivityChanged
      .listen((List<ConnectivityResult> result) async {
    if (!result.contains(ConnectivityResult.none)) {
      // Access the single instance of ApiService
      await ApiService().syncOfflineRequests();
    }
  });
}

Future<void> requestNotificationPermission() async {
  // Ask notification permission (for Android 13+ and iOS)
  if (await Permission.notification.isDenied) {
    await Permission.notification.request();
  }
}

class MyApp extends StatefulWidget {
  const MyApp({super.key});
  @override
  State<MyApp> createState() => _MyAppState();
}

class _MyAppState extends State<MyApp> {
  @override
  Widget activeScreen = WelcomeScreen();

 // main.dart — _MyAppState
@override
void initState() {
  super.initState();
  WidgetsBinding.instance.addPostFrameCallback((_) {
    Provider.of<LanguageProvider>(context, listen: false).loadSavedLanguage(); // ← ADD
    checkForUpdate();
    checkSession();
    loadInit();
  });
}

  Future<void> checkForUpdate() async {
    if (Platform.isAndroid) {
      try {
        final AppUpdateInfo info = await InAppUpdate.checkForUpdate();
        if (info.updateAvailability == UpdateAvailability.updateAvailable) {
          // performImmediateUpdate blocks the UI until the update is complete
          await InAppUpdate.performImmediateUpdate();
        }
      } catch (e) {
        print("Error checking for update: $e");
      }
    }
  }

  Future<void> checkSession() async {
    await requestNotificationPermission();
    UserModel? userData = await SessionStorageService.getUserInfo();
    CompanyUserModel? companyData =
        await SessionStorageService.getCompanyUserInfo();
    if (userData == null
        // || userData.sessionKey == null
        ) {
      setState(() {
        activeScreen = WelcomeScreen();
      });
    } else {
      setState(() {
        activeScreen = HomePage();
      });
      updateFCMTOKEN();
      final TaxNotifier taxNotifier =
          Provider.of<TaxNotifier>(context, listen: false);
      final ItemNotifier itemNotifier =
          Provider.of<ItemNotifier>(context, listen: false);

      await taxNotifier.loadTaxMaster();
      await itemNotifier.loadStockUnitList();
    }
  }

  Future<void> loadInit() async {
    HomeNotifier homenotifier =
        Provider.of<HomeNotifier>(context, listen: false);
    UserModel? userData = await SessionStorageService.getUserInfo();
    if (userData != null) {
      if (homenotifier.isInitialized == true) {
        unawaited(Future(() async {
          final categorynotifier =
              Provider.of<CategoryNotifier>(context, listen: false);
          final HomeNotifier homenotifier =
              Provider.of<HomeNotifier>(context, listen: false);
          final CustomerNotifier customernotifier =
              Provider.of<CustomerNotifier>(context, listen: false);
          final PriceMasterNotifier priceMasterNotifier =
              Provider.of<PriceMasterNotifier>(context, listen: false);
          final UserModel? userData = await SessionStorageService.getUserInfo();
          if (userData != null) {
            await customernotifier.loadCustomers();
            await categorynotifier.loadCategories();
            await priceMasterNotifier.loadPriceMaster();
            await homenotifier.isFavouriteItems(userData.branchId);

            // Pricing combos — parallel
            await Future.wait([
              for (var pricingItem in priceMasterNotifier.priceMasterList) ...[
                homenotifier.loadInventoryListBasedOnCategoryForCatche(
                    null, pricingItem['price_master_id'], 'yes'),
                homenotifier.loadInventoryListBasedOnCategoryForCatche(
                    null, pricingItem['price_master_id'], 'no'),
                homenotifier.loadInventoryListBasedOnCategoryForCatche(
                    null, null, 'no'),
                homenotifier.loadInventoryListBasedOnCategoryForCatche(
                    null, null, 'yes'),
              ]
            ]);

            // Categories — parallel
            await Future.wait([
              for (var item in categorynotifier.categories) ...[
                homenotifier.loadInventoryListBasedOnCategoryForCatche(
                    item['category_id'], null, null),
                for (var pricingItem in priceMasterNotifier.priceMasterList)
                  homenotifier.loadInventoryListBasedOnCategoryForCatche(
                      item['category_id'],
                      pricingItem['price_master_id'],
                      null),
              ]
            ]);
          }
          setState(() {
            homenotifier.isInitialized = false;
          });
        }));
      }
    }
  }

  Widget build(BuildContext context) {
// AFTER — இப்படி மாத்தணும்
    return ToastificationWrapper(child: Consumer<LanguageProvider>(
      builder: (context, langProvider, child) {
        return MaterialApp(
          title: 'POS-Easy Sale',
          locale: langProvider.locale, // ← இந்த line மட்டும் புதுசு
          theme: ThemeData(
            fontFamily: 'Nunito',
            colorScheme:
                ColorScheme.fromSeed(seedColor: AppColors.primaryDarkColor),
            useMaterial3: true,
          ),
          home: activeScreen,
          routes: Approutes.routes,
          navigatorKey: navigatorKey,
          debugShowCheckedModeBanner: false,
        );
      },
    ));
  }
}

class MyHomePage extends StatefulWidget {
  const MyHomePage({super.key, required this.title});

  final String title;

  @override
  State<MyHomePage> createState() => _MyHomePageState();
}

class _MyHomePageState extends State<MyHomePage> {
  int _counter = 0;

  void _incrementCounter() {
    setState(() {
      // This call to setState tells the Flutter framework that something has

      _counter++;
    });
  }

  @override
  Widget build(BuildContext context) {
    // This method is rerun every time setState is called, for instance as done
    // by the _incrementCounter method above.
    //
    // The Flutter framework has been optimized to make rerunning build methods
    // fast, so that you can just rebuild anything that needs updating rather
    // than having to individually change instances of widgets.
    return Scaffold(
      appBar: AppBar(
        // TRY THIS: Try changing the color here to a specific color (to
        // Colors.amber, perhaps?) and trigger a hot reload to see the AppBar
        // change color while the other colors stay the same.
        backgroundColor: Theme.of(context).colorScheme.inversePrimary,
        // Here we take the value from the MyHomePage object that was created by
        // the App.build method, and use it to set our appbar title.
        title: Text(widget.title),
      ),
      body: Center(
        // Center is a layout widget. It takes a single child and positions it
        // in the middle of the parent.
        child: Column(
          // Column is also a layout widget. It takes a list of children and
          // arranges them vertically. By default, it sizes itself to fit its
          // children horizontally, and tries to be as tall as its parent.
          //
          // Column has various properties to control how it sizes itself and
          // how it positions its children. Here we use mainAxisAlignment to
          // center the children vertically; the main axis here is the vertical
          // axis because Columns are vertical (the cross axis would be
          // horizontal).
          //
          // TRY THIS: Invoke "debug painting" (choose the "Toggle Debug Paint"
          // action in the IDE, or press "p" in the console), to see the
          // wireframe for each widget.
          mainAxisAlignment: MainAxisAlignment.center,
          children: <Widget>[
            CommonButton(
                text: 'Logout'.tr,
                onPressed: () async {
                  await SessionStorageService.clear();
                  // Navigator.pushAndRemoveUntil(context, Approutes.forgotPassword);
                  Navigator.pushNamedAndRemoveUntil(
                    context,
                    '${Approutes.sigIn}',
                    (Route<dynamic> route) => false,
                  );
                }),
            const Text(
              'You have pushed the button this many times:',
            ),
            Text(
              '$_counter',
              style: Theme.of(context).textTheme.headlineMedium,
            ),
          ],
        ),
      ),
      floatingActionButton: FloatingActionButton(
        onPressed: _incrementCounter,
        tooltip: 'Increment',
        child: const Icon(Icons.add),
      ), // This trailing comma makes auto-formatting nicer for build methods.
    );
  }
}

class WelcomeScreen extends StatefulWidget {
  const WelcomeScreen({Key? key}) : super(key: key);

  @override
  _WelcomeScreenState createState() => _WelcomeScreenState();
}

class _WelcomeScreenState extends State<WelcomeScreen>
    with TickerProviderStateMixin {
  late AnimationController _mainController;
  late Animation<double> _imageAnimation;
  late Animation<double> _textAnimation;
  late Animation<double> _buttonAnimation;
  late Animation<double> _subtitleAnimation;

  @override
  void initState() {
    super.initState();
    _mainController = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 2500),
    );

    // Define staggered animations
    _imageAnimation = Tween<double>(begin: 0.0, end: 1.0).animate(
      CurvedAnimation(
        parent: _mainController,
        curve: const Interval(0.0, 0.7, curve: Curves.easeOut),
      ),
    );

    _textAnimation = Tween<double>(begin: 0.0, end: 1.0).animate(
      CurvedAnimation(
        parent: _mainController,
        curve: const Interval(0.5, 1.0, curve: Curves.easeOut),
      ),
    );

    _subtitleAnimation = Tween<double>(begin: 0.0, end: 1.0).animate(
      CurvedAnimation(
        parent: _mainController,
        curve: const Interval(0.6, 1.0, curve: Curves.easeOut),
      ),
    );

    _buttonAnimation = Tween<double>(begin: 0.0, end: 1.0).animate(
      CurvedAnimation(
        parent: _mainController,
        curve: const Interval(0.7, 1.0, curve: Curves.elasticOut),
      ),
    );

    _mainController.forward();
  }

  @override
  void dispose() {
    _mainController.dispose();
    super.dispose();
  }

@override
Widget build(BuildContext context) {
  final langProvider = context.watch<LanguageProvider>(); // ← இந்த line மட்டும் add பண்ணு
  return Scaffold(
    body: Stack(
        children: [
          // Background Gradient
          Container(
            decoration: const BoxDecoration(
              gradient: LinearGradient(
                colors: [Color(0xFFE3F2FD), Color(0xFFBBDEFB)],
                begin: Alignment.topCenter,
                end: Alignment.bottomCenter,
              ),
            ),
          ),
          // Wavy Bottom Clip
          ClipPath(
            clipper: WaveClipper(),
            child: Container(
              color: Colors.white.withOpacity(0.8),
              height: 250,
            ),
          ),

          // Language Selector — Top Right
          SafeArea(
            child: Align(
              alignment: Alignment.topRight,
              child: Padding(
                padding: const EdgeInsets.only(top: 12, right: 16),
                child: Consumer<LanguageProvider>(
                  builder: (context, langProvider, _) {
                    return Container(
                      padding: const EdgeInsets.symmetric(
                          horizontal: 12, vertical: 6),
                      decoration: BoxDecoration(
                        color: Colors.white.withOpacity(0.8),
                        borderRadius: BorderRadius.circular(20),
                        border: Border.all(
                            color: AppColors.primaryDarkColor.withOpacity(0.3)),
                      ),
                      child: DropdownButtonHideUnderline(
                        child: DropdownButton<String>(
                          value: langProvider.locale.languageCode == 'ta'
                              ? 'ta'
                              : 'en',
                          icon: const Icon(Icons.language,
                              size: 18, color: AppColors.primaryDarkColor),
                          isDense: true,
                          items: const [
                            DropdownMenuItem(
                                value: 'en',
                                child: Text('English',
                                    style: TextStyle(fontSize: 13))),
                            DropdownMenuItem(
                                value: 'ta',
                                child: Text('தமிழ்',
                                    style: TextStyle(fontSize: 13))),
                          ],
                          onChanged: (val) {
                            if (val == 'ta') {
                              context
                                  .read<LanguageProvider>()
                                  .changeLanguage('ta', 'IN');
                            } else {
                              context
                                  .read<LanguageProvider>()
                                  .changeLanguage('en', 'US');
                            }
                          },
                        ),
                      ),
                    );
                  },
                ),
              ),
            ),
          ),
          SafeArea(
            child: Padding(
              padding: const EdgeInsets.all(24.0),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  const Spacer(flex: 1),
                  FadeTransition(
                    opacity: _textAnimation,
                    child: ScaleTransition(
                      scale: _textAnimation,
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
AnimatedTextKit(
  key: ValueKey(langProvider.locale.languageCode + 'welcome'), // ← ADD
  animatedTexts: [
    TypewriterAnimatedText(
      langProvider.tr('welcome_to'),                                textStyle: const TextStyle(
                                  fontFamily: 'Montserrat',
                                  fontSize: 28,
                                  fontWeight: FontWeight.bold,
                                  color: AppColors.primaryDarkColor,
                                ),
                                speed: const Duration(milliseconds: 60),
                              ),
                            ],
                            isRepeatingAnimation: false,
                            displayFullTextOnTap: true,
                          ),
                          const SizedBox(height: 4),
AnimatedTextKit(
  key: ValueKey(langProvider.locale.languageCode + 'easysale'), // ← ADD
  animatedTexts: [
    TypewriterAnimatedText(
      langProvider.tr('easy_sale'),                                textStyle: const TextStyle(
                                  fontFamily: 'Montserrat',
                                  fontSize: 32,
                                  fontWeight: FontWeight.w900,
                                  color: AppColors.primaryDarkColor,
                                ),
                                speed: const Duration(milliseconds: 60),
                              ),
                            ],
                            isRepeatingAnimation: false,
                            displayFullTextOnTap: true,
                          ),
                        ],
                      ),
                    ),
                  ),
                  const SizedBox(height: 8.0),
                  // Subtitle with Fade and Scale
                  FadeTransition(
                    opacity: _subtitleAnimation,
                    child: ScaleTransition(
                      scale: _subtitleAnimation,
                      child: Text(
                        'tagline'.tr,
                        style: TextStyle(
                          fontSize: 18,
                          fontWeight: FontWeight.w500,
                          color: Color(0xFF005599),
                        ),
                      ),
                    ),
                  ),
                  const SizedBox(height: 32.0),
                  // Animated Image (Parallax and Scale)
                  ScaleTransition(
                    scale: _imageAnimation,
                    child: FadeTransition(
                      opacity: _imageAnimation,
                      child: AnimatedBuilder(
                        animation: _mainController,
                        builder: (context, child) {
                          return Transform.translate(
                            offset: Offset(0, 50 * (1 - _imageAnimation.value)),
                            child: Image.asset(
                              '${ImagesPath.welcome_1}',
                              fit: BoxFit.contain,
                              height: MediaQuery.of(context).size.height * 0.4,
                            ),
                          );
                        },
                      ),
                    ),
                  ),

                  const Spacer(flex: 1),

                  // Animated Text with combined style

                  // Description Text
                  FadeTransition(
                    opacity: _subtitleAnimation,
                    child:  Text(
                   'subtitle'.tr,
                      textAlign: TextAlign.center,
                      style: TextStyle(
                        fontSize: 16,
                        color: Color(0xFF005599),
                      ),
                    ),
                  ),
                  const Spacer(flex: 1),
                  // Enhanced Button with Hero and Animated Scale
                  FadeTransition(
                    opacity: _buttonAnimation,
                    child: ScaleTransition(
                      scale: _buttonAnimation,
                      child: Hero(
                        tag: 'lets-begin-button',
                        child: Container(
                          height: 60,
                          decoration: BoxDecoration(
                            borderRadius: BorderRadius.circular(30),
                            gradient: const LinearGradient(
                              colors: [
                                AppColors.primaryDarkColor,
                                // Color(0xFF003366),
                                Color(0xFF005599),
                              ],
                              begin: Alignment.centerLeft,
                              end: Alignment.centerRight,
                            ),
                            boxShadow: [
                              BoxShadow(
                                color: Colors.blue.withOpacity(0.3),
                                blurRadius: 15,
                                offset: const Offset(0, 8),
                              ),
                            ],
                          ),
                          child: Material(
                            color: Colors.transparent,
                            child: InkWell(
                              onTap: () {
                                Navigator.push(
                                    context,
                                    MaterialPageRoute(
                                        builder: (context) => SignInPage()));
                                // Add navigation logic
                              },
                              borderRadius: BorderRadius.circular(30),
                              child: Row(
                                mainAxisAlignment: MainAxisAlignment.center,
                                children: [
AnimatedTextKit(
  key: ValueKey(langProvider.locale.languageCode + 'welcome'), // ← ADD
  animatedTexts: [
    TypewriterAnimatedText(
      langProvider.tr('lets_begin'),                                        textStyle: const TextStyle(
                                          fontFamily: 'Montserrat',
                                          fontSize: 18,
                                          fontWeight: FontWeight.w900,
                                          color: Colors.white,
                                        ),
                                        speed: const Duration(milliseconds: 60),
                                      ),
                                    ],
                                    // isRepeatingAnimation: false,
                                    // displayFullTextOnTap: true,
                                  ),
                                  // Text(
                                  //   "Let's Begin",
                                  //   style: TextStyle(
                                  //     color: Colors.white,
                                  //     fontSize: 18,
                                  //     fontWeight: FontWeight.w600,
                                  //   ),
                                  // ),
                                  const SizedBox(width: 8),
                                  const Icon(Icons.arrow_forward_rounded,
                                      color: Colors.white),
                                ],
                              ),
                            ),
                          ),
                        ),
                      ),
                    ),
                  ),
                ],
              ),
            ),
          ),
        ],
      ),
    );
  }
}

// Custom Wave Clipper
class WaveClipper extends CustomClipper<Path> {
  @override
  Path getClip(Size size) {
    final path = Path();
    path.lineTo(0, size.height * 0.7);
    var firstControlPoint = Offset(size.width * 0.25, size.height * 0.9);
    var firstEndPoint = Offset(size.width * 0.5, size.height * 0.7);
    path.quadraticBezierTo(firstControlPoint.dx, firstControlPoint.dy,
        firstEndPoint.dx, firstEndPoint.dy);

    var secondControlPoint = Offset(size.width * 0.75, size.height * 0.5);
    var secondEndPoint = Offset(size.width, size.height * 0.7);
    path.quadraticBezierTo(secondControlPoint.dx, secondControlPoint.dy,
        secondEndPoint.dx, secondEndPoint.dy);

    path.lineTo(size.width, size.height);
    path.lineTo(size.width, 0);
    path.close();
    return path;
  }

  @override
  bool shouldReclip(covariant CustomClipper<Path> oldClipper) {
    return false;
  }
}