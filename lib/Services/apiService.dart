// apiService.dart
import 'package:flutter/material.dart';
import 'package:flutter/foundation.dart';
import 'package:dio/dio.dart';
import 'package:connectivity_plus/connectivity_plus.dart';
import 'package:hive/hive.dart';
import 'package:sqflite/sqflite.dart';
import 'package:path/path.dart';
import 'dart:convert';
import 'package:pos/Services/storageService.dart';
import 'package:pos/Services/toastService.dart';
import 'package:pos/config/apiConfig.dart';

class ApiService {
  static final GlobalKey<NavigatorState> navigatorKey = GlobalKey<NavigatorState>();
  late Dio _dio;
  late Box apiCacheBox;
  late Database pos_data_base;
  Database get getDatabase => pos_data_base;
  // Singleton pattern
  static final ApiService _instance = ApiService._internal();

  factory ApiService() {
    return _instance;
  }

  ApiService._internal() {
    _dio = Dio(
      BaseOptions(
        baseUrl: '${ApiConfig.ApiBaseURL}${ApiConfig.ApiSubPath}',
        headers: {'Content-Type': 'application/json'},
      ),
    );
  }

  Future<void> initServices() async {
    await initHive();
    await initDb();
    // print("ApiService initialized successfully.");
  }

  Future<void> initHive() async {
    if (Hive.isBoxOpen('catcheboxxxxxx')) {
      apiCacheBox = Hive.box('catcheboxxxxxx');
      return;
    }

    apiCacheBox = await Hive.openBox('catcheboxxxxxx');
    // print("Hive initialized with apiCache.");
  }
  Future<void> initDb() async {
    final databasePath = await getDatabasesPath();
    final path = join(databasePath, 'pos_database.db');
    pos_data_base = await openDatabase(
      path,
      version: 2, // <--- Version incremented to 2
      onCreate: (db, version) async {
        // This will only run if the database is being created for the first time
        await db.execute('''
        CREATE TABLE offline_queue (
          id INTEGER PRIMARY KEY AUTOINCREMENT,
          method TEXT NOT NULL,
          endpoint TEXT NOT NULL,
          data TEXT,
          query_parameters TEXT,
          timestamp TEXT NOT NULL,
          reason TEXT
        );
      ''');
        await db.execute('''
      CREATE TABLE users (
        id INTEGER PRIMARY KEY AUTOINCREMENT,
        employee_id TEXT UNIQUE,
        user_data TEXT,
        created_at TEXT
      )
    ''');
      },
      onUpgrade: (db, oldVersion, newVersion) async {
        // This will run when the app is updated and the old database version is 1
        if (oldVersion < 2) {
          await db.execute("ALTER TABLE offline_queue ADD COLUMN reason TEXT;");
        }
      },
    );
    // print("SQLite database initialized and 'offline_queue' table updated.");
  }
  // Inside ApiService, or a new OfflineService class
  Future<num> getQueuedQuantity(int itemId) async {
    final database = await pos_data_base;
    final result = await database.rawQuery('''
    SELECT SUM(json_extract(data, '\$.invoiceItems[0].qty')) as queued_qty
    FROM offline_queue
    WHERE json_extract(data, '\$.invoiceItems[0].inventory_id') = ?
  ''', [itemId]);

    if (result.isNotEmpty && result.first['queued_qty'] != null) {
      return (num.parse(result.first['queued_qty'].toString()));
    }
    return 0;
  }
  // Future<void> initDb() async {
  //   final databasePath = await getDatabasesPath();
  //   final path = join(databasePath, 'pos_database.db');
  //   _database = await openDatabase(
  //     path,
  //     version: 1,
  //     onCreate: (db, version) async {
  //       await db.execute('''
  //       CREATE TABLE offline_queue (
  //         id INTEGER PRIMARY KEY AUTOINCREMENT,
  //         method TEXT NOT NULL,
  //         endpoint TEXT NOT NULL,
  //         data TEXT,
  //         query_parameters TEXT,
  //         timestamp TEXT NOT NULL,
  //         reason TEXT // Add the new reason column
  //       );
  //     ''');
  //     },
  //   );
  //   print("SQLite database initialized and 'offline_queue' table created.");
  // }
  // Future<void> initDb() async {
  //   final databasePath = await getDatabasesPath();
  //   final path = join(databasePath, 'pos_database.db');
  //   _database = await openDatabase(
  //     path,
  //     version: 1,
  //     onCreate: (db, version) async {
  //       await db.execute('''
  //         CREATE TABLE offline_queue (
  //           id INTEGER PRIMARY KEY AUTOINCREMENT,
  //           method TEXT NOT NULL,
  //           endpoint TEXT NOT NULL,
  //           data TEXT,
  //           query_parameters TEXT,
  //           timestamp TEXT NOT NULL
  //         );
  //       ''');
  //     },
  //   );
  //   print("SQLite database initialized and 'offline_queue' table created.");
  // }

  Future<bool> _isOnline() async {
    final List<ConnectivityResult> connectivityResult = await (Connectivity().checkConnectivity());
    return !(connectivityResult.contains(ConnectivityResult.none));
  }

