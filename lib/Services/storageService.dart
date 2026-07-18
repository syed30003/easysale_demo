// import 'package:flutter_secure_storage/flutter_secure_storage.dart';
// import 'dart:convert';
//
// import '../DataStruncture/LoginData.dart';
//
// class SessionStorageService {
//   static const _storage = FlutterSecureStorage();
//   // static AndroidOptions _getAndroidOptions() {
//   //   return const AndroidOptions(
//   //     encryptedSharedPreferences: true,
//   //   );
//   // }
//   //
//   //
//   // // Create an instance of FlutterSecureStorage with custom options
//   // static  FlutterSecureStorage _storage = FlutterSecureStorage(aOptions: _getAndroidOptions());
//
//   // Predefined keys for session info
//   static const String userInfoKey = 'USER_INFO';
//   static const String userCredentialsKey = 'USER_CREDENTIALS';
//
//   /// Save UserInfo securely
//   static Future<void> saveUserInfo(UserModel userInfo) async {
//     String jsonString = jsonEncode(userInfo.toJson());
//     await _storage.write(key: userInfoKey, value: jsonString);
//   }
//
//   /// Get UserInfo securely
//   static Future<UserModel?> getUserInfo() async {
//     String? jsonString = await _storage.read(key: userInfoKey);
//     if (jsonString != null) {
//       Map<String, dynamic> jsonMap = jsonDecode(jsonString);
//       return UserModel.fromJson(jsonMap);
//     }
//     return null;
//   }
//
//   /// Save UserCredentials securely
//   static Future<void> saveUserCredentials(UserCredentials credentials) async {
//     String jsonString = jsonEncode(credentials.toJson());
//     await _storage.write(key: userCredentialsKey, value: jsonString);
//   }
//
//   /// Get UserCredentials securely
//   static Future<UserCredentials?> getUserCredentials() async {
//     String? jsonString = await _storage.read(key: userCredentialsKey);
//     if (jsonString != null) {
//       Map<String, dynamic> jsonMap = jsonDecode(jsonString);
//       return UserCredentials.fromJson(jsonMap);
//     }
//     return null;
//   }
//
//   /// Remove UserInfo securely
//   static Future<void> removeUserInfo() async {
//     await _storage.delete(key: userInfoKey);
//   }
//
//   /// Remove UserCredentials securely
//   static Future<void> removeUserCredentials() async {
//     await _storage.delete(key: userCredentialsKey);
//   }
//
//   /// Clear all session storage
//   static Future<void> clear() async {
//     await _storage.deleteAll();
//   }
//
//
//
//
//
//   // Predefined key for cart management
//   static const String cartItemsKey = 'CART_ITEMS';
//
//   /// Save or update an item in the cart
//   /// Save or update an item in the cart
//   ///
//   static Future<void> saveCartItem(int itemId, int cartCount) async {
//     // Get existing cart items
//     Map<int, int> cartItems = await getCartItems() ?? {};
//
//     // Add or update the item
//     cartItems[itemId] = cartCount;
//
//     // Convert cart items to Map<String, dynamic> for storage
//     Map<String, dynamic> stringMap = cartItems.map((key, value) => MapEntry(key.toString(), value));
//
//     // Save updated cart items back to storage
//     String jsonString = jsonEncode(stringMap);
//     await _storage.write(key: cartItemsKey, value: jsonString);
//   }
//
//
//   /// Get all cart items
//   /// Get all cart items
//   static Future<Map<int, int>?> getCartItems() async {
//     String? jsonString = await _storage.read(key: cartItemsKey);
//     if (jsonString != null) {
//       Map<String, dynamic> stringMap = jsonDecode(jsonString);
//
//       // Convert keys back to integers
//       return stringMap.map((key, value) => MapEntry(int.parse(key), value as int));
//     }
//     return null;
//   }
//
//
//   /// Remove an item from the cart
//   static Future<void> removeCartItem(int itemId) async {
//   Map<int, int> cartItems = await getCartItems() ?? {};
//
//   // Remove the item if it exists
//   if (cartItems.containsKey(itemId)) {
//   cartItems.remove(itemId);
//   }
//
//   // Save updated cart items back to storage
//   String jsonString = jsonEncode(cartItems.map((key, value) => MapEntry(key.toString(), value)));
//   await _storage.write(key: cartItemsKey, value: jsonString);
//   }
//
//   /// Clear all cart items
//   static Future<void> clearCart() async {
//   await _storage.delete(key: cartItemsKey);
//   }
//
//   /// Update the quantity of an item
//   static Future<void> updateCartItemQuantity(int itemId, int newQuantity) async {
//   if (newQuantity > 0) {
//   // Save updated quantity
//   await saveCartItem(itemId, newQuantity);
//   } else {
//   // Remove item if quantity is 0
//   await removeCartItem(itemId);
//   }
//   }
//
// }

import 'dart:io';

