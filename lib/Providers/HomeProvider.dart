// // import 'package:flutter/cupertino.dart';
// // import 'package:pos/screens/price_master.dart';
// //
// // import '../Services/storageService.dart';
// // import '../config/apiConfig.dart';
// //
// // import '../DataStruncture/LoginData.dart';
// // import '../Services/apiService.dart';
// // import '../Services/toastService.dart';
// // import '../firebase_messaging.dart';
// // import '../main.dart';
// // import '../screens/branchesScreen.dart';
// // import '../screens/customer_screen.dart';
// // import 'package:provider/provider.dart';
// // import 'dart:developer';
// // import 'package:firebase_core/firebase_core.dart';
// //
// // Future<bool> updateDeviceId() async {
// //
// //
// //   try {
// //     final response = await ApiService().post(endpoint: '${ApiBath.updateDeviceId}',
// //         data: {"device_id":await generateToken()},
// //
// //         isFormData: false
// //
// //     );
// //
// //     if (response['success'] == false) {
// //
// //       return false;
// //     } else {
// //
// //       return true;
// //     }
// //   } catch (e,errorStack) {
// //     print(e.toString());
// //     print(errorStack);
// //     return false;
// //   } finally {
// //   }
// // }
// // class HomeNotifier extends ChangeNotifier {
// //
// //   final ApiService _apiService = ApiService();
// //   List <EmployeeDetailModel> myProfile = [];
// //   List<Map<String, dynamic>> CurrentProductItems = [];
// //   List<Map<String, dynamic>> CurrentAllProductItems = [];
// //   Map<String, dynamic>? selectedCategoryItems ={};
// //   Map<String,dynamic> selectedUserBranchDetails ={};
// //   bool EnabledWholeSale =false;
// //   bool isInitialized =true;
// //
// //   Future<void> loadMyProfile(String? employee_id, List<EmployeeDetailModel> targetList) async {
// //     try {
// //       final response = await _apiService.get(
// //         endpoint: ApiBath.getEmployee,
// //         queryParameters: {'employee_id': employee_id, },
// //       );
// //       targetList
// //         ..clear()
// //         ..addAll((response['data'] as List?)
// //             ?.map((item) => EmployeeDetailModel.fromJson(item))
// //             .toList() ??
// //             []);
// //     } catch (e,stackTrace) {
// //       ToastificationService.showToast(
// //         description: 'Error: ${e.toString()}',
// //         type: ToastType.danger,
// //       );
// //       print('Error: $e');
// //       print('StackTrace: $stackTrace');
// //       targetList.clear(); // Clear the list in case of an error
// //     } finally {
// //       notifyListeners();
// //     }
// //   }
// //   Future<void> loadInventoryListBasedOnCategoryForCatche(dynamic categoryId, dynamic price_master_id) async {
// //     final LoginData = await SessionStorageService.getUserInfo();
// //     final response = await _apiService.get(endpoint: ApiBath.getInventoryItems,queryParameters: {
// //       'branchId': LoginData?.branchId,
// //       'categoryId':  selectedCategoryItems?['category_id'] ?? categoryId,
// //       if(price_master_id !=null)
// //         'price_master_id':price_master_id
// //     });
// //   }
// //   // Load categories from the API
// //   Future<void> loadInventoryListBasedOnCategory(dynamic categoryId, {dynamic price_master_id=null}) async {
// //     try {
// //       // notifyListeners();
// //       CustomerNotifier customerNotifier = Provider.of<CustomerNotifier>(navigatorKey.currentContext!,listen: false);
// //
// //       PriceMasterNotifier priceMasterNotifier = Provider.of<PriceMasterNotifier>(navigatorKey.currentContext!,listen: false);
// //       final LoginData = await SessionStorageService.getUserInfo();
// //       final response = await _apiService.get(endpoint: ApiBath.getInventoryItems,queryParameters: {
// //         'branchId': LoginData?.branchId,
// //         'categoryId':  selectedCategoryItems?['category_id'] ?? categoryId,
// //         if(EnabledWholeSale == true)
// //           'price_master_id':priceMasterNotifier.wholeSalePriceKey,
// //         if(customerNotifier.selectCustomerToSale['price_master_status'] =='Y')
// //         'price_master_id':customerNotifier.selectCustomerToSale['price_master_status'] =='Y' ? customerNotifier.selectCustomerToSale['price_pack']:0
// //       });
// //       CurrentProductItems=[];
// //       CurrentProductItems = (response['data'] as List?)?.cast<Map<String, dynamic>>() ?? [];
// //     } catch (e, stackTrace) {
// //       ToastificationService.showToast(
// //         description: 'Error loading inventory: ${e.toString()}',
// //         type: ToastType.danger,
// //       );
// //       print('Error: $e');
// //       print('StackTrace: $stackTrace');
// //     } finally {
// //       notifyListeners();
// //     }
// //   }
// //   Future<void> getAllInventoryList(dynamic categoryId) async {
// //     try {
// //       // notifyListeners();
// //       PriceMasterNotifier priceMasterNotifier = Provider.of<PriceMasterNotifier>(navigatorKey.currentContext!,listen: false);
// //
// //       CustomerNotifier customerNotifier = Provider.of<CustomerNotifier>(navigatorKey.currentContext!,listen: false);
// //       final LoginData = await SessionStorageService.getUserInfo();
// //       final response = await _apiService.get(endpoint: ApiBath.getInventoryItems,queryParameters: {
// //         'branchId': LoginData?.branchId,
// //         if(EnabledWholeSale == true)
// //           'price_master_id':priceMasterNotifier.wholeSalePriceKey,
// //         if(customerNotifier.selectCustomerToSale['price_master_status'] =='Y')
// //         'price_master_id':customerNotifier.selectCustomerToSale['price_master_status'] =='Y' ? customerNotifier.selectCustomerToSale['price_pack']:0
// //       });
// //       CurrentAllProductItems=[];
// //       CurrentAllProductItems = (response['data'] as List?)?.cast<Map<String, dynamic>>() ?? [];
// //     } catch (e, stackTrace) {
// //       ToastificationService.showToast(
// //         description: 'Error loading inventory: ${e.toString()}',
// //         type: ToastType.danger,
// //       );
// //       print('Error: $e');
// //       print('StackTrace: $stackTrace');
// //     } finally {
// //       notifyListeners();
// //     }
// //   }
// //   Future<void> getUserBranchDetails () async {
// //     try {
// //      final loggedInUserData = await SessionStorageService.getUserInfo();
// //       BranchNotifier branchNotifier = Provider.of<BranchNotifier>(navigatorKey.currentContext!,listen: false);
// //       await branchNotifier.loadBranches();
// //       final branch = branchNotifier.branches.firstWhere(
// //             (customer) => customer['branch_id'] == loggedInUserData?.branchId,
// //         orElse: () => {}, // Return an empty map if no customer found
// //       );
// //       print('branch ${branch}');
// //       if(branch.isNotEmpty) {
// //         selectedUserBranchDetails=branch;
// //       }
// //       else {
// //         selectedUserBranchDetails={};
// //       }
// //       }
// //
// //     catch (e, stackTrace) {
// //
// //     }
// //   }
// // }
// //
// import 'package:flutter/cupertino.dart';
// import 'package:pos/screens/price_master.dart';
//
// import '../Services/storageService.dart';
// import '../config/apiConfig.dart';
//
// import '../DataStruncture/LoginData.dart';
// import '../Services/apiService.dart';
// import '../Services/toastService.dart';
// import '../firebase_messaging.dart';
// import '../main.dart';
// import '../screens/branchesScreen.dart';
// import '../screens/customer_screen.dart';
// import 'package:provider/provider.dart';
// import 'dart:developer';
// import 'package:firebase_core/firebase_core.dart';
//
// Future<bool> updateDeviceId() async {
//
//
//   try {
//     final response = await ApiService().post(endpoint: '${ApiBath.updateDeviceId}',
//         data: {"device_id":await generateToken()},
//
//         isFormData: false
//
//     );
//
//     if (response['success'] == false) {
//
//       return false;
//     } else {
//
//       return true;
//     }
//   } catch (e,errorStack) {
//     print(e.toString());
//     print(errorStack);
//     return false;
//   } finally {
//   }
// }
// class HomeNotifier extends ChangeNotifier {
//
//   final ApiService _apiService = ApiService();
//   List <EmployeeDetailModel> myProfile = [];
//   List<Map<String, dynamic>> CurrentProductItems = [];
//   List<Map<String, dynamic>> CurrentAllProductItems = [];
//   Map<String, dynamic>? selectedCategoryItems ={};
//   Map<String,dynamic> selectedUserBranchDetails ={};
//   bool EnabledWholeSale =false;
//   bool isFavouriteModeEnabled =false;
//   bool isInitialized =true;
//
//   Future<void> loadMyProfile(String? employee_id, List<EmployeeDetailModel> targetList) async {
//     try {
//       final response = await _apiService.get(
//         endpoint: ApiBath.getEmployee,
//         queryParameters: {'employee_id': employee_id, },
//       );
//       targetList
//         ..clear()
//         ..addAll((response['data'] as List?)
//             ?.map((item) => EmployeeDetailModel.fromJson(item))
//             .toList() ??
//             []);
//     } catch (e,stackTrace) {
//       ToastificationService.showToast(
//         description: 'Error: ${e.toString()}',
//         type: ToastType.danger,
//       );
//       print('Error: $e');
//       print('StackTrace: $stackTrace');
//       targetList.clear(); // Clear the list in case of an error
//     } finally {
//       notifyListeners();
//     }
//   }
//   Future<void> loadInventoryListBasedOnCategoryForCatche(dynamic categoryId, dynamic price_master_id) async {
//     final LoginData = await SessionStorageService.getUserInfo();
//     final response = await _apiService.get(endpoint: ApiBath.getInventoryItems,queryParameters: {
//       'branchId': LoginData?.branchId,
//       'categoryId':  selectedCategoryItems?['category_id'] ?? categoryId,
//       if(price_master_id !=null)
//         'price_master_id':price_master_id
//     });
//   }
//   // Load categories from the API
//   Future<void> loadInventoryListBasedOnCategory(dynamic categoryId, {dynamic price_master_id=null}) async {
//     try {
//       // notifyListeners();
//       CustomerNotifier customerNotifier = Provider.of<CustomerNotifier>(navigatorKey.currentContext!,listen: false);
//
//       PriceMasterNotifier priceMasterNotifier = Provider.of<PriceMasterNotifier>(navigatorKey.currentContext!,listen: false);
//       final LoginData = await SessionStorageService.getUserInfo();
//       final response = await _apiService.get(endpoint: ApiBath.getInventoryItems,queryParameters: {
//         'branchId': LoginData?.branchId,
//         'categoryId':  selectedCategoryItems?['category_id'] ?? categoryId,
//         if( isFavouriteModeEnabled== true)
//           "favourite_item":"yes"
//         else
//           "favourite_item":"no",
//
//         if(EnabledWholeSale == true)
//           'price_master_id':priceMasterNotifier.wholeSalePriceKey,
//         if(customerNotifier.selectCustomerToSale['price_master_status'] =='Y')
//           'price_master_id':customerNotifier.selectCustomerToSale['price_master_status'] =='Y' ? customerNotifier.selectCustomerToSale['price_pack']:0
//       });
//       CurrentProductItems=[];
//       CurrentProductItems = (response['data'] as List?)?.cast<Map<String, dynamic>>() ?? [];
//     } catch (e, stackTrace) {
//       ToastificationService.showToast(
//         description: 'Error loading inventory: ${e.toString()}',
//         type: ToastType.danger,
//       );
//       print('Error: $e');
//       print('StackTrace: $stackTrace');
//     } finally {
//       notifyListeners();
//     }
//   }
//   Future<void> getAllInventoryList(dynamic categoryId) async {
//     try {
//       // notifyListeners();
//       PriceMasterNotifier priceMasterNotifier = Provider.of<PriceMasterNotifier>(navigatorKey.currentContext!,listen: false);
//
//       CustomerNotifier customerNotifier = Provider.of<CustomerNotifier>(navigatorKey.currentContext!,listen: false);
//       final LoginData = await SessionStorageService.getUserInfo();
//       final response = await _apiService.get(endpoint: ApiBath.getInventoryItems,queryParameters: {
//         'branchId': LoginData?.branchId,
//         if(EnabledWholeSale == true)
//           'price_master_id':priceMasterNotifier.wholeSalePriceKey,
//         if(customerNotifier.selectCustomerToSale['price_master_status'] =='Y')
//           'price_master_id':customerNotifier.selectCustomerToSale['price_master_status'] =='Y' ? customerNotifier.selectCustomerToSale['price_pack']:0
//       });
//       CurrentAllProductItems=[];
//       CurrentAllProductItems = (response['data'] as List?)?.cast<Map<String, dynamic>>() ?? [];
//     } catch (e, stackTrace) {
//       ToastificationService.showToast(
//         description: 'Error loading inventory: ${e.toString()}',
//         type: ToastType.danger,
//       );
//       print('Error: $e');
//       print('StackTrace: $stackTrace');
//     } finally {
//       notifyListeners();
//     }
//   }
//   Future<void> getUserBranchDetails () async {
//     try {
//       final loggedInUserData = await SessionStorageService.getUserInfo();
//       BranchNotifier branchNotifier = Provider.of<BranchNotifier>(navigatorKey.currentContext!,listen: false);
//       await branchNotifier.loadBranches();
//       final branch = branchNotifier.branches.firstWhere(
//             (customer) => customer['branch_id'] == loggedInUserData?.branchId,
//         orElse: () => {}, // Return an empty map if no customer found
//       );
//       print('branch ${branch}');
//       if(branch.isNotEmpty) {
//         selectedUserBranchDetails=branch;
//       }
//       else {
//         selectedUserBranchDetails={};
//       }
//     }
//
//     catch (e, stackTrace) {
//
//     }
//   }
// }
//
// import 'package:flutter/cupertino.dart';
// import 'package:pos/screens/price_master.dart';
//
// import '../Services/storageService.dart';
// import '../config/apiConfig.dart';
//
// import '../DataStruncture/LoginData.dart';
// import '../Services/apiService.dart';
// import '../Services/toastService.dart';
// import '../firebase_messaging.dart';
// import '../main.dart';
// import '../screens/branchesScreen.dart';
// import '../screens/customer_screen.dart';
// import 'package:provider/provider.dart';
// import 'dart:developer';
// import 'package:firebase_core/firebase_core.dart';
//
// Future<bool> updateDeviceId() async {
//
//
//   try {
//     final response = await ApiService().post(endpoint: '${ApiBath.updateDeviceId}',
//         data: {"device_id":await generateToken()},
//
//         isFormData: false
//
//     );
//
//     if (response['success'] == false) {
//
//       return false;
//     } else {
//
//       return true;
//     }
//   } catch (e,errorStack) {
//     print(e.toString());
//     print(errorStack);
//     return false;
//   } finally {
//   }
// }
// class HomeNotifier extends ChangeNotifier {
//
//   final ApiService _apiService = ApiService();
//   List <EmployeeDetailModel> myProfile = [];
//   List<Map<String, dynamic>> CurrentProductItems = [];
//   List<Map<String, dynamic>> CurrentAllProductItems = [];
//   Map<String, dynamic>? selectedCategoryItems ={};
//   Map<String,dynamic> selectedUserBranchDetails ={};
//   bool EnabledWholeSale =false;
//   bool isInitialized =true;
//
//   Future<void> loadMyProfile(String? employee_id, List<EmployeeDetailModel> targetList) async {
//     try {
//       final response = await _apiService.get(
//         endpoint: ApiBath.getEmployee,
//         queryParameters: {'employee_id': employee_id, },
//       );
//       targetList
//         ..clear()
//         ..addAll((response['data'] as List?)
//             ?.map((item) => EmployeeDetailModel.fromJson(item))
//             .toList() ??
//             []);
//     } catch (e,stackTrace) {
//       ToastificationService.showToast(
//         description: 'Error: ${e.toString()}',
//         type: ToastType.danger,
//       );
//       print('Error: $e');
//       print('StackTrace: $stackTrace');
//       targetList.clear(); // Clear the list in case of an error
//     } finally {
//       notifyListeners();
//     }
//   }
//   Future<void> loadInventoryListBasedOnCategoryForCatche(dynamic categoryId, dynamic price_master_id) async {
//     final LoginData = await SessionStorageService.getUserInfo();
//     final response = await _apiService.get(endpoint: ApiBath.getInventoryItems,queryParameters: {
//       'branchId': LoginData?.branchId,
//       'categoryId':  selectedCategoryItems?['category_id'] ?? categoryId,
//       if(price_master_id !=null)
//         'price_master_id':price_master_id
//     });
//   }
//   // Load categories from the API
//   Future<void> loadInventoryListBasedOnCategory(dynamic categoryId, {dynamic price_master_id=null}) async {
//     try {
//       // notifyListeners();
//       CustomerNotifier customerNotifier = Provider.of<CustomerNotifier>(navigatorKey.currentContext!,listen: false);
//
//       PriceMasterNotifier priceMasterNotifier = Provider.of<PriceMasterNotifier>(navigatorKey.currentContext!,listen: false);
//       final LoginData = await SessionStorageService.getUserInfo();
//       final response = await _apiService.get(endpoint: ApiBath.getInventoryItems,queryParameters: {
//         'branchId': LoginData?.branchId,
//         'categoryId':  selectedCategoryItems?['category_id'] ?? categoryId,
//         if(EnabledWholeSale == true)
//           'price_master_id':priceMasterNotifier.wholeSalePriceKey,
//         if(customerNotifier.selectCustomerToSale['price_master_status'] =='Y')
//         'price_master_id':customerNotifier.selectCustomerToSale['price_master_status'] =='Y' ? customerNotifier.selectCustomerToSale['price_pack']:0
//       });
//       CurrentProductItems=[];
//       CurrentProductItems = (response['data'] as List?)?.cast<Map<String, dynamic>>() ?? [];
//     } catch (e, stackTrace) {
//       ToastificationService.showToast(
//         description: 'Error loading inventory: ${e.toString()}',
//         type: ToastType.danger,
//       );
//       print('Error: $e');
//       print('StackTrace: $stackTrace');
//     } finally {
//       notifyListeners();
//     }
//   }
//   Future<void> getAllInventoryList(dynamic categoryId) async {
//     try {
//       // notifyListeners();
//       PriceMasterNotifier priceMasterNotifier = Provider.of<PriceMasterNotifier>(navigatorKey.currentContext!,listen: false);
//
//       CustomerNotifier customerNotifier = Provider.of<CustomerNotifier>(navigatorKey.currentContext!,listen: false);
//       final LoginData = await SessionStorageService.getUserInfo();
//       final response = await _apiService.get(endpoint: ApiBath.getInventoryItems,queryParameters: {
//         'branchId': LoginData?.branchId,
//         if(EnabledWholeSale == true)
//           'price_master_id':priceMasterNotifier.wholeSalePriceKey,
//         if(customerNotifier.selectCustomerToSale['price_master_status'] =='Y')
//         'price_master_id':customerNotifier.selectCustomerToSale['price_master_status'] =='Y' ? customerNotifier.selectCustomerToSale['price_pack']:0
//       });
//       CurrentAllProductItems=[];
//       CurrentAllProductItems = (response['data'] as List?)?.cast<Map<String, dynamic>>() ?? [];
//     } catch (e, stackTrace) {
//       ToastificationService.showToast(
//         description: 'Error loading inventory: ${e.toString()}',
//         type: ToastType.danger,
//       );
//       print('Error: $e');
//       print('StackTrace: $stackTrace');
//     } finally {
//       notifyListeners();
//     }
//   }
//   Future<void> getUserBranchDetails () async {
//     try {
//      final loggedInUserData = await SessionStorageService.getUserInfo();
//       BranchNotifier branchNotifier = Provider.of<BranchNotifier>(navigatorKey.currentContext!,listen: false);
//       await branchNotifier.loadBranches();
//       final branch = branchNotifier.branches.firstWhere(
//             (customer) => customer['branch_id'] == loggedInUserData?.branchId,
//         orElse: () => {}, // Return an empty map if no customer found
//       );
//       print('branch ${branch}');
//       if(branch.isNotEmpty) {
//         selectedUserBranchDetails=branch;
//       }
//       else {
//         selectedUserBranchDetails={};
//       }
//       }
//
//     catch (e, stackTrace) {
//
//     }
//   }
// }
//

