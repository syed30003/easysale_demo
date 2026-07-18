import 'package:flutter/material.dart';
import 'package:pos/config/AppColors.dart';
import 'package:pos/screens/price_master.dart';
import 'package:pos/screens/taxSettingScreen.dart';
import 'package:pos/widgets/CommonWidget.dart';
import 'package:pos/widgets/headerWidget.dart';
import '../DataStruncture/LoginData.dart';
import '../Providers/AuthProvider.dart';
import '../Providers/HomeProvider.dart';
import '../Services/storageService.dart';
import '../config/Approutes.dart';
import '../widgets/dialogWidget.dart';
import '../widgets/lebelWidget.dart';
import 'CategoryScreen.dart';
import 'package:provider/provider.dart';
import 'package:font_awesome_flutter/font_awesome_flutter.dart';
import 'customer_screen.dart';
import 'item_Screen.dart';
import 'package:restart_app/restart_app.dart';
import 'package:pos/config/language_provider.dart';


class MenuScreen extends StatefulWidget {
  @override
  _MenuScreenState createState() => _MenuScreenState();
}

class _MenuScreenState extends State<MenuScreen> {
  // int _currentDrawerIndex = -1; // Initialize with an invalid index - NOT USED
  // String loggedInUserRole = "Admin"; // Replace with dynamic role info (Admin or User) - NOT USED
  final ValueNotifier<UserModel?> _loggedInUserDataNotifier = ValueNotifier(null);

  void initState() {
    super.initState();
    getLoggedInData();
    loadInit();
  }

  Future<void> getLoggedInData() async {
    _loggedInUserDataNotifier.value = await SessionStorageService.getUserInfo();
  }

  Future<void> loadInit() async {
    HomeNotifier homenotifier = Provider.of<HomeNotifier>(context, listen: false);
    if(homenotifier.isInitialized==true) {
      final categorynotifier =
      Provider.of<CategoryNotifier>(context, listen: false);
      HomeNotifier homenotifier =
      Provider.of<HomeNotifier>(context, listen: false);
      CustomerNotifier customernotifier =
      Provider.of<CustomerNotifier>(context, listen: false);
      PriceMasterNotifier priceMasterNotifier =
      Provider.of<PriceMasterNotifier>(context, listen: false);
      // Load categories first




      final TaxNotifier taxNotifier =
      Provider.of<TaxNotifier>(context, listen: false);
      final ItemNotifier itemNotifier =
      Provider.of<ItemNotifier>(context, listen: false);
      UserModel? userData = await SessionStorageService.getUserInfo();
      if (userData != null) {
        await taxNotifier.loadTaxMaster();
        await itemNotifier.loadStockUnitList();
        await customernotifier.loadCustomers();
        await categorynotifier.loadCategories();
        await priceMasterNotifier.loadPriceMaster();
        await homenotifier.isFavouriteItems(userData.branchId);
        // Load inventory list for the selected category
        // await homenotifier.loadInventoryListBasedOnCategoryForCatche(
        //     homenotifier.selectedCategoryItems?['category_id'], null, null);
        // Load inventory for all categories using a loop

        for (var item in categorynotifier.categories) {
          // Make sure you await the async call inside the loop to ensure sequential loading
          await homenotifier.loadInventoryListBasedOnCategoryForCatche(
              item['category_id'], null, null);
          for (var pricingItem in priceMasterNotifier.priceMasterList) {
            await homenotifier.loadInventoryListBasedOnCategoryForCatche(
                item['category_id'], pricingItem['price_master_id'], null);
          }
        }
        for (var pricingItem in priceMasterNotifier.priceMasterList) {
          await homenotifier.loadInventoryListBasedOnCategoryForCatche(
              null, pricingItem['price_master_id'], 'yes');
          await homenotifier.loadInventoryListBasedOnCategoryForCatche(
              null, pricingItem['price_master_id'], 'no');
          await homenotifier.loadInventoryListBasedOnCategoryForCatche(
              null, null, 'no');
          await homenotifier.loadInventoryListBasedOnCategoryForCatche(
              null, null, 'yes');
        }
      }
      homenotifier.isInitialized = false; // Directly mutate, no need for setState
    }
    homenotifier.getUserBranchDetails();
    updateFCMTOKEN();
  }

