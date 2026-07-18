class UserModel {
  int? userId;
  String? username;
  String? password;
  int? employeeId;
  String? userStatus;
  String? employeeName;
  String? employeeCode;
  String? employeeMobileNumber;
  String? employeeEmailAddress;
  String? employeeStatus;
  String? employeeAddress;
  String? branchName;
  String? branchCode;
  String? branchAddress;
  String? employeeRole;
  dynamic branchId;
  dynamic companyId;
  dynamic companyCode;
  dynamic companyCurrentStatus;
  dynamic sessionKey;
  dynamic token;
  dynamic is_tracking_location;
  UserModel({
    this.userId,
    this.username,
    this.password,
    this.employeeId,
    this.userStatus,
    this.employeeName,
    this.employeeCode,
    this.employeeMobileNumber,
    this.employeeEmailAddress,
    this.employeeStatus,
    this.employeeAddress,
    this.branchName,
    this.branchCode,
    this.branchAddress,
    this.employeeRole,
    this.branchId,
    this.companyId,
    this.companyCode,
    this.companyCurrentStatus,
    this.sessionKey,
    this.token,
    this. is_tracking_location
  });

  // Convert JSON to Model
  factory UserModel.fromJson(Map<String, dynamic> json) {
    return UserModel(
      userId: json['user_id'],
      username: json['username'],
      password: json['password'],
      employeeId: json['employee_id'],
      userStatus: json['user_status'],
      employeeName: json['employee_name'],
      employeeCode: json['employee_code'],
      employeeMobileNumber: json['employee_mobile_number'],
      employeeEmailAddress: json['employee_email_address'],
      employeeStatus: json['employee_status'],
      employeeAddress: json['employee_address'],
      branchName: json['branch_name'],
      branchCode: json['branch_code'],
      branchAddress: json['branch_address'],
      employeeRole: json['employee_role'],
      branchId: json['branch_id'],
      companyCurrentStatus: json['company_current_status'],
      companyCode: json['company_code'],
      companyId: json['company_id'],
      sessionKey: json['session_key'],
      token: json['token'],
        is_tracking_location:json['is_tracking_location'],
    );
  }

  // Convert Model to JSON
  Map<String, dynamic> toJson() {
    return {
      'user_id': userId,
      'username': username,
      'password': password,
      'employee_id': employeeId,
      'user_status': userStatus,
      'employee_name': employeeName,
      'employee_code': employeeCode,
      'employee_mobile_number': employeeMobileNumber,
      'employee_email_address': employeeEmailAddress,
      'employee_status': employeeStatus,
      'employee_address': employeeAddress,
      'branch_name': branchName,
      'branch_code': branchCode,
      'branch_address': branchAddress,
      'employee_role': employeeRole,
      'branch_id':branchId,
      'company_id':companyId,
      'company_code':companyCode,
      'company_current_status':companyCurrentStatus,
      'session_key':sessionKey,
      'token':token,
      'is_tracking_location':is_tracking_location
    };
  }
}


class UserCredentials {
  final String username;
  final String password;

  const UserCredentials({required this.username, required this.password});

  factory UserCredentials.fromJson(Map<String, dynamic> json) {
    return UserCredentials(
      username: json['username'],
      password: json['password'],
    );
  }

  Map<String, dynamic> toJson() {
    return {
      'username': username,
      'password': password,
    };
  }
}



class EmployeeDetailModel {
  dynamic employeeId;
  dynamic employeeName;
  dynamic employeeCode;
  dynamic mobileNumber;
  dynamic emailAddress;
  dynamic employeeAddress;
  dynamic employeeStatus;
  dynamic recordStatus;
  dynamic branchName;
  dynamic branchCode;
  dynamic roleName;
  dynamic branchId;

  // Constructor
  EmployeeDetailModel({
    this.employeeId,
    this.employeeName,
    this.employeeCode,
    this.mobileNumber,
    this.emailAddress,
    this.employeeAddress,
    this.employeeStatus,
    this.recordStatus,
    this.branchName,
    this.branchCode,
    this.roleName,
    this.branchId
  });

  // Factory constructor to create an instance from a map (e.g., JSON)
  factory EmployeeDetailModel.fromJson(Map<String, dynamic> json) {
    return EmployeeDetailModel(
      employeeId: json['employee_id'],
      employeeName: json['employee_name'],
      employeeCode: json['employee_code'],
      mobileNumber: json['mobile_number'],
      emailAddress: json['email_address'],
      employeeAddress: json['employee_address'],
      employeeStatus: json['employee_status'],
      recordStatus: json['record_status'],
      branchName: json['branch_name'],
      branchCode: json['branch_code'],
      roleName: json['role_name'],
      branchId: json['branch_id'],
    );
  }