// import 'package:flutter/cupertino.dart';
// import 'package:pos/screens/price_master.dart';
//
// import '../Services/storageService.dart';
// import '../config/apiConfig.dart';
//
// import '../DataStruncture/LoginData.dart';
// import '../Services/apiService.dart';
// import '../Services/toastService.dart';
// import '../firebase_messaging.dart';
// import '../main.dart';
// import '../screens/branchesScreen.dart';
// import '../screens/customer_screen.dart';
// import 'package:provider/provider.dart';
// import 'dart:developer';
// import 'package:firebase_core/firebase_core.dart';
//
// Future<bool> updateDeviceId() async {
//
//
//   try {
//     final response = await ApiService().post(endpoint: '${ApiBath.updateDeviceId}',
//         data: {"device_id":await generateToken()},
//
//         isFormData: false
//
//     );
//
//     if (response['success'] == false) {
//
//       return false;
//     } else {
//
//       return true;
//     }
//   } catch (e,errorStack) {
//     print(e.toString());
//     print(errorStack);
//     return false;
//   } finally {
//   }
// }
// class HomeNotifier extends ChangeNotifier {
//
//   final ApiService _apiService = ApiService();
//   List <EmployeeDetailModel> myProfile = [];
//   List<Map<String, dynamic>> CurrentProductItems = [];
//   List<Map<String, dynamic>> CurrentAllProductItems = [];
//   Map<String, dynamic>? selectedCategoryItems ={};
//   Map<String,dynamic> selectedUserBranchDetails ={};
//   bool EnabledWholeSale =false;
//   bool isFavouriteModeEnabled =false;
//   bool isInitialized =true;
//
//   Future<void> loadMyProfile(String? employee_id, List<EmployeeDetailModel> targetList) async {
//     try {
//       final response = await _apiService.get(
//         endpoint: ApiBath.getEmployee,
//         queryParameters: {'employee_id': employee_id, },
//       );
//       targetList
//         ..clear()
//         ..addAll((response['data'] as List?)
//             ?.map((item) => EmployeeDetailModel.fromJson(item))
//             .toList() ??
//             []);
//     } catch (e,stackTrace) {
//       ToastificationService.showToast(
//         description: 'Error: ${e.toString()}',
//         type: ToastType.danger,
//       );
//       print('Error: $e');
//       print('StackTrace: $stackTrace');
//       targetList.clear(); // Clear the list in case of an error
//     } finally {
//       notifyListeners();
//     }
//   }
//   Future<void> loadInventoryListBasedOnCategoryForCatche(dynamic categoryId, dynamic price_master_id) async {
//     final LoginData = await SessionStorageService.getUserInfo();
//     final response = await _apiService.get(endpoint: ApiBath.getInventoryItems,queryParameters: {
//       'branchId': LoginData?.branchId,
//       'categoryId':  selectedCategoryItems?['category_id'] ?? categoryId,
//       if(price_master_id !=null)
//         'price_master_id':price_master_id
//     });
//   }
//   // Load categories from the API
//   Future<void> loadInventoryListBasedOnCategory(dynamic categoryId, {dynamic price_master_id=null}) async {
//     try {
//       // notifyListeners();
//       CustomerNotifier customerNotifier = Provider.of<CustomerNotifier>(navigatorKey.currentContext!,listen: false);
//
//       PriceMasterNotifier priceMasterNotifier = Provider.of<PriceMasterNotifier>(navigatorKey.currentContext!,listen: false);
//       final LoginData = await SessionStorageService.getUserInfo();
//       final response = await _apiService.get(endpoint: ApiBath.getInventoryItems,queryParameters: {
//         'branchId': LoginData?.branchId,
//         'categoryId':  selectedCategoryItems?['category_id'] ?? categoryId,
//         if( isFavouriteModeEnabled== true)
//           "favourite_item":"yes"
//         else
//           "favourite_item":"no",
//
//         if(EnabledWholeSale == true)
//           'price_master_id':priceMasterNotifier.wholeSalePriceKey,
//         if(customerNotifier.selectCustomerToSale['price_master_status'] =='Y')
//           'price_master_id':customerNotifier.selectCustomerToSale['price_master_status'] =='Y' ? customerNotifier.selectCustomerToSale['price_pack']:0
//       });
//       CurrentProductItems=[];
//       CurrentProductItems = (response['data'] as List?)?.cast<Map<String, dynamic>>() ?? [];
//     } catch (e, stackTrace) {
//       ToastificationService.showToast(
//         description: 'Error loading inventory: ${e.toString()}',
//         type: ToastType.danger,
//       );
//       print('Error: $e');
//       print('StackTrace: $stackTrace');
//     } finally {
//       notifyListeners();
//     }
//   }
//   Future<void> getAllInventoryList(dynamic categoryId) async {
//     try {
//       // notifyListeners();
//       PriceMasterNotifier priceMasterNotifier = Provider.of<PriceMasterNotifier>(navigatorKey.currentContext!,listen: false);
//
//       CustomerNotifier customerNotifier = Provider.of<CustomerNotifier>(navigatorKey.currentContext!,listen: false);
//       final LoginData = await SessionStorageService.getUserInfo();
//       final response = await _apiService.get(endpoint: ApiBath.getInventoryItems,queryParameters: {
//         'branchId': LoginData?.branchId,
//         if(EnabledWholeSale == true)
//           'price_master_id':priceMasterNotifier.wholeSalePriceKey,
//         if(customerNotifier.selectCustomerToSale['price_master_status'] =='Y')
//           'price_master_id':customerNotifier.selectCustomerToSale['price_master_status'] =='Y' ? customerNotifier.selectCustomerToSale['price_pack']:0
//       });
//       CurrentAllProductItems=[];
//       CurrentAllProductItems = (response['data'] as List?)?.cast<Map<String, dynamic>>() ?? [];
//     } catch (e, stackTrace) {
//       ToastificationService.showToast(
//         description: 'Error loading inventory: ${e.toString()}',
//         type: ToastType.danger,
//       );
//       print('Error: $e');
//       print('StackTrace: $stackTrace');
//     } finally {
//       notifyListeners();
//     }
//   }
//   Future<void> getUserBranchDetails () async {
//     try {
//       final loggedInUserData = await SessionStorageService.getUserInfo();
//       BranchNotifier branchNotifier = Provider.of<BranchNotifier>(navigatorKey.currentContext!,listen: false);
//       await branchNotifier.loadBranches();
//       final branch = branchNotifier.branches.firstWhere(
//             (customer) => customer['branch_id'] == loggedInUserData?.branchId,
//         orElse: () => {}, // Return an empty map if no customer found
//       );
//       print('branch ${branch}');
//       if(branch.isNotEmpty) {
//         selectedUserBranchDetails=branch;
//       }
//       else {
//         selectedUserBranchDetails={};
//       }
//     }
//
//     catch (e, stackTrace) {
//
//     }
//   }
// }