  DateTime? _lastBackPressed; // To track the last time the back button was pressed

  @override
  Widget build(BuildContext context) {
    return WillPopScope(
        onWillPop: () async {
          if (_lastBackPressed == null || DateTime.now().difference(_lastBackPressed!) > const Duration(seconds: 2)) {
            _lastBackPressed = DateTime.now();
            ScaffoldMessenger.of(context).showSnackBar(
               SnackBar(
                content: Text('press_back_exit'.tr),
                duration: Duration(seconds: 2),
              ),
            );
            return false; // Prevent exiting
          }
          return true; // Allow exiting
        },
        child:
        PublicScaffold(
          appBar: const
          CustomAppBar(),
  body: ValueListenableBuilder<UserModel?>(
  valueListenable: _loggedInUserDataNotifier,
  builder: (context, loggedInUserData, _) {
    final menuItems = _buildMenuItems(loggedInUserData);
    // ADD THIS 👇
    final screenWidth = MediaQuery.of(context).size.width;
    final crossAxisCount = screenWidth > 600 ? 3 : 2;
    final aspectRatio = screenWidth > 600 ? 1.2 : 1.25;
    
    return GridView.builder(
      padding: const EdgeInsets.all(5.0),
      gridDelegate: SliverGridDelegateWithFixedCrossAxisCount(
        crossAxisCount: crossAxisCount,  // Tablet=3, Mobile=2
        crossAxisSpacing: 5.0,
        mainAxisSpacing: 5.0,
        childAspectRatio: aspectRatio,   // Tablet=1.2, Mobile=1.25
      ),
                itemCount: menuItems.length,
                itemBuilder: (context, index) {
                  final item = menuItems[index];
                  return MenuItemWidget(item: item, onTap: () => _handleDrawerTap(item['route'], item['isLogout'] ?? false, item['sub_menu'], item['title']));
                },
              );
            },
          ),
          isDrawerBar: false, // These properties are handled by PublicScaffold
          isBottomNavigationBar: true, // Assuming PublicScaffold handles this
          isOfflineScreen: true, // Assuming PublicScaffold handles this
        ));
  }
  List<Map<String, dynamic>> _buildMenuItems(UserModel? loggedInUserData) {
    List<Map<String, dynamic>> menuItems = [];

    // --- Admin Role (Retained from original code for completeness) ---
    if (loggedInUserData?.employeeRole == "Admin") {
      menuItems = [
        {
          'icon': FontAwesomeIcons.boxOpen,
          'title': 'product_management'.tr,
          'route': Approutes.itemScreen,
          "sub_menu": [
            MenuItem(menuName: 'categories'.tr, menuIcon: FontAwesomeIcons.layerGroup, routeName: Approutes.categoriesScreen),
            MenuItem(menuName: 'sub_categories'.tr, menuIcon: FontAwesomeIcons.layerGroup, routeName: Approutes.subCategoryScreen),

            MenuItem(menuName: 'items'.tr, menuIcon: FontAwesomeIcons.box, routeName: Approutes.itemScreen),
            MenuItem(
              menuName: 'favourite_items'.tr,
              menuIcon: FontAwesomeIcons.star,
              routeName: Approutes.favouriteItems,
            ),
          ],
        },
        {
          'icon': FontAwesomeIcons.warehouse,
          'title': 'Stock Management'.tr,
          'route': Approutes.itemScreen,
          "sub_menu": [
            MenuItem(menuName: 'inventory'.tr, menuIcon: FontAwesomeIcons.list, routeName: Approutes.inventoryManagement),
            MenuItem(menuName: 'initial_stock_entry'.tr, menuIcon: FontAwesomeIcons.plus, routeName: Approutes.inventoryScreen),
            MenuItem(menuName: 'stock_purchase'.tr, menuIcon: FontAwesomeIcons.plus, routeName: Approutes.stockPurchaseScreen),
            MenuItem(menuName: 'remove_stock'.tr, menuIcon: FontAwesomeIcons.sliders, routeName: Approutes.stock_adjustment),
            MenuItem(menuName: 'stock_transfer'.tr, menuIcon: FontAwesomeIcons.exchangeAlt, routeName: Approutes.stock_transfer),
            MenuItem(menuName: 'item_allocation'.tr, menuIcon: FontAwesomeIcons.plus, routeName: Approutes.itemAllocations),
          ],
        },
        {'icon': FontAwesomeIcons.wallet, 'title': 'Credit Management'.tr, 'route': Approutes.credit_management_screen},
        {
          'icon': FontAwesomeIcons.userTie,
          'title': 'Vendor Master'.tr,
          'route': Approutes.vendorMasterScreen,
        },
        {'icon': FontAwesomeIcons.users, 'title': 'Customers'.tr, 'route': Approutes.customer_screen},
        {'title': "Customer's Account".tr, 'icon': FontAwesomeIcons.userGroup, 'route': Approutes.customerPurchaseReportScreen},
        {'icon': FontAwesomeIcons.fileInvoice, 'title': 'Invoices'.tr, 'route': Approutes.invoices},
        {'icon': FontAwesomeIcons.moneyBill, 'title': 'Expenses'.tr, 'route': Approutes.createExpenses},
        {'icon': FontAwesomeIcons.moneyBillWave, 'title': 'Payment'.tr, 'route': Approutes.expense_payment},
        {
          'icon': FontAwesomeIcons.chartBar,
          'title': 'Reports'.tr,
          'route': Approutes.reports,
          "sub_menu": [
            MenuItem(menuName: 'sales_report'.tr, menuIcon: FontAwesomeIcons.listUl, routeName: Approutes.saleSummary),
            MenuItem(menuName: 'credit_transactions'.tr, menuIcon: Icons.account_balance_wallet, routeName: Approutes.creditTransactionReport),
            MenuItem(menuName: 'expenses_report'.tr, menuIcon: Icons.account_balance_outlined, routeName: Approutes.expenseReport),
            MenuItem(menuName: 'revenue'.tr, menuIcon: FontAwesomeIcons.moneyCheck, routeName: Approutes.revenueReport),
            MenuItem(menuName: 'inventory_report'.tr, menuIcon: FontAwesomeIcons.check, routeName: Approutes.getinventory),
            MenuItem(menuName: 'stock_status'.tr, menuIcon: Icons.warning, routeName: Approutes.stockStatusReport),
            MenuItem(menuName: 'tax_report'.tr, menuIcon: Icons.account_balance, routeName: Approutes.taxReport),
            MenuItem(
              menuName: "Stock Purchase Report".tr,
              menuIcon: Icons.shopping_cart_rounded, // Use an appropriate icon for stock purchase
              routeName: Approutes.stockPurchaseReport,
            ),
            MenuItem(menuName: "Stock Transfer Report".tr, menuIcon: Icons.move_to_inbox, routeName: Approutes.stockTransferReport),
            MenuItem(menuName: "Payment Report".tr, menuIcon: Icons.payment, routeName: Approutes.TotalpaymentReport,),
          ],
        },
        {'icon': FontAwesomeIcons.cogs, 'title': 'Settings'.tr, 'route': Approutes.settingScreen},
        {'icon': FontAwesomeIcons.signOutAlt, 'title': 'Logout'.tr, 'route': Approutes.sigIn, 'isLogout': true},
      ];
    }

    // --- Manager 1 Role (Replaces original 'Manager' and aligns with new list) ---
    if (loggedInUserData?.employeeRole == "Manager") { // Renamed from "Manager" to "Manager 1" for clarity
      menuItems = [
        // Stock Management

        {
          'icon': FontAwesomeIcons.warehouse,
          'title': 'Stock Management'.tr,
          'route': Approutes.itemScreen,
          "sub_menu": [
            MenuItem(menuName: 'inventory'.tr, menuIcon: FontAwesomeIcons.list, routeName: Approutes.inventoryManagement),
            MenuItem(menuName: 'initial_stock_entry'.tr, menuIcon: FontAwesomeIcons.plus, routeName: Approutes.inventoryScreen),
            MenuItem(menuName: 'stock_purchase'.tr, menuIcon: FontAwesomeIcons.plus, routeName: Approutes.stockPurchaseScreen),
            MenuItem(menuName: 'remove_stock'.tr, menuIcon: FontAwesomeIcons.sliders, routeName: Approutes.stock_adjustment),
            MenuItem(menuName: 'stock_transfer'.tr, menuIcon: FontAwesomeIcons.exchangeAlt, routeName: Approutes.stock_transfer),
            MenuItem(menuName: 'item_allocation'.tr, menuIcon: FontAwesomeIcons.plus, routeName: Approutes.itemAllocations),
          ],
        },
        // Vendor Master
        {
          'icon': FontAwesomeIcons.userTie,
          'title': 'Vendor Master'.tr,
          'route': Approutes.vendorMasterScreen,
        },
        {'icon': FontAwesomeIcons.wallet, 'title': 'Credit Management'.tr, 'route': Approutes.credit_management_screen},

        // Customers
        {'icon': FontAwesomeIcons.users, 'title': 'Customers'.tr, 'route': Approutes.customer_screen},
        // Customer Account
        {'title': "Customer's Account".tr, 'icon': FontAwesomeIcons.userGroup, 'route': Approutes.customerPurchaseReportScreen},
        // Expenses
        {'icon': FontAwesomeIcons.moneyBill, 'title': 'Expenses'.tr, 'route': Approutes.createExpenses},
        // Invoices
        {'icon': FontAwesomeIcons.fileInvoice, 'title': 'Invoices'.tr, 'route': Approutes.invoices},
        // Payment
        {'icon': FontAwesomeIcons.moneyBillWave, 'title': 'Payment'.tr, 'route': Approutes.expense_payment},
        // Report (with specified sub-menus)
        {
          'icon': FontAwesomeIcons.chartBar,
          'title': 'Reports'.tr,
          'route': Approutes.reports,
          "sub_menu": [
                        MenuItem(menuName: 'sales_report'.tr, menuIcon: FontAwesomeIcons.listUl, routeName: Approutes.saleSummary),

            // Credit Transactions
            MenuItem(menuName: 'credit_transactions'.tr, menuIcon: Icons.account_balance_wallet, routeName: Approutes.creditTransactionReport),
            // Expense Report
            MenuItem(menuName: 'expenses_report'.tr, menuIcon: Icons.account_balance_outlined, routeName: Approutes.expenseReport),
            // Item Report (Assuming this maps to Inventory Report/Stock Status)
            MenuItem(menuName: 'inventory_report'.tr, menuIcon: FontAwesomeIcons.check, routeName: Approutes.getinventory),
            MenuItem(menuName: 'stock_status'.tr, menuIcon: Icons.warning, routeName: Approutes.stockStatusReport),
            // Stock Transfer Report
            MenuItem(menuName: "Stock Transfer Report".tr, menuIcon: Icons.move_to_inbox, routeName: Approutes.stockTransferReport),
            // Payment Report
            MenuItem(menuName: "Payment Report".tr, menuIcon: Icons.payment, routeName: Approutes.TotalpaymentReport,),
            // Stock Purchase Report
            MenuItem(menuName: "Stock Purchase Report".tr, menuIcon: Icons.shopping_cart_rounded, routeName: Approutes.stockPurchaseReport),
          ],
        },
        // Settings (Covers Display, Printer, Scanner, Default Price Printing option)
        {'icon': FontAwesomeIcons.cogs, 'title': 'Settings'.tr, 'route': Approutes.settingScreen},
        {'icon': FontAwesomeIcons.signOutAlt, 'title': 'Logout'.tr, 'route': Approutes.sigIn, 'isLogout': true},
      ];
    }

    // --- Manager 2 Role (New Role based on list) ---
    if (loggedInUserData?.employeeRole == "Manager 2") {
      menuItems = [
        // Vendor Master
        {
          'icon': FontAwesomeIcons.userTie,
          'title': 'Vendor Master'.tr,
          'route': Approutes.vendorMasterScreen,
        },
        {'icon': FontAwesomeIcons.wallet, 'title': 'Credit Management'.tr, 'route': Approutes.credit_management_screen},

        // Customers
        {'icon': FontAwesomeIcons.users, 'title': 'Customers'.tr, 'route': Approutes.customer_screen},
        // Customer Account
        {'title': "Customer's Account".tr, 'icon': FontAwesomeIcons.userGroup, 'route': Approutes.customerPurchaseReportScreen},
        // Expenses
        {'icon': FontAwesomeIcons.moneyBill, 'title': 'Expenses'.tr, 'route': Approutes.createExpenses},
        // Invoices
        {'icon': FontAwesomeIcons.fileInvoice, 'title': 'Invoices'.tr, 'route': Approutes.invoices},
        // Report (with specified sub-menus)
        {
          'icon': FontAwesomeIcons.chartBar,
          'title': 'Reports'.tr,
          'route': Approutes.reports,
          "sub_menu": [
            // Credit Transactions
            MenuItem(menuName: 'credit_transactions'.tr, menuIcon: Icons.account_balance_wallet, routeName: Approutes.creditTransactionReport),
            // Item Report (Assuming this maps to Inventory Report/Stock Status)
            MenuItem(menuName: 'inventory_report'.tr, menuIcon: FontAwesomeIcons.check, routeName: Approutes.getinventory),
            MenuItem(menuName: 'stock_status'.tr, menuIcon: Icons.warning, routeName: Approutes.stockStatusReport),
            // Stock Transfer Report
            MenuItem(menuName: "Stock Transfer Report".tr, menuIcon: Icons.move_to_inbox, routeName: Approutes.stockTransferReport),
          ],
        },
        // Settings (Covers Display, Printer, Scanner)
        {'icon': FontAwesomeIcons.cogs, 'title': 'Settings'.tr, 'route': Approutes.settingScreen},
        {'icon': FontAwesomeIcons.signOutAlt, 'title': 'Logout'.tr, 'route': Approutes.sigIn, 'isLogout': true},
      ];
    }


    // --- Cashier Role (Updates existing role to align with new list) ---
    if (loggedInUserData?.employeeRole == "Cashier") {
      menuItems = [
        // Vendor Master
        {
          'icon': FontAwesomeIcons.userTie,
          'title': 'Vendor Master'.tr,
          'route': Approutes.vendorMasterScreen,
        },
        {'icon': FontAwesomeIcons.wallet, 'title': 'Credit Management'.tr, 'route': Approutes.credit_management_screen},

        // Customers
        {'icon': FontAwesomeIcons.users, 'title': 'Customers'.tr, 'route': Approutes.customer_screen},
        // Customer Account
        {'title': "Customer's Account".tr, 'icon': FontAwesomeIcons.userGroup, 'route': Approutes.customerPurchaseReportScreen},
        // Invoices
        {'icon': FontAwesomeIcons.fileInvoice, 'title': 'Invoices'.tr, 'route': Approutes.invoices},
        // Report (with specified sub-menus)
        {
          'icon': FontAwesomeIcons.chartBar,
          'title': 'Reports'.tr,
          'route': Approutes.reports,
          "sub_menu": [
            // Credit Transactions
            MenuItem(menuName: 'credit_transactions'.tr, menuIcon: Icons.account_balance_wallet, routeName: Approutes.creditTransactionReport),
          ],
        },
        // Settings (Covers Display, Printer, Scanner)
        {'icon': FontAwesomeIcons.cogs, 'title': 'Settings'.tr, 'route': Approutes.settingScreen},
        {'icon': FontAwesomeIcons.signOutAlt, 'title': 'Logout'.tr, 'route': Approutes.sigIn, 'isLogout': true},
      ];
    }

    // --- Waiter Role (Retained from original code, assuming the same as Cashier) ---
    if (loggedInUserData?.employeeRole == "Waiter") {
      menuItems = [
        {'icon': FontAwesomeIcons.user, 'title': 'My Profile'.tr, 'route': Approutes.myprofile},
        {'icon': FontAwesomeIcons.users, 'title': 'Customers'.tr, 'route': Approutes.customer_screen},
        {'icon': FontAwesomeIcons.fileInvoice, 'title': 'Invoices'.tr, 'route': Approutes.invoices},
        {'icon': FontAwesomeIcons.wallet, 'title': 'Credit Management'.tr, 'route': Approutes.credit_management_screen},
        {'title': "Customer's Account".tr, 'icon': FontAwesomeIcons.userGroup, 'route': Approutes.customerPurchaseReportScreen},
        {'icon': FontAwesomeIcons.cogs, 'title': 'Settings'.tr, 'route': Approutes.settingScreen},
        {'icon': FontAwesomeIcons.signOutAlt, 'title': 'Logout'.tr, 'route': Approutes.sigIn, 'isLogout': true},
      ];
    }

    // --- Admin 2 Role (Retained from original code) ---
    if (loggedInUserData?.employeeRole == "Admin 2") {
      menuItems = [
        {'icon': FontAwesomeIcons.user, 'title': 'My Profile'.tr, 'route': Approutes.myprofile},
        {'icon': FontAwesomeIcons.chartBar, 'title': 'Reports'.tr, 'route': Approutes.reports},
        {'icon': FontAwesomeIcons.signOutAlt, 'title': 'Logout'.tr, 'route': Approutes.sigIn, 'isLogout': true},
      ];
    }

    return menuItems;
  }  void _handleDrawerTap(String route, bool isLogout, List<MenuItem>? submenu, String title) {
    if (isLogout) {
      _showLogoutConfirmationDialog();
    } else {
      if(submenu !=null && submenu.isNotEmpty){
        Navigator.push(
          context,
          MaterialPageRoute(builder: (context) => SubMenuscreen(screenTitle: '${title}',menuItems: submenu,)),
        );
        return;
      }
      Navigator.pushNamed(context, route);
    }
  }