  String _generateCacheKey(String endpoint, Map<String, dynamic>? queryParameters, Map<String, dynamic>? data) {
    // ... (Your existing _generateCacheKey method)
    final String queryParams = queryParameters != null
        ? queryParameters.entries.take(5).map((e) => '${e.key}:${e.value}').join(',')
        : '';
    final String requestBody = data != null
        ? data.entries.take(5).map((e) => '${e.key}:${e.value}').join(',')
        : '';
    final String cacheKeyString = '$endpoint?$queryParams&$requestBody';
    final utf8Bytes = utf8.encode(cacheKeyString);
    final truncatedBytes = utf8Bytes.length > 255 ? utf8Bytes.sublist(0, 255) : utf8Bytes;
    String safeKey;
    try {
      safeKey = utf8.decode(truncatedBytes);
    } catch (_) {
      safeKey = utf8.decode(truncatedBytes.sublist(0, truncatedBytes.length - 1));
    }
    return safeKey;
  }
  Future<void> _queueRequest(String method, String endpoint, dynamic data,
      [Map<String, dynamic>? queryParameters, String? reason]) async {
    final requestData = {
      'method': method,
      'endpoint': endpoint,
      'data': jsonEncode(data),
      'query_parameters': jsonEncode(queryParameters),
      'timestamp': DateTime.now().toIso8601String(),
      'reason': reason, // Add the reason here
    };
    await pos_data_base.insert('offline_queue', requestData,
        conflictAlgorithm: ConflictAlgorithm.replace);
    // print('Request added to offline queue' + (reason != null ? ' Reason: $reason' : ''));
  }

  Future<void> syncOfflineRequests() async {
    final LoginData = await SessionStorageService.getUserInfo();
    if (await _isOnline()) {

      // print('Syncing offline requests...');
      // Query the database, ordering by 'method' to prioritize POST requests,
      // and then by 'timestamp' for chronological order within each method type.
      final List<Map<String, dynamic>> requests = await pos_data_base.query(
          'offline_queue',
          orderBy: "CASE WHEN method = 'POST' THEN 0 ELSE 1 END, timestamp ASC"
      );


      for (var request in requests) {
        try {
          final endpoint = request['endpoint'] as String;
          final data = jsonDecode(request['data'] as String);
          final queryParameters = jsonDecode(request['query_parameters'] as String);

          final requestMethod = request['method'] as String;
          final options = Options(
            method: requestMethod,
            headers: {
              'user-id': LoginData?.userId,
              'company-code': LoginData?.companyCode,
              'x-session-key': LoginData?.sessionKey,
              'Authorization': 'Bearer ${LoginData?.token}'
            },
          );

          final response = await _dio.request(
            endpoint,
            data: requestMethod == 'POST' ? {
              ...?data,
              "user_id": LoginData?.userId,
              "userId": LoginData?.userId
            } : null,
            queryParameters: queryParameters,
            options: options,
          );

          // print('Synced request: $endpoint, Response: ${response.data}');
          final responseData = response.data;

          if (responseData != null && responseData is Map && responseData['authentication'] == false) {
            // print('❌ Authentication failed for ${request['endpoint']}. Keeping request in queue.');

          } else {
            // print('⚠️ Unrecoverable API error for ${request['endpoint']}. Removing request from queue.');
            await pos_data_base.delete('offline_queue', where: 'id = ?', whereArgs: [request['id']]);
          }
          // await pos_data_base.delete('offline_queue', where: 'id = ?', whereArgs: [request['id']]);
        } on DioException catch (e) {
          if (kDebugMode) print('Failed to sync request: ${request['endpoint']}, Error: $e');
        } catch (e) {
          if (kDebugMode) print('Unexpected error during sync: $e');
        }
      }
    }
  }
  Future<void> cacheResponse(String key, dynamic data) async {
    await apiCacheBox.put(key, jsonEncode(data));
    // print("Response cached for key: $key");
  }

  Future<dynamic> getCachedResponse(String key) async {
    final cachedData = apiCacheBox.get(key);
    if (cachedData != null) {
      return jsonDecode(cachedData);
    }
    // print("No cached data found for key: $key");
    return null;
  }

  dynamic _parseResponse(dynamic responseData) {
    if (responseData == null) {
      return {"success": false, "message": "No data available", "data": []};
    }
    if (responseData is String) {
      return jsonDecode(responseData);
    }
    return responseData;
  }