import 'package:hive_flutter/hive_flutter.dart';
import 'package:flutter/foundation.dart';
import 'package:pos/Services/apiService.dart';
import 'dart:convert';
// import 'package:shared_preferences/shared_preferences.dart';
import 'package:sqflite/sqflite.dart';
import 'package:path_provider/path_provider.dart';
import '../DataStruncture/LoginData.dart';

class SessionStorageService {
  static const String userInfoKey = 'USER_INFO';
  static const String companyUserInfoKey = 'COMPANY_USER_INFO';
  static const String userCredentialsKey = 'USER_CREDENTIALS';
  static const String cartItemsKey = 'CART_ITEMS';

  static late Box _box;


  /// Initialize Hive
  static Future<void> init() async {
    // await Hive.initFlutter();
    // await Hive.initFlutter();
    _box = await Hive.openBox('session_box');
  }

  /// Save UserInfo
  static Future<void> saveUserInfo(UserModel userInfo) async {
    String jsonString = jsonEncode(userInfo.toJson());
    await _box.put(userInfoKey, jsonString);
    await FileStorageService.saveUserInfo(userInfo);
  }

  /// Get UserInfo
  static Future<UserModel?> getUserInfo() async {
    String? jsonString = _box.get(userInfoKey);
    if (jsonString != null) {
      Map<String, dynamic> jsonMap = jsonDecode(jsonString);
      return UserModel.fromJson(jsonMap);
    }
    return null;
  }
  static Future<void> saveCompanyUserInfo(CompanyUserModel userInfo) async {
    String jsonString = jsonEncode(userInfo.toJson());
    await _box.put(companyUserInfoKey, jsonString);
  }

  /// Get UserInfo
  static Future<CompanyUserModel?> getCompanyUserInfo() async {
    String? jsonString = _box.get(companyUserInfoKey);
    if (jsonString != null) {
      Map<String, dynamic> jsonMap = jsonDecode(jsonString);
      return CompanyUserModel.fromJson(jsonMap);
    }
    return null;
  }

  /// Save UserCredentials
  static Future<void> saveUserCredentials(UserCredentials credentials) async {
    String jsonString = jsonEncode(credentials.toJson());
    await _box.put(userCredentialsKey, jsonString);
  }

  /// Get UserCredentials
  static Future<UserCredentials?> getUserCredentials() async {
    String? jsonString = _box.get(userCredentialsKey);
    if (jsonString != null) {
      Map<String, dynamic> jsonMap = jsonDecode(jsonString);
      return UserCredentials.fromJson(jsonMap);
    }
    return null;
  }

  /// Remove UserInfo
  static Future<void> removeUserInfo() async {
    await _box.delete(userInfoKey);
  }
  static Future<void> removeCompanyUserInfo() async {
    await _box.delete(companyUserInfoKey);
  }
  /// Remove UserCredentials
  static Future<void> removeUserCredentials() async {
    await _box.delete(userCredentialsKey);
  }

  /// Clear all session data
  static Future<void> clear() async {
    await _box.clear();
    await BackgroundDataService.clearUserInfo();
    await FileStorageService.clearUserInfo();
  }

  /// Save or update a cart item
  /// Save or update a cart item
  static Future<void> saveCartItem(int itemId, int cartCount) async {
    try {
      Map<int, int> cartItems = await getCartItems() ?? {};

      // Add or update the item
      cartItems[itemId] = cartCount;

      // Convert to Map<String, int> before saving
      Map<String, int> stringCartItems =
      cartItems.map((key, value) => MapEntry(key.toString(), value));

      // Save the JSON string to Hive
      await _box.put(cartItemsKey, jsonEncode(stringCartItems));
    }
    catch (e, stackTrace) {
      if (kDebugMode) {
        print('Error in saveCartItem: $e\n$stackTrace');
      }
    }
  }

  /// Remove a cart item
  ///
  static Future<void> removeCartItem(int itemId) async {
    try {
      Map<int, int> cartItems = await getCartItems() ?? {};

      // Remove the item if it exists
      if (cartItems.containsKey(itemId)) {
        cartItems.remove(itemId);
      }

      // Convert to Map<String, int> before saving
      Map<String, int> stringCartItems =
      cartItems.map((key, value) => MapEntry(key.toString(), value));

      // Save the updated JSON string to Hive
      await _box.put(cartItemsKey, jsonEncode(stringCartItems));
    }
    catch (e, stackTrace) {
      if (kDebugMode) {
        print('Error in removeCartItem: $e\n$stackTrace');
      }
    }
  }

  /// Get all cart items
  static Future<Map<int, int>?> getCartItems() async {
    try {
      String? jsonString = _box.get(cartItemsKey);
      if (jsonString != null) {
        Map<String, dynamic> stringMap = jsonDecode(jsonString);
        return stringMap.map((key, value) =>
            MapEntry(int.parse(key), value as int));
      }
      return null;
    }
    catch (e, stackTrace) {
      if (kDebugMode) {
        print('Error in getCartItems: $e\n$stackTrace');
      }
      return null;    }
  }

