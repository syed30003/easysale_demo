class ApiConfig {
  // local
  // static const String ApiBaseURL= "http://10.37.191.189:3000";
  // static const String ApiSubPath="/pos-dev-api";
  // static const String ApiBaseURLWs= "ws://10.37.191.189:3000${ApiSubPath}/ws";

  //live-new
 static const String ApiBaseURL= "http://18.61.216.57:4100";
 static const String ApiSubPath="/pos-live-new-api";
 static const String ApiBaseURLWs= "ws://18.61.216.57:4100${ApiSubPath}/ws";

 
  // //dev
  // static const String ApiBaseURL= "https://api.easysale.in";
  // static const String ApiSubPath="/pos-dev-api";
  // static const String ApiBaseURLWs= "ws://18.61.216.57:4100/pos-dev-api/ws";
 
 
 
 
 
 //live
//  static const String ApiBaseURL= "http://18.61.216.57:3002";
//  static const String ApiSubPath="/pos-live-api";
// static const String ApiBaseURLWs= "ws://18.61.216.57:3002${ApiSubPath}/ws";
  // static const String ApiBaseURL= "https://api.easysale.in";
  // static const String ApiSubPath="/pos-live-api";
  // static const String ApiBaseURLWs= "ws://api.easysale.in${ApiSubPath}/ws";
  //
  // static String ApiBaseURL= "http://192.168.1.7:3000";
  // static String ApiSubPath="/pos-dev-api";
 // // live
 //  static String ApiBaseURL= "http://18.61.216.57:3002";
 //  static String ApiSubPath="/pos-live-api";
  //test
  // static String ApiBaseURL= "http://18.61.216.57:3000";
  // static String ApiSubPath="/pos-test-api";
//prod
//   static String ApiBaseURL= "http://18.61.216.57:3001";
//   static String ApiSubPath="/pos-prod-api";
}
class ApiBath {
  static const String login= "/auth";
  static const String findSingleUser= "/employee/findSingUser";