import 'package:flutter/cupertino.dart';
import 'package:pos/screens/price_master.dart';
import '../Services/storageService.dart';
import '../config/apiConfig.dart';
import '../DataStruncture/LoginData.dart';
import '../Services/apiService.dart';
import '../Services/toastService.dart';
import '../firebase_messaging.dart';
import '../main.dart';
import '../screens/branchesScreen.dart';
import '../screens/customer_screen.dart';
import 'package:provider/provider.dart';
Future<bool> updateFCMTOKEN() async {
  try {
    final response = await ApiService().post(
      endpoint: '${ApiBath.updateFcmToken}',
      data: {"fcm_token": await generateToken()},
      isFormData: false,
    );

    if (response['success'] == false) {
      return false;
    } else {
      return true;
    }
  } catch (e, errorStack) {
    print(e.toString());
    print(errorStack);
    return false;
  } finally {}
}
class HomeNotifier extends ChangeNotifier {
  final ApiService _apiService = ApiService();
  List<EmployeeDetailModel> myProfile = [];
  List<Map<String, dynamic>> CurrentProductItems = [];
  List<Map<String, dynamic>> CurrentAllProductItems = [];
  Map<String, dynamic>? selectedCategoryItems = {};
  Map<String, dynamic>? selectedSubCategory = {};

