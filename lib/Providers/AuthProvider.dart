import 'package:pos/DataStruncture/LoginData.dart';
import 'package:pos/Services/CommonService.dart';
import 'package:pos/Services/storageService.dart';
import 'package:pos/config/apiConfig.dart';
import 'package:flutter/foundation.dart';
import 'package:pos/config/language_provider.dart';

import '../Services/apiService.dart';
import '../Services/toastService.dart';
import '../firebase_messaging.dart';


class AuthNotifier extends ChangeNotifier {
  final ApiService _apiService = ApiService();


  Future<bool> logoutSession() async {


    try {
      final response = await _apiService.post(endpoint: '${ApiBath.logoutSession}',

          isFormData: false

      );
      if (response['success'] == false) {
        ToastificationService.showToast( description: response['message'],type: ToastType.warning);
        // Handle successful login
        return false;
      } else {
        // if(type !=null  && type == 'password' && type =='verifyotp') {
        // SessionStorageService.saveUserInfo(
        //     UserModel.fromJson(response['data']));

        // // }
        // SessionStorageService.saveUserCredentials(
        //     UserCredentials(username: username, password: password));
        // ToastificationService.showToast(title: 'Error', description: '${response['message']}');
        return true;
      }
    } catch (e,errorStack) {
      ToastificationService.showToast( description: e.toString(),type: ToastType.danger);

      if (kDebugMode) {
        print(e.toString());
        print(errorStack);
      }
      return false;
    } finally {
      notifyListeners();
    }
  }
  Future<bool> companyLogin({required String username, required String password, String? type}) async {
    try {
      final response = await _apiService.post(
        endpoint: ApiBath.companylogin,
        data: {
          'username': username,
          'safety_pin': password,
          'device_id': await generateToken(),
        },
        isFormData: false,
      );

      if (response['success'] == false) {
        ToastificationService.showToast(description: response['message'], type: ToastType.warning);
        return false;
      }

      // Save company user info
      SessionStorageService.saveCompanyUserInfo(CompanyUserModel.fromJson(response['data']));

      return true;
    } catch (e, stackTrace) {
      ToastificationService.showToast(description: e.toString(), type: ToastType.danger);
      if (kDebugMode) {
        print(e.toString());
        print(stackTrace);
      }
      return false;
    } finally {
      // notifyListeners(); // This is often not needed for one-off actions unless UI is showing a loading state from this provider
    }
  }
  Future<bool> getCurrentUser() async {
    try {
      final userData = await SessionStorageService.getUserInfo();
      if (userData != null) {
        final response = await _apiService.get(
          endpoint: ApiBath.findSingleUser,
          queryParameters: {
            'username': userData.userId,
            // 'device_id': await Commonservice.getDeviceId(),
          },
          // isFormData: false,
        );


        if (response['success'] == true) {
          // Save user info
          await SessionStorageService.saveUserInfo(
              UserModel.fromJson(response['data']));
          return true;
        }
      }
      return false;
    } catch (e, stackTrace) {
      // ToastificationService.showToast(description: e.toString(), type: ToastType.danger);
      if (kDebugMode) {
        print(e.toString());
        print(stackTrace);
      }
      return false;
    } finally {
      // notifyListeners();
    }
  }
  Future<bool> login({required String username, required String password, String? type}) async {
    try {
      final response = await _apiService.post(
        endpoint: ApiBath.login,
        data: {
          'username': username,
          'safety_pin': password,
          'device_id': await Commonservice.getDeviceId(),
        },
        isFormData: false,
      );

      if (response['success'] == false) {
        ToastificationService.showToast(description: response['message'], type: ToastType.warning);
        return false;
      }
      if (response['success'] == true) {
        // Save user info
        await SessionStorageService.saveUserInfo(
            UserModel.fromJson(response['data']));
        await SessionStorageService.saveUserCredentials(
            UserCredentials(username: username, password: password));

        return true;
      }
      return false;
    } catch (e, stackTrace) {
      ToastificationService.showToast(description: e.toString(), type: ToastType.danger);
      if (kDebugMode) {
        print(e.toString());
        print(stackTrace);
      }
      return false;
    } finally {
      // notifyListeners(); // Not needed if the UI isn't listening for loading states.
    }
  }

