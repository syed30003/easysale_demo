import 'package:pos/main.dart';
import 'package:pos/screens/CategoryScreen.dart';
import 'package:pos/screens/Reports/CustomerPurchaseReportScreen.dart';
import 'package:pos/screens/ProfileScreen.dart';
import 'package:pos/screens/Reports/RevenueReportScreen.dart';
import 'package:pos/screens/Reports/StockTranferReport.dart';
import 'package:pos/screens/Settings/ItemAllocationScreen.dart';
import 'package:pos/screens/SignInScreen.dart';
import 'package:pos/screens/StocktransferScreen.dart';
import 'package:pos/screens/branchesScreen.dart';
import 'package:pos/screens/employeeScreen.dart';
import 'package:pos/screens/forgotPasswordScreen.dart';
import 'package:pos/screens/homeScreen.dart';
import 'package:pos/screens/invoices_screen.dart';
import 'package:pos/screens/item_Screen.dart';
import 'package:pos/screens/price_master.dart';
import 'package:pos/screens/reports_screen.dart';
import 'package:pos/screens/signupScreen.dart';
import 'package:pos/screens/cardScreen.dart';
import 'package:flutter/cupertino.dart';
import 'package:pos/screens/inventoryScreen.dart';
import 'package:pos/screens/stockAdjustmentScreen.dart';
import '../screens/ExpensesScreen.dart';
import '../screens/Reports/SalesReport.dart';
import '../screens/Reports/StockPurchaseReportScreen.dart';
import '../screens/Reports/StockStatusReport.dart';
import '../screens/Settings/defaultPriceSettingScreen.dart';
import '../screens/companyinfo.dart';
import '../screens/credit_management_screen.dart';
import '../screens/customer_screen.dart';
import '../screens/expense_payment_screen.dart';
import '../screens/favouriteItems.dart';
import '../screens/menuScreen.dart';
import '../screens/orderManagement.dart';
import '../screens/screenResta/TakeOrderScreen.dart';
import '../screens/screenResta/mergedTables.dart';
import '../screens/screenResta/tableManagement.dart';
import '../screens/screenResta/tableStatus.dart';
import '../screens/settingsScreen.dart';
import '../screens/subCategoriesScreen.dart';
import '../screens/subscription.dart';
import '../screens/vendorMasterScreen.dart';
class Approutes {
static const String sigIn = "/login";
static const String signUp = "/signUp";
static const String forgotPassword = "/forgotPassword";
static const String generateOtp = "/generateOtp";
static const String enterOtpScreen = "/enterOtpScreen";
static const String home = "/homeScreen";
static const String customerscreen = "/customerscreen";
static const String cardScreen = "/cardScreen";
static const String paymentscreen = "/paymentscreen";
static const String paymentSuccessScreen = "/paymentSuccessScreen";
static const String categoriesScreen = "/categoriesScreen";
static const String inventoryScreen = "/inventoryScreen";
static const String stockPurchaseScreen = "/stockPurchaseScreen";
static const String branchesScreen = "/branchesScreen";
static const String productScreen = "/productScreen";
static const String productAddScreen = "/productAddScreen";
static const String addCategoryScreen = "/addCategoryScreen";
static const String employeeScreen = "/employeeScreen";
static const String myprofile = "/myprofile";
static const String offlineScreen = '/offlineScreen';
static const String itemScreen = '/itemScreen';
static const String customerPurchaseReportScreen = '/customerPurchaseReportScreen';
static const String stock_adjustment = '/stockAdjustment';
static const String stock_transfer = '/stock_transfer';
static const String menus_screen = '/menus_screen';
static const String price_master_screen = '/price_master_screen';
static const String customer_screen='/customer_screen';
static const String select_customer_screen= '/select_customer_screen';
static const String credit_management_screen= '/credit_management_screen';
static const String settingScreen= '/setting_Screen';
static const String reports= '/datePickerRange';
static const String saleReportByCashier= '/saleReportByCashier';
static const String saleReportByItems= '/saleReportByItems';
static const String saleReportByCategory= '/saleReportByCategory';
static const String saleReportByBranch= '/saleReportByBranch';
static const String saleReport = '/salesReport';
static const String paymentReport = '/paymentReport';
static const String invoices = '/invoices';
static const String expenseHistoryScreen = '/expenseHistoryScreen'; // New route for expense history
static const String stockTransferHistory='/stockTransferHistory';
static const String subscription = '/subscription'; // New route for expense history
static const String inventoryReport='/inventoryReport';
static const String invoiceNumberSettings = '/invoiceNumberSettingsScreen';
static const String transactionReport = '/transactionReport';
static const String stockStatusReport = '/stockStatusReport';
static const String taxReport = '/taxReport';
static const String saleSummary = '/sale-summary'; //sales route
static const String saleAnalyticsSummary = '/sale-analytics-summary'; //sales route
static const String subCategoryScreen = '/subCategory';

static const String revenueReport =
    '/revenueReport'; // Added route for Revenue Report
static const String CompanyInfo = '/companyInfo'; // route for comapany
static const String getinventory = '/getinventoryReport';
static const String welcomeScreen = '/welcomeScreen';
static const String menuScreen = '/menuScreen';
static const String welcomeScreenUI = '/welcomeScreenUI';
static const String vendorMasterScreen = '/vendorMasterScreen';
static const String stockPurchaseReport = '/stockPurchaseReport';
static const String creditTransactionReport = '/creditTransactionReport';
static const String stockTransferReport = '/stockTransferReport';
static const String expenseReport = '/expenseReport';
static const String inventoryManagement = '/inventoryManagement';
static const String itemAllocations = '/itemAllocations';
static const String tableManagement = '/tableManagement';
static const String tableStatus = '/tableStatus';
static const String generalPurchase = '/generalPurchase';
static const String generalPurchaseReport = '/generalPurchaseReport';
static const String expense_payment = '/paymentReport';
static const String TotalpaymentReport = '/TotalpaymentReport';
static const String orderManagement = '/orderManagement';
static const String favouriteItems = '/favouriteItems';
static const String TakeOrder = '/TakeOrder';
static const String mergedtables = '/mergedtables';
static const String orderNumberSettings = '/orderNumberSettings';
static const String defaultPriceSettings = '/defaultPriceSettings';
static const String createExpenses = '/createExpenses';
static final Map<String, WidgetBuilder> routes ={
  sigIn: (context)=>SignInPage(),
  signUp: (context)=>SignUpPage(),
  forgotPassword: (context)=>ForgotPasswordPage(),
  generateOtp: (context)=>SignInWithOtpPage(),
  home: (context)=>HomePage(),
  customerscreen: (context)=>CustomerScreen(),
  cardScreen: (context)=>MyCartScreen(),
  // paymentSuccessScreen: (context)=>PaymentSuccessScreen(),
  categoriesScreen: (context)=>CategoriesScreen(),
  inventoryScreen: (context)=>InventoryScreen(add_stock_type: 'stock_initialization'),
  stockPurchaseScreen: (context)=>InventoryScreen(add_stock_type: 'purchase'),
  branchesScreen: (context)=>BranchesScreen(),
  // productScreen: (context)=>ProductScreen(),
  // productAddScreen: (context)=>ProductAddScreen(),
  // addCategoryScreen: (context)=>AddCategoryScreen(),
  employeeScreen: (context)=>EmployeesScreen(),
  myprofile: (context)=>ProfileScreen(),
  // offlineScreen: (context)=>OfflineScreen(),
  itemScreen: (context)=>ItemsScreen(),
  stock_adjustment: (context)=>StockAdjustmentScreen(),
  stock_transfer: (context)=>StockTransferScreen(),
  menus_screen: (context)=>MenuScreen(),
  price_master_screen: (context)=>PriceMasterIndexScreen(),
  customer_screen: (context)=>CustomerScreen(),
  credit_management_screen:(context)=>CreditCustomersScreen(),
  settingScreen:(context)=>SettingsScreen(),
  // reports:(context)=>ReportIndexScreen(),
  // saleReport :(context)=>SalesSummaryReportScreen(),
  // paymentReport :(context)=>PaymentSummaryReportScreen(),
  invoices :(context)=>InvoiceListScreen(),
  expenseHistoryScreen: (context) => ExpenseHistoryScreen(), // Widget builder for expense history
  getinventory: (context) => InventoryReport(),
  subscription: (context)=>SubscriptionScreen(), // Widget builder for subscription
  inventoryReport: (context) => InventoryReportsScreen(),
  invoiceNumberSettings: (context) => InvoiceNumberSettingsScreen(),
  transactionReport: (context) => TransactionReportScreen(),
  stockStatusReport: (context) => StockStatusListReportScreen(),
  taxReport: (context) => TaxReportScreen(),
  saleSummary: (context) => SalesSummaryScreen(
 ), //  sale summary
  saleAnalyticsSummary: (context) => SalesAnalyticsReportScreen(
),
  customerPurchaseReportScreen: (context) => CustomerPurchaseReportScreen(
  ),

  revenueReport: (context) => RevenueReportNewScreen(),
  CompanyInfo: (context) => CompanyInfoScreen(),
  stockTransferHistory: (context) => StockTransferHistoryScreen(),
  welcomeScreenUI: (context) => WelcomeScreenUI(),
  welcomeScreen:(context) => WelcomeScreen(),
  vendorMasterScreen: (context) => VendorMasterScreen(),
  stockPurchaseReport: (context) => StockPurchaseReportNewScreen(), // Add the corresponding widget here
  creditTransactionReport:(context)=> CreditReportScreen(),
  stockTransferReport: (context) => StockTransferListScreen(),
  expenseReport: (context) => ExpenseReportScreen(),

  inventoryManagement: (context) => InventoryManagementScreen(),
  tableManagement: (context) => const TableManagementScreen(),
  tableStatus: (context) => const TableStatusScreen(),

  generalPurchase: (context) => EditPurchasePopup(purchase: null,),
  generalPurchaseReport: (context) => const GeneralPurchaseReportScreen(),
  expense_payment :(context)=>const PaymentSummaryReportScreen(),
  TotalpaymentReport :(context)=>const TotalpaymentReportScreen(),
  orderManagement: (context) => const OrderManagementScreen(),
  favouriteItems :(context)=>const FavouriteItemsScreen(),
  TakeOrder :(context)=>TakeOrderScreen(customerGroupId: 'some_default_value'),
  mergedtables :(context)=>const MergedTablesScreen(),
  orderNumberSettings:(context)=>const OrderNumberScreen(),
  defaultPriceSettings:(context)=>DefaultPriceSetting(),
  createExpenses :(context)=>EditExpensePopup(expense: null,),
  itemAllocations:(context)=>BranchItemScreen(),
  subCategoryScreen:(context)=>SubCategoryScreen(),

};
}