  Map<String, dynamic> selectedUserBranchDetails = {};
  bool EnabledWholeSale = false;
  bool isFavouriteModeEnabled = false;
  bool isFavouriteButtonEnabled = false;
  bool isInitialized = true;
  bool goToBarcodeScreen = false;
  Map<String, dynamic>? selectedPriceMaster; // New property to store selected Price Master
  List<Map<String, dynamic>> subCategories = [];

  Future<bool> isFavouriteItems(int branchId) async {
    try {
      notifyListeners();
      List<Map<String, dynamic>> favouriteItems = [];
      List<Map<String, dynamic>> _allFavouriteItems = [];
      final params = {
        'branch_id': branchId,
      };

      final response = await _apiService.get(
        endpoint: ApiBath.FavouriteItemList,
        queryParameters: params,
      );

      if (response['success'] == true) {
        final List<dynamic> data = response['data'];
        _allFavouriteItems = List<Map<String, dynamic>>.from(data).map((item) {
          return Map<String, dynamic>.from(item)
            ..putIfAbsent('is_favourite', () => "Yes");
        }).toList();

        favouriteItems = _allFavouriteItems;

        // ✅ Return true if any item has is_favourite == "Yes"
        final hasFavourite = favouriteItems.any((item) =>
        item['is_favourite']?.toString().toLowerCase() == 'yes');

        return hasFavourite;
      } else {
        ToastificationService.showToast(
          description: response['message'] ?? 'Failed to load favourite items',
          type: ToastType.danger,
        );
        return false;
      }
    } catch (e) {
      ToastificationService.showToast(
        description: 'Error loading favourite items: $e',
        type: ToastType.danger,
      );
      return false;
    } finally {
      notifyListeners();
    }
  }