  Future<bool> _checkField({
    required String endpoint,
    required Map<String, dynamic> data,
  }) async {
    try {
      final response = await _apiService.get(
        endpoint: endpoint,
        queryParameters: data,
        // isFormData: true,
      );
      if (response['iserror'] == true) {
        ToastificationService.showToast(
          description: response['message'],
          type: ToastType.warning,
        );
        return false; // Indicating a failure
      }
      return true; // Indicating success
    } catch (e, errorStack) {
      ToastificationService.showToast(
        description: 'Error: ${e}',
        type: ToastType.danger,
      );
      if (kDebugMode) {
        print(e);
        print(errorStack);
      }
      return false; // Indicating a failure
    }
  }
  Future<bool> checkReferralCode(String referralCode) async {
    return await _checkField(
      endpoint: ApiBath.checkReferralCode,
      data: {
        'Referral': referralCode,
      },
    );
  }
  Future<bool> checkMobileNumber(String mobileNumber) async {
    return await _checkField(
      endpoint: ApiBath.checkMobileNumber,
      data: {
        'MobileNo': mobileNumber,
        'RoleId':'2'
      },
    );
  }
  Future<bool> checkEmail(String email) async {
    return await _checkField(
      endpoint: ApiBath.checkEmail,
      data: {
        'email'.tr: email,
      },
    );
  }
  Future<bool> sendForgotPasswordLink(String email) async {
    return await _checkField(
      endpoint: ApiBath.forgotPassword,
      data: {
        'email'.tr: email,
      },
    );
  }
  Future<bool> signUp({
    required String userName,
    required String email,
    required String password,
    required String confirmPassword,
    required String mobileNo,
    required String referral,
    // required String deviceId,
    // required String clientIp,
    // required String countryCode,
  }) async {
    try {
      bool isReferralValid = true;
      if(referral !=""){
         isReferralValid = await checkReferralCode(referral);
      }

      bool isMobileValid = await checkMobileNumber(mobileNo);
      bool isEmailValid = await checkEmail(email);
      if(isReferralValid == true){

      }

      if (isReferralValid && isMobileValid && isEmailValid) {
      } else {
        return false;
      }
      // API request
      final response = await _apiService.get(
        endpoint: ApiBath.login, // Replace with your actual signup API endpoint
        queryParameters: {
          'UserName': userName,
          'email'.tr: email,
          'password'.tr: password,
          'ConfirmPassword': confirmPassword,
          'MobileNo': mobileNo,
          'Referral': referral,
          'device_id': "ABCD",
          'clientIp': "12.2332.34..3.4",
          'country_code': "IN",
        },
        // isFormData: true,
      );

      // Check if there was an error
      if (response['iserror'] == true) {
        ToastificationService.showToast(
          description: response['message'],
          type: ToastType.warning,
        );
        return false; // Return false on error
      } else {
        SessionStorageService.saveUserInfo(
            UserModel.fromJson(response['Data'][0]));
        ToastificationService.showToast(
          description: 'Sign-up successful!',
          type: ToastType.success,
        );
        SessionStorageService.saveUserCredentials(
            UserCredentials(username: email, password: password));
        await login(username: email, password: password);

        return true; // Return true on success
      }
    } catch (e, errorStack) {
      // Handle exceptions
      ToastificationService.showToast(
        description: 'Error: ${e}',
        type: ToastType.danger,
      );
      if (kDebugMode) {
        print(e);
        print(errorStack);
      }
      return false;
    } finally {
      // notifyListeners(); // Not needed if the UI isn't listening for loading states.
    }
  }

}