  Future<dynamic> post({
    required String endpoint,
    Map<String, dynamic>? data,
    Map<String, dynamic>? queryParameters,
    Options? options,
    bool isFormData = false,
    bool offline_que = true,
    String? reason, // Add new optional reason parameter
  }) async {
    try {
      final LoginData = await SessionStorageService.getUserInfo();
      options ??= Options();
      options.headers = {
        ...?options.headers,
        'user-id': LoginData?.userId,
        'company-code': LoginData?.companyCode,
        'x-session-key': LoginData?.sessionKey,
        'Authorization': 'Bearer ${LoginData?.token}'
      };

      var requestData = isFormData && data != null
          ? FormData.fromMap({...data, "user_id": LoginData?.userId, "userId": LoginData?.userId})
          : {...?data, "user_id": LoginData?.userId, "userId": LoginData?.userId};

      final cacheKey = _generateCacheKey(endpoint, queryParameters, data, );
      // final cacheKey =  await _queueRequest('POST', endpoint, data, queryParameters, reason);

      if (await _isOnline()) {
        final response = await _dio.post(endpoint, queryParameters: queryParameters, data: requestData, options: options);
        if (response.data is Map<String, dynamic> && response.data['authentication'] == false) {
          await _handleAuthenticationFailure();
          return {"success": false, 'message': 'Authentication failed', 'data': [], 'message_type': 'error'};
        }
        await cacheResponse(cacheKey, response.data);
        return _parseResponse(response.data);
      } else {
        if (offline_que) {
          await _queueRequest('POST', endpoint, data, queryParameters, reason);

          final cachedData = await getCachedResponse(cacheKey);
          if (cachedData != null) {
            return _parseResponse(cachedData);
          }
          return {"success": true, 'message': 'Request queued for offline sync'};
        } else {
          return {"success": false, 'message': 'Device is offline and request queuing is disabled.'};
        }
      }
    } on DioException catch (e) {
      _handleError(e);
      return {"success": false, 'message': '${e.message}', 'data': [], 'message_type': 'error'};
    } catch (e) {
      _handleError(e.toString());
      return {"success": false, 'message': '$e', 'data': [], 'message_type': 'error'};
    }
  }

  Future<dynamic> postPdf({
    required String endpoint,
    Map<String, dynamic>? data,
    Map<String, dynamic>? queryParameters,
    Options? options,
    bool isFormData = false,
    bool expectPdf = true,
  }) async {
    try {
      final LoginData = await SessionStorageService.getUserInfo();
      options ??= Options();
      options.headers = {
        ...?options.headers,
        'user-id': LoginData?.userId,
        'company-code': LoginData?.companyCode,
        'x-session-key': LoginData?.sessionKey,
        'Authorization': 'Bearer ${LoginData?.token}'
      };
      if (expectPdf) {
        options.responseType = ResponseType.bytes;
      }

      var requestData = isFormData && data != null
          ? FormData.fromMap({...data, "user_id": LoginData?.userId, "userId": LoginData?.userId})
          : {...?data, "user_id": LoginData?.userId, "userId": LoginData?.userId};

      if (await _isOnline()) {
        final response = await _dio.post(
          endpoint,
          queryParameters: queryParameters,
          data: requestData,
          options: options,
        );

        if (response.data is List<int>) {
          return response.data;
        } else {
          return {"success": false, 'message': 'Unexpected response format', 'data': [], 'message_type': 'error'};
        }
      } else {
        return {"success": false, 'message': 'Device is offline and PDF requests cannot be queued.'};
      }
    } on DioException catch (e) {
      _handleError(e);
      return {"success": false, 'message': '${e.message}', 'data': [], 'message_type': 'error'};
    } catch (e) {
      _handleError('$e');
      return {"success": false, 'message': '$e', 'data': [], 'message_type': 'error'};
    }
  }

  Future<dynamic> get({
    required String endpoint,
    Map<String, dynamic>? queryParameters,
    Options? options,
  }) async {
    try {
      final LoginData = await SessionStorageService.getUserInfo();
      options ??= Options();
      options.headers = {
        ...?options.headers,
        'user-id': LoginData?.userId,
        'company-code': LoginData?.companyCode,
        'x-session-key': LoginData?.sessionKey,
        'Authorization': 'Bearer ${LoginData?.token}'
      };

      final cacheKey = _generateCacheKey(endpoint, queryParameters, null);

      if (await _isOnline()) {
        final response = await _dio.get(endpoint, queryParameters: queryParameters, options: options);

        if (response.data is Map<String, dynamic> && response.data['authentication'] == false) {
          await _handleAuthenticationFailure();
          return {"success": false, 'message': 'Authentication failed', 'data': [], 'message_type': 'error'};
        }
        await cacheResponse(cacheKey, response.data);
        return _parseResponse(response.data);
      } else {
        await _queueRequest('GET', endpoint, null, queryParameters);
        final cachedData = await getCachedResponse(cacheKey);
        if (cachedData != null) {
          return _parseResponse(cachedData);
        }
        return {"success": true, 'message': 'Request queued for offline sync'};
      }
    } on DioException catch (e) {
      _handleError(e);
      return {"success": false, 'message': '${e.message}', 'data': [], 'message_type': 'error'};
    } catch (e) {
      _handleError(e.toString());
      return {"success": false, 'message': '$e', 'data': [], 'message_type': 'error'};
    }
  }

  void _handleError(dynamic error) {
    if (error is DioException) {
      if (kDebugMode) print('Dio Error: ${error.response?.statusCode} - ${error.message}');
      // ToastificationService.showToast(
      //   description: error.response?.data?['message'] ?? 'An error occurred',
      //   type: ToastType.danger,
      // );
    } else {
      if (kDebugMode) print('Unexpected Error: $error');
    }
  }

  Future<void> _handleAuthenticationFailure() async {
    // Implement your logout/re-authentication logic here
  }
}