  Future<void> loadMyProfile(String? employee_id, List<EmployeeDetailModel> targetList) async {
    try {
      final response = await _apiService.get(
        endpoint: ApiBath.getEmployee,
        queryParameters: {'employee_id': employee_id},
      );
      targetList
        ..clear()
        ..addAll((response['data'] as List?)?.map((item) => EmployeeDetailModel.fromJson(item)).toList() ?? []);
    } catch (e) {
      targetList.clear();
    } finally {
      notifyListeners();
    }
  }

  // Future<void> loadInventoryListBasedOnCategoryForCatche(dynamic categoryId, dynamic price_master_id, dynamic favourite_item) async {
  //   final LoginData = await SessionStorageService.getUserInfo();
  //   final response = await _apiService.get(
  //     endpoint: ApiBath.getInventoryItems,
  //     queryParameters: {
  //       'branchId': LoginData?.branchId,
  //       'categoryId': selectedCategoryItems?['category_id'] ?? categoryId,
  //       if (price_master_id != null)  'favourite_item':favourite_item,
  //       if (favourite_item != null) 'price_master_id': price_master_id,
  //     },
  //   );
  // }

  Future<void> loadInventoryListBasedOnCategoryForCatche(
    dynamic categoryId, dynamic price_master_id, dynamic favourite_item) async {
  final LoginData = await SessionStorageService.getUserInfo();
  
  // Cache key build பண்ணு
  final cacheKey = 'inv_${LoginData?.branchId}_${categoryId}_${price_master_id}_${favourite_item}';
  
  // Cache-ல இருந்தா API call வேண்டாம் — return பண்ணிடு
  final cached = ApiService().apiCacheBox.get(cacheKey);
  if (cached != null) return;  // ← Already cached, skip!
  
  // இல்லன்னா மட்டும் API call போகட்டும்
  await _apiService.get(
    endpoint: ApiBath.getInventoryItems,
    queryParameters: {
      'branchId': LoginData?.branchId,
      'categoryId': selectedCategoryItems?['category_id'] ?? categoryId,
      if (price_master_id != null) 'favourite_item': favourite_item,
      if (favourite_item != null) 'price_master_id': price_master_id,
    },
  );
}