  // Method to convert the object to a map (e.g., for JSON encoding)
  Map<String, dynamic> toJson() {
    // Add your code here
    return {
      'employee_id': employeeId,
      'employee_name': employeeName,
      'employee_code': employeeCode,
      'mobile_number': mobileNumber,
      'email_address': emailAddress,
      'employee_address': employeeAddress,
      'employee_status': employeeStatus,
      'record_status': recordStatus,
      'branch_name': branchName,
      'branch_code': branchCode,
      'role_name': roleName,
      'branch_id': branchId,
    };

  }
}
class   CompanyUserModel {
  dynamic companyId;
  dynamic companyName;
  dynamic contactPerson;
  dynamic contactPersonEmail;
  dynamic contactPersonMobile;
  dynamic email;
  dynamic phone;
  dynamic logo;
  dynamic companyAddress;
  dynamic panNumber;
  dynamic gstNumber;
  dynamic registrationNumber;
  dynamic countryId;
  dynamic businessTypeId;
  dynamic currentStatus;
  dynamic recordStatus;
  dynamic createdAt;
  dynamic updatedAt;
  dynamic currentPlanId;
  dynamic dbName;
  dynamic companyCode;
  dynamic safetyPin;
  dynamic companyUserId;
  dynamic companyUserName;
  dynamic businessTypeName;
  dynamic businessTypeDescription;
  dynamic countryName;
  dynamic countryCode;
  dynamic isdCode;
  dynamic currencyName;
  dynamic currencyCode;
  dynamic currencySymbol;
  dynamic subscriptionId;
  dynamic planName;
  dynamic planDescription;
  dynamic price;
  dynamic startDate;
  dynamic endDate;
  dynamic paymentStatus;
  dynamic currentPlanStatus;

  CompanyUserModel({
    this.companyId,
    this.companyName,
    this.contactPerson,
    this.contactPersonEmail,
    this.contactPersonMobile,
    this.email,
    this.phone,
    this.logo,
    this.companyAddress,
    this.panNumber,
    this.gstNumber,
    this.registrationNumber,
    this.countryId,
    this.businessTypeId,
    this.currentStatus,
    this.recordStatus,
    this.createdAt,
    this.updatedAt,
    this.currentPlanId,
    this.dbName,
    this.companyCode,
    this.safetyPin,
    this.companyUserId,
    this.companyUserName,
    this.businessTypeName,
    this.businessTypeDescription,
    this.countryName,
    this.countryCode,
    this.isdCode,
    this.currencyName,
    this.currencyCode,
    this.currencySymbol,
    this.subscriptionId,
    this.planName,
    this.planDescription,
    this.price,
    this.startDate,
    this.endDate,
    this.paymentStatus,
    this.currentPlanStatus,
  });

  factory CompanyUserModel.fromJson(Map<String, dynamic> json) {
    return CompanyUserModel(
      companyId: json['company_id'],
      companyName: json['company_name'],
      contactPerson: json['contact_person'],
      contactPersonEmail: json['contact_person_email'],
      contactPersonMobile: json['contact_person_mobile'],
      email: json['email'],
      phone: json['phone'],
      logo: json['logo'],
      companyAddress: json['company_address'],
      panNumber: json['pan_number'],
      gstNumber: json['gst_number'],
      registrationNumber: json['registration_number'],
      countryId: json['country_id'],
      businessTypeId: json['business_type_id'],
      currentStatus: json['current_status'],
      recordStatus: json['record_status'],
      createdAt: json['created_at'],
      updatedAt: json['updated_at'],
      currentPlanId: json['current_plan_id'],
      dbName: json['db_name'],
      companyCode: json['company_code'],
      safetyPin: json['safety_pin'],
      companyUserId: json['company_user_id'],
      companyUserName: json['company_user_name'],
      businessTypeName: json['business_type_name'],
      businessTypeDescription: json['business_type_description'],
      countryName: json['country_name'],
      countryCode: json['country_code'],
      isdCode: json['isd_code'],
      currencyName: json['currency_name'],
      currencyCode: json['currency_code'],
      currencySymbol: json['currency_symbol'],
      subscriptionId: json['subscription_id'],
      planName: json['plan_name'],
      planDescription: json['plan_description'],
      price: json['price'],
      startDate: json['start_date'],
      endDate: json['end_date'],
      paymentStatus: json['payment_status'],
      currentPlanStatus: json['current_plan_status'],
    );
  }

  Map<String, dynamic> toJson() {
    return {
      'company_id': companyId,
      'company_name': companyName,
      'contact_person': contactPerson,
      'contact_person_email': contactPersonEmail,
      'contact_person_mobile': contactPersonMobile,
      'email': email,
      'phone': phone,
      'logo': logo,
      'company_address': companyAddress,
      'pan_number': panNumber,
      'gst_number': gstNumber,
      'registration_number': registrationNumber,
      'country_id': countryId,
      'business_type_id': businessTypeId,
      'current_status': currentStatus,
      'record_status': recordStatus,
      'created_at': createdAt,
      'updated_at': updatedAt,
      'current_plan_id': currentPlanId,
      'db_name': dbName,
      'company_code': companyCode,
      'safety_pin': safetyPin,
      'company_user_id': companyUserId,
      'company_user_name': companyUserName,
      'business_type_name': businessTypeName,
      'business_type_description': businessTypeDescription,
      'country_name': countryName,
      'country_code': countryCode,
      'isd_code': isdCode,
      'currency_name': currencyName,
      'currency_code': currencyCode,
      'currency_symbol': currencySymbol,
      'subscription_id': subscriptionId,
      'plan_name': planName,
      'plan_description': planDescription,
      'price': price,
      'start_date': startDate,
      'end_date': endDate,
      'payment_status': paymentStatus,
      'current_plan_status': currentPlanStatus,
    };
  }
}