// import 'dart:convert';
// import 'package:flutter/cupertino.dart';
// import 'package:pos/Services/storageService.dart';
// import 'package:pos/Services/toastService.dart';
// import 'package:pos/config/apiConfig.dart';
// import 'package:dio/dio.dart';
// import '../Providers/AuthProvider.dart';
// import '../config/Approutes.dart';
// import 'package:connectivity_plus/connectivity_plus.dart';
// import 'package:hive/hive.dart';
// import 'package:path_provider/path_provider.dart';
// import 'package:flutter/material.dart';
// import 'dart:typed_data'; // for byte data handling
// class ApiService {
//   static final GlobalKey<NavigatorState> navigatorKey = GlobalKey<NavigatorState>();
//   late Dio _dio;
//   late Box offlineQueue;
//   late Box apiCacheBox;
//
//   ApiService() {
//     _dio = Dio(
//       BaseOptions(
//         baseUrl: '${ApiConfig.ApiBaseURL}${ApiConfig.ApiSubPath}',
//         headers: {'Content-Type': 'application/json'},
//         // connectTimeout: const Duration(seconds: 10),
//         // receiveTimeout: const Duration(seconds: 10),
//       ),
//     );
//     initHive();
//   }
//
//   // Initialize Hive for caching and offline queue
//   Future<void> initHive() async {
//     final appDir = await getApplicationDocumentsDirectory();
//     Hive.init(appDir.path);
//
//     // Open the offlineQueue and apiCache without clearing data on relaunch
//     offlineQueue = await Hive.openBox('offlineQueueeeee');
//     apiCacheBox = await Hive.openBox('catcheboxxxxxx');
//
//     print("Hive initialized with offlineQueue and apiCache.");
//   }
//
//   // Check if the device is online
//   Future<bool> _isOnline() async {
//     final List<ConnectivityResult> connectivityResult = await (Connectivity().checkConnectivity());
//
//     return  !(connectivityResult.contains(ConnectivityResult.none));
//     ;
//   }
//
//   String _generateCacheKey(String endpoint, Map<String, dynamic>? queryParameters, Map<String, dynamic>? data) {
//     final String queryParams = queryParameters != null
//         ? queryParameters.entries.take(5).map((e) => '${e.key}:${e.value}').join(',')
//         : '';
//
//     final String requestBody = data != null
//         ? data.entries.take(5).map((e) => '${e.key}:${e.value}').join(',')
//         : '';
//
//     final String cacheKeyString = '$endpoint?$queryParams&$requestBody';
//
//     // Encode as UTF-8 bytes to safely count by bytes
//     final utf8Bytes = utf8.encode(cacheKeyString);
//
//     // Truncate to 255 bytes safely
//     final truncatedBytes = utf8Bytes.length > 255 ? utf8Bytes.sublist(0, 255) : utf8Bytes;
//
//     // Decode back to String — this may throw if cut in middle of multibyte character
//     String safeKey;
//     try {
//       safeKey = utf8.decode(truncatedBytes);
//     } catch (_) {
//       // Drop the last character to ensure valid UTF-8
//       safeKey = utf8.decode(truncatedBytes.sublist(0, truncatedBytes.length - 1));
//     }
//
//     return safeKey;
//   }
//
//   Future<void> _queueRequest(String method, String endpoint, dynamic data, [Map<String, dynamic>? queryParameters]) async {
//     if (offlineQueue.isOpen) {
//       final requestData = {
//         'method': method,
//         'endpoint': endpoint,
//         'data': data,
//         'queryParameters': queryParameters,
//         'timestamp': DateTime.now().toIso8601String(),
//       };
//       offlineQueue.add(requestData);
//       print('Request added to offline queue');
//     } else {
//       print('Error: offlineQueue not initialized');
//     }
//   }
//
//   // Sync offline requests when the device is back online
//   Future<void> syncOfflineRequests() async {
//     final LoginData = await SessionStorageService.getUserInfo();
//     // final LoginData = await SessionStorageService.getUserInfo();
//     final companyLoginData = await SessionStorageService.getCompanyUserInfo();
//
//     if (await _isOnline() && offlineQueue.isNotEmpty) {
//       print('Syncing offline requests...');
//       for (var i = 0; i < offlineQueue.length; i++) {
//         final request = offlineQueue.getAt(i) as Map<dynamic, dynamic>;
//
//         try {
//           final endpoint = request['endpoint'] as String;
//           final data = (request['data'] as Map?)?.cast<String, dynamic>();
//           final queryParameters = (request['queryParameters'] as Map?)?.cast<String, dynamic>();
//
//           final response = await _dio.request(
//             endpoint,
//             data: {
//               ...?data,
//               "user_id": LoginData?.userId,
//               "userId": LoginData?.userId
//             },
//             queryParameters: queryParameters,
//             options: Options(
//               method: request['method'] as String,
//               headers: {  'user-id': LoginData?.userId,
//                 'company-code':LoginData?.companyCode,
//                 'x-session-key':LoginData?.sessionKey
//                 // 'company-username':companyLoginData?.companyUserName
//                 , ...?request['headers']?.cast<String, String>()},
//             ),
//           );
//
//           print('Synced request: $endpoint, Response: ${response.data}');
//           offlineQueue.deleteAt(i); // Remove synced request
//         } catch (e) {
//           print('Failed to sync request: ${request['endpoint']}, Error: $e');
//         }
//       }
//     }
//   }
//
//   // Cache response data using Hive
//   Future<void> cacheResponse(String key, dynamic data) async {
//     await apiCacheBox.put(key, jsonEncode(data));
//     print("Response cached for key: $key");
//   }
//
//   // Retrieve cached response from Hive
//   Future<dynamic?> getCachedResponse(String key) async {
//     final cachedData = apiCacheBox.get(key);
//     if (cachedData != null) {
//       return jsonDecode(cachedData);
//     }
//     print("No cached data found for key: $key");
//     return null;
//   }
//
//   // Retrieve cached image (Ensure cached images are loaded correctly)
//   Future<Uint8List?> _getCachedImage(String key) async {
//     final cachedImage = apiCacheBox.get(key);
//     if (cachedImage != null) {
//       return Uint8List.fromList(cachedImage); // Return cached image
//     }
//     print("No cached image found for key: $key");
//     return null;
//   }
//
//   dynamic _parseResponse(dynamic responseData) {
//     if (responseData == null) {
//       print("Response data is null");
//       return {"success": false, "message": "No data available", "data": []};
//     }
//     if (responseData is String) {
//       return jsonDecode(responseData);
//     }
//     return responseData;
//   }
//
//   // POST request with caching and offline queue
//   Future<dynamic?> post({
//     required String endpoint,
//     Map<String, dynamic>? data,
//     Map<String, dynamic>? queryParameters,
//     Options? options,
//     bool isFormData = false,
//   }) async {
//     try {
//       final LoginData = await SessionStorageService.getUserInfo();
//       final companyLoginData = await SessionStorageService.getCompanyUserInfo();
//       options ??= Options();
//       options.headers = {
//         ...?options.headers,
//         'user-id': LoginData?.userId,
//         'company-code':LoginData?.companyCode,
//         'x-session-key':LoginData?.sessionKey
//         // 'company-username':companyLoginData?.companyUserName
//       };
//
//       var requestData = isFormData && data != null
//           ? FormData.fromMap({...data, "user_id": LoginData?.userId, "userId": LoginData?.userId})
//           : {...?data, "user_id": LoginData?.userId, "userId": LoginData?.userId};
//
//       final cacheKey = _generateCacheKey(endpoint, queryParameters, data);
//
//       if (await _isOnline()) {
//         final response = await _dio.post(endpoint, queryParameters: queryParameters, data: requestData, options: options);
//         // if(response.statusCode ==404){
//         //   return {"success": false, 'message': '', 'data': [], 'message_type': 'error'};
//         // }
//         if (response.data is Map<String, dynamic> && response.data['authentication'] == false) {
//           await _handleAuthenticationFailure();
//           return {"success": false, 'message': '', 'data': [], 'message_type': 'error'};
//         }
//         // void showCompanyInactiveWarning() {
//         //   WidgetsBinding.instance.addPostFrameCallback((_) {
//         //     final context = navigatorKey.currentContext;
//         //     if (context != null) {
//         //       ToastificationService.showToast(
//         //         description: 'Your company is not active. Please contact support.',
//         //         type: ToastType.warning,
//         //       );
//         //       showDialog(
//         //         context: context,
//         //         builder: (_) => WelcomeScreenUI(),
//         //       );
//         //     }
//         //   });
//         // }
//
//         //
//         // showCompanyInactiveWarning();
//
//         // Cache the response
//         await cacheResponse(cacheKey, response.data);
//         return _parseResponse(response.data);
//       } else {
//         await _queueRequest('POST', endpoint, data, queryParameters);
//         final cachedData = await getCachedResponse(cacheKey);
//         if (cachedData != null) {
//           return _parseResponse(cachedData);
//         }
//         return {"success": true, 'message': 'Request queued for offline sync'};
//       }
//     } catch (e) {
//       _handleError('$e');
//       return {"success": false, 'message': '$e', 'data': [], 'message_type': 'error'};
//     }
//   }
//   Future<dynamic?> postPdf({
//     required String endpoint,
//     Map<String, dynamic>? data,
//     Map<String, dynamic>? queryParameters,
//     Options? options,
//     bool isFormData = false,
//     bool expectPdf = true, // New flag to indicate if PDF is expected
//   }) async {
//     try {
//       final LoginData = await SessionStorageService.getUserInfo();
//       final companyLoginData = await SessionStorageService.getCompanyUserInfo();
//       options ??= Options();
//       options.headers = {
//         ...?options.headers,
//         'user-id': LoginData?.userId,
//         'company-code':LoginData?.companyCode,
//         'x-session-key':LoginData?.sessionKey
//         // 'company-username':companyLoginData?.companyUserName
//
//       };
//       // If PDF is expected, set responseType to 'bytes' for raw binary data
//       if (expectPdf) {
//         options.responseType = ResponseType.bytes; // Expecting a byte array (PDF)
//       }
//
//       var requestData = isFormData && data != null
//           ? FormData.fromMap({...data, "user_id": LoginData?.userId, "userId": LoginData?.userId})
//           : {...?data, "user_id": LoginData?.userId, "userId": LoginData?.userId};
//
//       if (await _isOnline()) {
//         final response = await _dio.post(
//           endpoint,
//           queryParameters: queryParameters,
//           data: requestData,
//           options: options,
//         );
//
//         // Check if the response is in the expected format (byte data)
//         if (response.data is List<int>) {
//           // Response is a byte array (PDF)
//           return response.data; // Return PDF buffer as List<int> or Uint8List
//         } else {
//           // Handle unexpected response, likely a string (e.g., error message)
//           return {"success": false, 'message': 'Unexpected response format', 'data': [], 'message_type': 'error'};
//         }
//       } else {
//         return {"success": true, 'message': 'Request queued for offline sync'};
//       }
//     } catch (e) {
//       _handleError('$e');
//       return {"success": false, 'message': '$e', 'data': [], 'message_type': 'error'};
//     }
//   }
//
//
//
//
//
//   // GET request with caching and offline queue
//   Future<dynamic?> get({
//     required String endpoint,
//     Map<String, dynamic>? queryParameters,
//     Options? options,
//   }) async {
//     try {
//       final LoginData = await SessionStorageService.getUserInfo();
//       final companyLoginData = await SessionStorageService.getCompanyUserInfo();
//       options ??= Options();
//       options.headers = {
//         ...?options.headers,
//         'user-id': LoginData?.userId,
//         'company-code':LoginData?.companyCode,
//         'x-session-key':LoginData?.sessionKey
//         // 'company-username':companyLoginData?.companyUserName
//
//       };
//
//       final cacheKey = _generateCacheKey(endpoint, queryParameters, null);
//
//       if (await _isOnline()) {
//         final response = await _dio.get(endpoint, queryParameters: queryParameters, options: options);
//
//         if (response.data is Map<String, dynamic> && response.data['authentication'] == false) {
//           await _handleAuthenticationFailure();
//           return {"success": false, 'message': '', 'data': [], 'message_type': 'error'};
//         }
//
//         // Cache the response
//         await cacheResponse(cacheKey, response.data);
//         return _parseResponse(response.data);
//       } else {
//         await _queueRequest('GET', endpoint, null, queryParameters);
//         final cachedData = await getCachedResponse(cacheKey);
//         if (cachedData != null) {
//           return _parseResponse(cachedData);
//         }
//         return {"success": true, 'message': 'Request queued for offline sync'};
//       }
//     } catch (e) {
//       _handleError(e.toString());
//       return {"success": false, 'message': '$e', 'data': [], 'message_type': 'error'};
//     }
//   }
//
//   // Handle errors
//   void _handleError(dynamic error) {
//     if (error is DioError) {
//       print('Dio Error: ${error.response?.statusCode} - ${error.message}');
//       if (error.response?.data != null) {
//         ToastificationService.showToast(
//           description: error.response?.data?['message'] ?? 'An error occurred',
//           type: ToastType.danger,
//         );
//       }
//     } else {
//       print('Unexpected Error: $error');
//     }
//   }
//
//   // Handle authentication failure
//   Future<void> _handleAuthenticationFailure() async {
//
//   }
// }