  Future<void> fetchSalesItems(dynamic categoryId, {dynamic price_master_id,  dynamic subCategoryId, }) async {
    try {
      CustomerNotifier customerNotifier = Provider.of<CustomerNotifier>(navigatorKey.currentContext!, listen: false);
      PriceMasterNotifier priceMasterNotifier = Provider.of<PriceMasterNotifier>(navigatorKey.currentContext!, listen: false);
      final LoginData = await SessionStorageService.getUserInfo();
      final response = await _apiService.get(
        endpoint: ApiBath.getInventoryItems,
        queryParameters: {
          'branchId': LoginData?.branchId,
          'categoryId': selectedCategoryItems?['category_id'] ?? categoryId,
          if (selectedSubCategory != null && selectedSubCategory?['category_id'] != null )
            'sub_category_id': selectedSubCategory?['category_id'], // ✅ CHANGE TO sub_category_id
          if (isFavouriteModeEnabled == true) "favourite_item": "yes" else "favourite_item": "no",
          if (EnabledWholeSale == true) 'price_master_id': priceMasterNotifier.wholeSalePriceKey,
          if (customerNotifier.selectCustomerToSale['price_master_status'] == 'Y')
            'price_master_id': customerNotifier.selectCustomerToSale['price_master_status'] == 'Y'
                ? customerNotifier.selectCustomerToSale['price_pack']
                : 0,

          if (selectedPriceMaster != null) 'price_master_id': selectedPriceMaster!['price_master_id'], // Use selected Price Master
        },
      );
      CurrentProductItems = [];
      CurrentProductItems = (response['data'] as List?)?.cast<Map<String, dynamic>>() ?? [];
    } catch (e) {
    } finally {
      notifyListeners();
    }
  }
  // Future<void> loadInventoryListBasedOnCategory(dynamic categoryId,{dynamic price_master_id, dynamic subCategoryId, }) async {
  //   try {
  //     CustomerNotifier customerNotifier = Provider.of<CustomerNotifier>(navigatorKey.currentContext!, listen: false);
  //     PriceMasterNotifier priceMasterNotifier = Provider.of<PriceMasterNotifier>(navigatorKey.currentContext!, listen: false);
  //     final LoginData = await SessionStorageService.getUserInfo();
  //
  //     final response = await _apiService.get(
  //       endpoint: ApiBath.getInventoryItems,
  //       queryParameters: {
  //         'branchId': LoginData?.branchId,
  //         'categoryId': categoryId,
  //         'sub_category_id': subCategoryId, // ✅ CHANGE TO sub_category_id
  //
  //         // Don't send sub_category_id for main category - backend will return items with no subcategory
  //         if (isFavouriteModeEnabled == true) "favourite_item": "yes" else "favourite_item": "no",
  //         if (EnabledWholeSale == true) 'price_master_id': priceMasterNotifier.wholeSalePriceKey,
  //         if (customerNotifier.selectCustomerToSale['price_master_status'] == 'Y')
  //           'price_master_id': customerNotifier.selectCustomerToSale['price_pack'],
  //         if (selectedPriceMaster != null) 'price_master_id': selectedPriceMaster!['price_master_id'],
  //       },
  //     );
  //
  //     if (response['success'] == true && response['data'] != null) {
  //       List<Map<String, dynamic>> allItems = (response['data'] as List?)?.cast<Map<String, dynamic>>() ?? [];
  //
  //       // ✅ Backend will automatically return main category items when sub_category_id is not sent
  //       CurrentProductItems = allItems;
  //
  //       print('✅ Loaded ${CurrentProductItems.length} main category items for category $categoryId');
  //     } else { //       CurrentProductItems = []; //       print('❌ No main category items found for category $categoryId');
  //     }
  //   } catch (e, stackTrace) {
  //     print('❌ Error loading category inventory: $e');
  //     print('StackTrace: $stackTrace');
  //     CurrentProductItems = [];
  //   } finally {
  //   }
  // }
  Map<String, dynamic>? _currentSubcategory;
  Map<String, dynamic>? get currentSubcategory => _currentSubcategory;
  void setCurrentSubcategory(Map<String, dynamic>? subcategory) {
    _currentSubcategory = subcategory;
  }