  // Show a confirmation dialog before logout
  void _showLogoutConfirmationDialog() {
    showDialog(
      context: context,
      builder: (context) {
        return CustomConfirmationDialog(
          title: 'Confirm Logout'.tr,
          content: 'Are you sure you want to log out?'.tr,
          confirmText: 'Logout'.tr,
          cancelText: 'Cancel'.tr,
          onConfirm: logoutUser,
        );
      },
    );
  }


  // Perform logout logic here (e.g., clear session, navigate to login screen)
  Future<void> logoutUser() async{
    // Clear session or perform any necessary logout logic
    final AuthNotifier authNotifier = AuthNotifier();
    if(await authNotifier.logoutSession() == true)
      // Redirect to the login screen
        {
      SessionStorageService.clear();
      Restart.restartApp(
        notificationTitle: 'Restarting App',
        notificationBody: 'Please tap here to open the app again.',
      );
    }
  }
}

class MenuItemWidget extends StatelessWidget {
  final Map<String, dynamic> item;
  final VoidCallback onTap;

  const MenuItemWidget({
    Key? key,
    required this.item,
    required this.onTap,
  }) : super(key: key);
@override
Widget build(BuildContext context) {
  final String title = item['title'];
  final IconData icon = item['icon'];
  final bool isLogout = item['isLogout'] ?? false;

  final Color itemColor = isLogout ? Colors.red.shade700 : AppColors.primaryDarkColor;
  final Color iconBackgroundColor = isLogout 
      ? Colors.red.withOpacity(0.1) 
      : AppColors.primaryDarkColor.withOpacity(0.1);

  return GestureDetector(
    onTap: onTap,
    child: Card(
      elevation: 0,
      color: Colors.white,
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(12),
        side: BorderSide(
          color: AppColors.primaryDarkColor.withOpacity(0.3), 
          width: 1,
        ),
      ),
      // ✅ Card-க்கு உள்ளே Center + Padding சேர்க்கோம்
      child: Center(
        child: Padding(
          padding: const EdgeInsets.symmetric(horizontal: 8.0, vertical: 12.0),
          child: Column(
            mainAxisSize: MainAxisSize.min,  // ✅ இதுதான் key fix
            mainAxisAlignment: MainAxisAlignment.center,
            crossAxisAlignment: CrossAxisAlignment.center,
            children: [
              Container(
                padding: const EdgeInsets.all(12), // ✅ 16 → 12 குறைச்சோம்
                decoration: BoxDecoration(
                  color: iconBackgroundColor,
                  shape: BoxShape.circle,
                ),
                child: FaIcon(
                  icon,
                  size: 26, // ✅ 30 → 26
                  color: itemColor,
                ),
              ),
              const SizedBox(height: 10),
              Text(
                title,
                textAlign: TextAlign.center,
                maxLines: 2,
                overflow: TextOverflow.ellipsis,
                style: TextStyle(
                  fontSize: 13, // ✅ 15 → 13
                  fontWeight: FontWeight.bold,
                  color: itemColor,
                  height: 1.2,
                ),
              ),
            ],
          ),
        ),
      ),
    ),
  );
}
}