  static const String companylogin= "/company/login";
  static const String logoutSession= "/auth/logoutSession";
  static const String getEmployee= "/employee/fetch";
  static const String signup= "/Account/Register";
  static const String forgotPassword= "/ForgotPassword";
  static const String checkMobileNumber= "/CheckMobile";
  static const String checkEmail= "/CheckCustomerEmail";
  static const String checkReferralCode="/";
  static const String getBranches="/branch/fetch";
  static const String createBranch="/branch/create";
  static const String updateBranch="/branch/update";
  static const String deleteBranch="/branch/delete";
  static const String createEmployee="/employee/create";
  static const String updateEmployee="/employee/create";
  static const String deleteEmployee="/employee/delete";
  static const String getRoles="/employee/fetch_employee_roles";
  static const String getCategories="/category/fetch";
  static const String updateCategory="/category/update";
  static const String deleteCategory="/category/delete";
  static const String createCategory="/category/create";
  static const String createItem="/item/create-or-update";
  static const String createMultipleItem="/item/upload-item-to-excel";
  static const String getItems="/item/get_items";
  static const String getStockUnits="/item/get_stock_units";
  static const String getBranchesWithItem="/item/get_item_branches";
  static const String deleteItem="/item/delete";
  static const String getInventoryItems="/inventory/fetchInventoryItems";
  static const String getInventoryItems2="/inventory/getInventoryItems";
  static const String updateInventory="/inventory/update";
  static const String stockTransfer="/inventory/transferStock";
  static const String bulkStockTransfer="/inventory/bulkTransferStock";
  static const String get_price_master="/item/get_price_master";
  static const String get_price_master_with_items="/item/get_items_with_price";
  static const String createPriceMaster = '/item/map_price_with_items';
  static const String set_price_master_inactive = '/item/set_price_master_inactive';
  static const String getCustomer = '/customer/fetch';
  static const String getItemListForCustomer = '/customer/get-item-list';
  static const String getSingleCustomer = '/customer/fetch_single_customer';
  static const String createCustomer = '/customer/create';
  static const String updateCustomer = '/customer/update';
  static const String deleteCustomer = '/customer/delete';
  static const String generateInvoice = '/invoice/generateInvoice';
  static const String updateInvoice = '/invoice/updateInvoice';
  static const String updateInvoiceStatus = '/invoice/updateInvoiceStatus';
  static const String getCreditCustomers='/invoice/get_credit_customers';
  static const String getCreditCustomerInvoices='/invoice/get_credit_customer_invoices';
  static const String payCreditBalance='/invoice/payInvoiceBalance';
  static const String get_cashier_list='/report/get_cashier_list';
  static const String get_customer_list='/report/get_customer_list';
  static const String get_sales_report_by_cashier='/report/get_sales_report_by_cashier';
  static const String get_branch_list='/report/get_branch_list';
  static const String get_sales_report_by_branchs='/report/get_sales_report_by_branchs';
  static const String get_category_list='/report/get_category_list';
  static const String get_sales_report_by_category='/report/get_sales_report_by_category';
  static const String get_item_list='/report/get_item_list';
  static const String get_sales_report_by_item='/report/get_sales_report_by_item';
  static const String get_invoice_pdf='/invoice/generate_bill_pdf';
  static const String invoiceList = '/invoice/getInvoiceList';
  static const String getTaxNameList = '/tax/list';
  static const String createTaxName = '/tax/create';
  static const String updateTaxName = '/tax/update';
  static const String deleteTaxName = '/tax/delete';
  static const String getTaxMasterList = '/tax/master-setting/list';
  static const String createTaxMasterName = '/tax/master-setting/create';
  static const String updateTaxMasterName = '/tax/master-setting/update';
  static const String deleteTaxMasterName = '/tax/master-setting/delete';
  // Expenses
  static const String getExpensesList = '/expenses/list';
  static const String getExpenseCategoryNames = '/expenses/category_name_list';
  static const String createExpenses = '/expenses/create';
  static const String updateExpenses = '/expenses/update';
  static const String deleteExpense = '/expenses/delete';
  static const String getStockTransferHistory = '/inventory/stock_transfer_list';
  static const String getInventory= '/report/get_inventory_report';
  static const String getInvoiceSettings= '/invoice/get_invoice_settings';
  static const String createInvoiceSetting= '/invoice/create_settings';
  static const String updateFcmToken= '/auth/update_fcm_token';
  static const String gettransactionreport= '/report/transaction-report';
  static const String getstockalert = '/report/stock-alert';
  static const String getTaxreport= '/report/tax-report';
  static const String getSaleReport = '/report/sales-report';
  static const String getrevenue = '/report/revenue-report';
  //company info
  static const String companyInfo = '/branch/company_info';
  static const String getinventoryReport= '/report/get_inventory_report';
  static const String getStates= '/company/state_list';
  static const String createVendor= '/inventory/createVendor';
  static const String updateVendor= '/inventory/createVendor';
  static const String listVendor= '/inventory/get-vendor-list';
  static const String getStockPurchaseReport = '/report/get-stock-purchase-report';
  static const String creditreport= '/report/credit-transaction-report';
  // static String getStockPurchaseReport = '/report/get-stock-purchase-report';
  static const String bulkUpdateInventory = '/inventory/add-or-remove-bulk-stock';
  static const String tableCreate = '/restaurent/tables/create';
  static const String tableUpdate = '/restaurent/tables/create';
  static const String getTabelList = '/restaurent/tables/list';
  static const String getMyTabelList = '/restaurent/tables/my-table-list';
  static const String takeOrder = '/restaurent/customer_group/takeOrder';
  static const String GetCustomerGroupList = '/restaurent/customer_group/list';
  static const String CreateUpdateTableGroup = '/restaurent/customer_group/createOrUpdateCustomerGroup';
  static const String PendingStockPurchaseList = '/expenses/pending_stock_purchase_payment_list';
  static const String PendingExpenseAndPurchaseList = '/expenses/pending_payment_list';
  static const String CreatePayment = '/expenses/create_payment';
  static const String PaymentMethodList = '/expenses/payment_method_list';
  static const String ordermanage = '/order/create';
  static const String getorder = '/order/get-list';
  static const String orderdetail = '/order/get-order-detail';
  // payment report
  static const String GeneralPurchasePaymentReport = '/report/get-generalpurchase-payment-report';
  static const String ExpensePaymentReport = '/report/get-expense-payment-report';
  static const String StockpurchasePaymentReport = '/report/get-stockpurchase-payment-report';
  static const String FavouriteItemList = '/item/getFavouriteItems';
  static const String AddToFavouriteItems = '/item/addToFavouriteItems';
  static const String updatepay = '/order/payment';
  static const String createdelivery = '/order/deliveries';
  static const String invoicedelivery = '/order/generate_invoice';
  static const String createorderSetting = '/invoice/create_settings';
  static const String getOrderSettings = '/invoice/get_invoice_settings';
  static const String listVendors = '/inventory/get-vendor-list';
  static const String CancelInvoice = '/invoice/cancelInvoice';
  static const String setDefaultPrice = '/inventory/updateDefaultPrice';
  static const String exportItems = '/item/export-to-excel';
  static const String getItemsSampleTemplate = '/item/sample-template';
  static const String deleteExpenses = '/expenses/delete_expense';
  static const String deleteStockPurchases = '/expenses/delete_stock_purchase';
  static const String getItemImagesZipFile = '/export/download-images';
  static const String UploadItemImages = '/export/upload-images';
  static const String SalesProfitSummary = '/report/sales-profit-report';
  static const String SalesAnalyticsSummary = '/report/sales-analytics-report';
  static const String getPaymentGroup = '/report/get-payment-group';
  static const String getPaymentGroupDetail = '/report/get-payment-group-details';
  static const String getBranchItems = '/item/getBranchItems';
  static const String assignItemForBranch = '/item/assignItemForBranch';
  static const String updateLocation = '/employee/update_location';

  static const String forceLogout = '/employee/force_logout';

  static const String activeEmployeeList = '/employee/activeEmployeeList';
}