  void clearSubcategory() {
    _currentSubcategory = null;
  }
  Future<void> getAllInventoryList(dynamic categoryId) async {
    try {
      PriceMasterNotifier priceMasterNotifier = Provider.of<PriceMasterNotifier>(navigatorKey.currentContext!, listen: false);
      CustomerNotifier customerNotifier = Provider.of<CustomerNotifier>(navigatorKey.currentContext!, listen: false);
      final LoginData = await SessionStorageService.getUserInfo();
      final response = await _apiService.get(
        endpoint: ApiBath.getInventoryItems,
        queryParameters: {
          'branchId': LoginData?.branchId,
          if (EnabledWholeSale == true) 'price_master_id': priceMasterNotifier.wholeSalePriceKey,
          if (customerNotifier.selectCustomerToSale['price_master_status'] == 'Y')
            'price_master_id': customerNotifier.selectCustomerToSale['price_master_status'] == 'Y'
                ? customerNotifier.selectCustomerToSale['price_pack']
                : 0,
          if (selectedPriceMaster != null) 'price_master_id': selectedPriceMaster!['price_master_id'], // Use selected Price Master
        },
      );
      CurrentAllProductItems = [];
      CurrentAllProductItems = (response['data'] as List?)?.cast<Map<String, dynamic>>() ?? [];
    } catch (e) {
    } finally {
      notifyListeners();
    }
  }

