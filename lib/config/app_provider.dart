import 'package:flutter/material.dart';
import 'package:pos/Providers/AuthProvider.dart';
import 'package:pos/Providers/HomeProvider.dart';
import 'package:pos/Services/apiService.dart';
import 'package:pos/Services/cartManagerService.dart';
import 'package:pos/screens/Reports/SalesReport.dart';
import 'package:pos/screens/Reports/StockStatusReport.dart';
import 'package:pos/screens/ScannerSettingScreen.dart';
import 'package:pos/screens/branchesScreen.dart';
import 'package:pos/screens/cardScreen.dart';
import 'package:pos/screens/customer_screen.dart';
import 'package:pos/screens/employeeScreen.dart';
import 'package:pos/screens/invoices_screen.dart';
import 'package:pos/screens/item_Screen.dart';
import 'package:pos/screens/price_master.dart';
import 'package:pos/screens/reports_screen.dart';
import 'package:pos/screens/subCategoriesScreen.dart';
import 'package:pos/screens/taxSettingScreen.dart';
import 'package:provider/provider.dart';

import '../Providers/baseProvider.dart';
import '../screens/CategoryScreen.dart';
import '../screens/ExpensesScreen.dart';
import '../screens/Reports/CustomerPurchaseReportScreen.dart';
import '../screens/Reports/RevenueReportScreen.dart';
import '../screens/Reports/StockPurchaseReportScreen.dart';
import '../screens/Reports/StockTranferReport.dart';
import '../screens/Settings/ItemAllocationScreen.dart';
import '../screens/Settings/userLoginSettingScreen.dart';
import '../screens/companyinfo.dart';
import '../screens/credit_management_screen.dart';
import '../screens/expense_payment_screen.dart';
import '../screens/favouriteItems.dart';
import '../screens/inventoryScreen.dart';
import '../screens/orderManagement.dart';
import '../screens/ThermalPrinterconfigurationScreen.dart';
import '../screens/screenResta/TakeOrderScreen.dart';
import '../screens/screenResta/mergedTables.dart';
import '../screens/screenResta/tableManagement.dart';
import '../screens/screenResta/tableStatus.dart';
import '../screens/settingsScreen.dart';
import '../screens/vendorMasterScreen.dart';
import 'package:pos/config/language_provider.dart';
class AppProviders extends StatelessWidget {
  final Widget child;
  const AppProviders({super.key, required this.child});