// import 'dart:convert';
// import 'package:flutter/cupertino.dart';
// import 'package:pos/Services/storageService.dart';
// import 'package:pos/Services/toastService.dart';
// import 'package:pos/config/apiConfig.dart';
// import 'package:dio/dio.dart';
// import '../Providers/AuthProvider.dart';
// import '../config/Approutes.dart';
// import 'package:connectivity_plus/connectivity_plus.dart';
// import 'package:hive/hive.dart';
// import 'package:path_provider/path_provider.dart';
// import 'package:flutter/material.dart';
// import 'dart:typed_data';
// import 'package:sqflite/sqflite.dart';
// import 'package:path/path.dart';
// class ApiService {
//   static final GlobalKey<NavigatorState> navigatorKey = GlobalKey<NavigatorState>();
//   late Dio _dio;
//   late Box apiCacheBox;
//   late Database _database;
//
//   ApiService() {
//     _dio = Dio(
//       BaseOptions(
//         baseUrl: '${ApiConfig.ApiBaseURL}${ApiConfig.ApiSubPath}',
//         headers: {'Content-Type': 'application/json'},
//       ),
//     );
//     initServices();
//   }
//
//   Future<void> initServices() async {
//     await initHive();
//     await initDb();
//     print("ApiService initialized successfully.");
//   }
//
//   // Initialize Hive for caching
//   Future<void> initHive() async {
//     final appDir = await getApplicationDocumentsDirectory();
//     Hive.init(appDir.path);
//     apiCacheBox = await Hive.openBox('catcheboxxxxxx');
//     print("Hive initialized with apiCache.");
//   }
//
//   // Initialize SQLite Database
//   Future<void> initDb() async {
//     final databasePath = await getDatabasesPath();
//     final path = join(databasePath, 'pos_database.db');
//
//     _database = await openDatabase(
//       path,
//       version: 1,
//       onCreate: (db, version) async {
//         await db.execute('''
//           CREATE TABLE offline_queue (
//             id INTEGER PRIMARY KEY AUTOINCREMENT,
//             method TEXT NOT NULL,
//             endpoint TEXT NOT NULL,
//             data TEXT,
//             query_parameters TEXT,
//             timestamp TEXT NOT NULL
//           );
//         ''');
//       },
//     );
//     print("SQLite database initialized and 'offline_queue' table created.");
//   }
//
//   Future<bool> _isOnline() async {
//     final List<ConnectivityResult> connectivityResult = await (Connectivity().checkConnectivity());
//     return !(connectivityResult.contains(ConnectivityResult.none));
//   }
//
//   String _generateCacheKey(String endpoint, Map<String, dynamic>? queryParameters, Map<String, dynamic>? data) {
//     final String queryParams = queryParameters != null
//         ? queryParameters.entries.take(5).map((e) => '${e.key}:${e.value}').join(',')
//         : '';
//     final String requestBody = data != null
//         ? data.entries.take(5).map((e) => '${e.key}:${e.value}').join(',')
//         : '';
//     final String cacheKeyString = '$endpoint?$queryParams&$requestBody';
//     final utf8Bytes = utf8.encode(cacheKeyString);
//     final truncatedBytes = utf8Bytes.length > 255 ? utf8Bytes.sublist(0, 255) : utf8Bytes;
//     String safeKey;
//     try {
//       safeKey = utf8.decode(truncatedBytes);
//     } catch (_) {
//       safeKey = utf8.decode(truncatedBytes.sublist(0, truncatedBytes.length - 1));
//     }
//     return safeKey;
//   }
//
//   Future<void> _queueRequest(String method, String endpoint, dynamic data, [Map<String, dynamic>? queryParameters]) async {
//     final requestData = {
//       'method': method,
//       'endpoint': endpoint,
//       'data': jsonEncode(data),
//       'query_parameters': jsonEncode(queryParameters),
//       'timestamp': DateTime.now().toIso8601String(),
//     };
//     await _database.insert('offline_queue', requestData, conflictAlgorithm: ConflictAlgorithm.replace);
//     print('Request added to offline queue');
//   }
//
//   Future<void> syncOfflineRequests() async {
//     final LoginData = await SessionStorageService.getUserInfo();
//     if (await _isOnline()) {
//       print('Syncing offline requests...');
//       final List<Map<String, dynamic>> requests = await _database.query('offline_queue', orderBy: 'timestamp ASC');
//
//       for (var request in requests) {
//         try {
//           final endpoint = request['endpoint'] as String;
//           final data = jsonDecode(request['data'] as String);
//           final queryParameters = jsonDecode(request['query_parameters'] as String);
//
//           final response = await _dio.request(
//             endpoint,
//             data: {
//               ...?data,
//               "user_id": LoginData?.userId,
//               "userId": LoginData?.userId
//             },
//             queryParameters: queryParameters,
//             options: Options(
//               method: request['method'] as String,
//               headers: {
//                 'user-id': LoginData?.userId,
//                 'company-code': LoginData?.companyCode,
//                 'x-session-key': LoginData?.sessionKey,
//               },
//             ),
//           );
//
//           print('Synced request: $endpoint, Response: ${response.data}');
//           await _database.delete('offline_queue', where: 'id = ?', whereArgs: [request['id']]);
//         } catch (e) {
//           print('Failed to sync request: ${request['endpoint']}, Error: $e');
//         }
//       }
//     }
//   }
//
//
//   Future<void> cacheResponse(String key, dynamic data) async {
//     await apiCacheBox.put(key, jsonEncode(data));
//     print("Response cached for key: $key");
//   }
//
//   Future<dynamic?> getCachedResponse(String key) async {
//     final cachedData = apiCacheBox.get(key);
//     if (cachedData != null) {
//       return jsonDecode(cachedData);
//     }
//     print("No cached data found for key: $key");
//     return null;
//   }
//
//   dynamic _parseResponse(dynamic responseData) {
//     if (responseData == null) {
//       return {"success": false, "message": "No data available", "data": []};
//     }
//     if (responseData is String) {
//       return jsonDecode(responseData);
//     }
//     return responseData;
//   }
//
//   Future<dynamic?> post({
//     required String endpoint,
//     Map<String, dynamic>? data,
//     Map<String, dynamic>? queryParameters,
//     Options? options,
//     bool isFormData = false,
//     bool offline_que = true, // New parameter to control offline queuing
//   }) async {
//     try {
//       final LoginData = await SessionStorageService.getUserInfo();
//       options ??= Options();
//       options.headers = {
//         ...?options.headers,
//         'user-id': LoginData?.userId,
//         'company-code': LoginData?.companyCode,
//         'x-session-key': LoginData?.sessionKey
//       };
//
//       var requestData = isFormData && data != null
//           ? FormData.fromMap({...data, "user_id": LoginData?.userId, "userId": LoginData?.userId})
//           : {...?data, "user_id": LoginData?.userId, "userId": LoginData?.userId};
//
//       final cacheKey = _generateCacheKey(endpoint, queryParameters, data);
//
//       if (await _isOnline()) {
//         final response = await _dio.post(endpoint, queryParameters: queryParameters, data: requestData, options: options);
//         if (response.data is Map<String, dynamic> && response.data['authentication'] == false) {
//           await _handleAuthenticationFailure();
//           return {"success": false, 'message': 'Authentication failed', 'data': [], 'message_type': 'error'};
//         }
//         await cacheResponse(cacheKey, response.data);
//         return _parseResponse(response.data);
//       } else {
//         if (offline_que) {
//           await _queueRequest('POST', endpoint, data, queryParameters);
//           final cachedData = await getCachedResponse(cacheKey);
//           if (cachedData != null) {
//             return _parseResponse(cachedData);
//           }
//           return {"success": true, 'message': 'Request queued for offline sync'};
//         } else {
//           return {"success": false, 'message': 'Device is offline and request queuing is disabled.'};
//         }
//       }
//     } on DioError catch (e) {
//       _handleError(e);
//       return {"success": false, 'message': '${e.message}', 'data': [], 'message_type': 'error'};
//     } catch (e) {
//       _handleError(e.toString());
//       return {"success": false, 'message': '$e', 'data': [], 'message_type': 'error'};
//     }
//   }
//
//   Future<dynamic?> postPdf({
//     required String endpoint,
//     Map<String, dynamic>? data,
//     Map<String, dynamic>? queryParameters,
//     Options? options,
//     bool isFormData = false,
//     bool expectPdf = true,
//   }) async {
//     try {
//       final LoginData = await SessionStorageService.getUserInfo();
//       options ??= Options();
//       options.headers = {
//         ...?options.headers,
//         'user-id': LoginData?.userId,
//         'company-code': LoginData?.companyCode,
//         'x-session-key': LoginData?.sessionKey
//       };
//       if (expectPdf) {
//         options.responseType = ResponseType.bytes;
//       }
//
//       var requestData = isFormData && data != null
//           ? FormData.fromMap({...data, "user_id": LoginData?.userId, "userId": LoginData?.userId})
//           : {...?data, "user_id": LoginData?.userId, "userId": LoginData?.userId};
//
//       if (await _isOnline()) {
//         final response = await _dio.post(
//           endpoint,
//           queryParameters: queryParameters,
//           data: requestData,
//           options: options,
//         );
//
//         if (response.data is List<int>) {
//           return response.data;
//         } else {
//           return {"success": false, 'message': 'Unexpected response format', 'data': [], 'message_type': 'error'};
//         }
//       } else {
//         return {"success": false, 'message': 'Device is offline and PDF requests cannot be queued.'};
//       }
//     } on DioError catch (e) {
//       _handleError(e);
//       return {"success": false, 'message': '${e.message}', 'data': [], 'message_type': 'error'};
//     } catch (e) {
//       _handleError('$e');
//       return {"success": false, 'message': '$e', 'data': [], 'message_type': 'error'};
//     }
//   }
//
//   Future<dynamic?> get({
//     required String endpoint,
//     Map<String, dynamic>? queryParameters,
//     Options? options,
//   }) async {
//     try {
//       final LoginData = await SessionStorageService.getUserInfo();
//       options ??= Options();
//       options.headers = {
//         ...?options.headers,
//         'user-id': LoginData?.userId,
//         'company-code': LoginData?.companyCode,
//         'x-session-key': LoginData?.sessionKey
//       };
//
//       final cacheKey = _generateCacheKey(endpoint, queryParameters, null);
//
//       if (await _isOnline()) {
//         final response = await _dio.get(endpoint, queryParameters: queryParameters, options: options);
//
//         if (response.data is Map<String, dynamic> && response.data['authentication'] == false) {
//           await _handleAuthenticationFailure();
//           return {"success": false, 'message': 'Authentication failed', 'data': [], 'message_type': 'error'};
//         }
//         await cacheResponse(cacheKey, response.data);
//         return _parseResponse(response.data);
//       } else {
//         await _queueRequest('GET', endpoint, null, queryParameters);
//         final cachedData = await getCachedResponse(cacheKey);
//         if (cachedData != null) {
//           return _parseResponse(cachedData);
//         }
//         return {"success": true, 'message': 'Request queued for offline sync'};
//       }
//     } on DioError catch (e) {
//       _handleError(e);
//       return {"success": false, 'message': '${e.message}', 'data': [], 'message_type': 'error'};
//     } catch (e) {
//       _handleError(e.toString());
//       return {"success": false, 'message': '$e', 'data': [], 'message_type': 'error'};
//     }
//   }
//
//   void _handleError(dynamic error) {
//     if (error is DioError) {
//       print('Dio Error: ${error.response?.statusCode} - ${error.message}');
//       ToastificationService.showToast(
//         description: error.response?.data?['message'] ?? 'An error occurred',
//         type: ToastType.danger,
//       );
//     } else {
//       print('Unexpected Error: $error');
//     }
//   }
//
//   Future<void> _handleAuthenticationFailure() async {
//     // Implement your logout/re-authentication logic here
//     // await SessionStorageService.clearUserInfo();
//     // navigatorKey.currentState?.pushNamedAndRemoveUntil(AppRoutes.login, (route) => false);
//   }
// }