  /// Remove a cart item
  // static Future<void> removeCartItem(int itemId) async {
  //   Map<int, int> cartItems = await getCartItems() ?? {};
  //   if (cartItems.containsKey(itemId)) {
  //     cartItems.remove(itemId);
  //     await _box.put(cartItemsKey, jsonEncode(cartItems));
  //   }
  // }

  /// Clear all cart items
  static Future<void> clearCart() async {
    await _box.delete(cartItemsKey);
  }

  /// Update cart item quantity
  static Future<void> updateCartItemQuantity(int itemId,
      int newQuantity) async {
    try {
      if (newQuantity > 0) {
        await saveCartItem(itemId, newQuantity);
      } else {
        await removeCartItem(itemId);
      }
    }
    catch (e, stackTrace) {
      if (kDebugMode) {
        print('Error in updateCartItemQuantity: $e\n$stackTrace');
      }
    }
  }
}

// background_data_service.dart

class BackgroundDataService {
// JSON-ஐ string-ஆக save பண்ணும் method
  // JSON-ஐ string-ஆக save பண்ணும் method
  static Future<void> saveUserInfo(UserModel userInfo) async {
    // final db = await _database().database;

    // JSON-ஆக convert பண்ணி string-ல store பண்ணுவோம்
    String jsonString = jsonEncode(userInfo.toJson());

    await ApiService().pos_data_base.insert(
      'users',
      {
        'employee_id': userInfo.employeeId,
        'user_data': jsonString,  // JSON string-ஆக store
        'created_at': DateTime.now().toIso8601String(),
      },
      conflictAlgorithm: ConflictAlgorithm.replace,
    );
  }

  // JSON-ஐ string-ல இருந்து read பண்ணும் method
  static Future<UserModel?> getUserInfo() async {
    final db =await ApiService().pos_data_base;

    final List<Map<String, dynamic>> maps = await db.query('users');

    if (maps.isNotEmpty) {
      String jsonString = maps.first['user_data'];

      // String-ஐ JSON-ஆக convert பண்ணுவோம்
      Map<String, dynamic> jsonMap = jsonDecode(jsonString);
      return UserModel.fromJson(jsonMap);
    }
    return null;
  }

  // Specific employee-க்கு data get பண்ணும் method
  static Future<UserModel?> getUserInfoByEmployeeId(String employeeId) async {
    final db = await  ApiService().pos_data_base;

    final List<Map<String, dynamic>> maps = await db.query(
      'users',
      where: 'employee_id = ?',
      whereArgs: [employeeId],
    );

    if (maps.isNotEmpty) {
      String jsonString = maps.first['user_data'];
      Map<String, dynamic> jsonMap = jsonDecode(jsonString);
      return UserModel.fromJson(jsonMap);
    }
    return null;
  }

  // JSON data-ல specific field get பண்ண
  static Future<String?> getSpecificField(String fieldName) async {
    final userInfo = await getUserInfo();
    if (userInfo != null) {
      Map<String, dynamic> jsonData = userInfo.toJson();
      return jsonData[fieldName]?.toString();
    }
    return null;
  }

  // Table-ஐ clear பண்ண
  static Future<void> clearUserInfo() async {
    final db =await ApiService().pos_data_base;
    await db.delete('users');
  }
}



// File Storage Service for Background Access
class FileStorageService {
  static Future<File> _getUserFile() async {
    final directory = await getApplicationDocumentsDirectory();
    return File('${directory.path}/user_data.json');
  }

  // Save entire UserModel to file
  static Future<void> saveUserInfo(UserModel userInfo) async {
    try {
      final file = await _getUserFile();
      final jsonString = jsonEncode(userInfo.toJson());
      await file.writeAsString(jsonString);
    } catch (e, stackTrace) {
      if (kDebugMode) {
        print('❌ Error saving user data to file: $e\n$stackTrace');
      }
    }
  }

  // Get entire UserModel from file
  static Future<UserModel?> getUserInfo() async {
    try {
      final file = await _getUserFile();
      if (await file.exists()) {
        final jsonString = await file.readAsString();
        final jsonMap = jsonDecode(jsonString);
        return UserModel.fromJson(jsonMap);
      }
      return null;
    } catch (e, stackTrace) {
      if (kDebugMode) {
        print('❌ Error reading user data from file: $e\n$stackTrace');
      }
      return null;
    }
  }

  // Clear data
  static Future<void> clearUserInfo() async {
    try {
      final file = await _getUserFile();
      if (await file.exists()) {
        await file.delete();
      }
    } catch (e, stackTrace) {
      if (kDebugMode) {
        print('❌ Error clearing user file: $e\n$stackTrace');
      }
    }
  }
}