  @override
  Widget build(BuildContext context) {
    return MultiProvider(
      providers: [

        // ── App start-லயே தேவை (lazy: false) ──────────────────────────
        // Login check, Home screen, Cart — இவை உடனே ready-ஆ இருக்கணும்
        ChangeNotifierProvider(create: (_) => LanguageProvider()),
        ChangeNotifierProvider(create: (_) => AuthNotifier()),
        ChangeNotifierProvider(create: (_) => HomeNotifier()),
        ChangeNotifierProvider(create: (_) => CartNotifier()),
        ChangeNotifierProvider(create: (_) => MyCartNotifier()),

        // Bluetooth & Wifi — background-ல listen பண்றதால் eager-ஆ வை
        ChangeNotifierProvider(create: (_) => BluetoothService()),
        ChangeNotifierProvider(create: (_) => WifiService()),
        ChangeNotifierProvider(create: (_) => BluetoothScannerService()),

        // ── Screen திறந்தப்போதுதான் load ஆகும் (lazy: true) ────────────

        // Branch & Category
        ChangeNotifierProvider(lazy: true, create: (_) => BranchNotifier()),
        ChangeNotifierProvider(lazy: true, create: (_) => BranchItemNotifier()),
        ChangeNotifierProvider(lazy: true, create: (_) => CategoryNotifier()),
        ChangeNotifierProvider(lazy: true, create: (_) => SubCategoryNotifier()),

        // Items & Inventory
        ChangeNotifierProvider(lazy: true, create: (_) => ItemNotifier()),
        ChangeNotifierProvider(lazy: true, create: (_) => InventoryNotifier()),
        ChangeNotifierProvider(lazy: true, create: (_) => InventoryReportNotifier()),
        ChangeNotifierProvider(lazy: true, create: (_) => InventoryReportProvider()),
        ChangeNotifierProvider(lazy: true, create: (_) => InventoryReadNotifier()),
        ChangeNotifierProvider(lazy: true, create: (_) => StockTransferHistoryNotifier()),
        ChangeNotifierProvider(lazy: true, create: (_) => StockPurchaseReportProvider()),
        ChangeNotifierProvider(lazy: true, create: (_) => StockPurchaseReportNotifier()),
        ChangeNotifierProvider(lazy: true, create: (_) => StockTransferReportNotifier()),
        ChangeNotifierProvider(lazy: true, create: (_) => StockStatusReportNotifier()),

        // Customers & Credits
        ChangeNotifierProvider(lazy: true, create: (_) => CustomerNotifier()),
        ChangeNotifierProvider(lazy: true, create: (_) => CreditManagementNotifier()),
        ChangeNotifierProvider(lazy: true, create: (_) => CreditReportProvider()),

        // Invoices & Sales
        ChangeNotifierProvider(lazy: true, create: (_) => InvoiceNotifier()),
        ChangeNotifierProvider(lazy: true, create: (_) => InvoiceNumberSettingsNotifier()),
        ChangeNotifierProvider(lazy: true, create: (_) => InvoiceDetailsProvider()),
        ChangeNotifierProvider(lazy: true, create: (_) => SaleSummaryNotifier()),
        ChangeNotifierProvider(lazy: true, create: (_) => SalesReport2Notifier()),
        ChangeNotifierProvider(lazy: true, create: (_) => SalesAnalyticsNotifier()),

        // Reports
        ChangeNotifierProvider(lazy: true, create: (_) => ReportsNotifier()),
        ChangeNotifierProvider(lazy: true, create: (_) => TransactionReportNotifier()),
        ChangeNotifierProvider(lazy: true, create: (_) => TaxReportNotifier()),
        ChangeNotifierProvider(lazy: true, create: (_) => RevenueReportNotifier()),
        ChangeNotifierProvider(lazy: true, create: (_) => NewRevenueReportNotifier()),
        ChangeNotifierProvider(lazy: true, create: (_) => CustomerPurchaseReportNotifier()),
        ChangeNotifierProvider(lazy: true, create: (_) => ExpenseReportNotifier()),
        ChangeNotifierProvider(lazy: true, create: (_) => PaymentReportNotifier()),
        ChangeNotifierProvider(lazy: true, create: (_) => TotalPaymentReportNotifier()),

        // Expenses
        ChangeNotifierProvider(lazy: true, create: (_) => ExpensesNotifier()),

        // Employees & Users
        ChangeNotifierProvider(lazy: true, create: (_) => EmployeeNotifier()),
        ChangeNotifierProvider(lazy: true, create: (_) => UserLoginSettingsNotifier()),

        // Orders & Tables (Restaurant)
        ChangeNotifierProvider(lazy: true, create: (_) => OrderManagementNotifier()),
        ChangeNotifierProvider(lazy: true, create: (_) => OrderNumberSettingsNotifier()),
        ChangeNotifierProvider(lazy: true, create: (_) => TableManagementNotifier()),
        ChangeNotifierProvider(lazy: true, create: (_) => TableStatusNotifier()),
        ChangeNotifierProvider(lazy: true, create: (_) => TakeOrderNotifier()),
        ChangeNotifierProvider(lazy: true, create: (_) => MergedTableReportNotifier()),
        ChangeNotifierProvider(lazy: true, create: (_) => FavouriteItemsNotifier()),
        ChangeNotifierProvider(lazy: true, create: (_) => GeneralPurchaseNotifier()),
        ChangeNotifierProvider(lazy: true, create: (_) => GeneralPurchaseReportNotifier()),

        // Vendors & Pricing
        ChangeNotifierProvider(lazy: true, create: (_) => VendorProviderNotifier()),
        ChangeNotifierProvider(lazy: true, create: (_) => PriceMasterNotifier()),

        // Tax & Company
        ChangeNotifierProvider(lazy: true, create: (_) => TaxNotifier()),
        ChangeNotifierProvider(lazy: true, create: (_) => CompanyInfoNotifier()),

      ],
      child: child,
    );
  }
}