  Future<void> getUserBranchDetails() async {
    try {
      final loggedInUserData = await SessionStorageService.getUserInfo();
      BranchNotifier branchNotifier = Provider.of<BranchNotifier>(navigatorKey.currentContext!, listen: false);
      await branchNotifier.loadBranches();
      final branch = branchNotifier.branches.firstWhere(
            (customer) => customer['branch_id'] == loggedInUserData?.branchId,
        orElse: () => {},
      );
      if (branch.isNotEmpty) {
        selectedUserBranchDetails = branch;
      } else {
        selectedUserBranchDetails = {};
      }
    } catch (e) {

    }
  }

  void selectPriceMaster(Map<String, dynamic>? priceMaster) {
    selectedPriceMaster = priceMaster;
    notifyListeners();
  }
  Future<void> loadSubCategories(int? categoryId) async {
    try {
      if (categoryId == null) {
        subCategories = [];
        return;
      }

      final response = await _apiService.get(
        endpoint: ApiBath.getCategories,
        queryParameters: {
          "category_type": "sub",
          "parent_id": categoryId,
          "main_category_id": categoryId
        },
      );

      if (response['success'] == true) {
        subCategories = (response['data'] as List?)?.cast<Map<String, dynamic>>() ?? [];
      } else {
        subCategories = [];
      }
    } catch (e) {
      subCategories = [];
    }
  }
}
