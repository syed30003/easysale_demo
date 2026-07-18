import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import 'package:font_awesome_flutter/font_awesome_flutter.dart';
import '../../config/AppColors.dart';
import '../../widgets/CommonWidget.dart';
import '../../DataStruncture/LoginData.dart';
import '../../Services/storageService.dart';
import 'package:intl/intl.dart';
import '../../widgets/textBoxWidget.dart';
import 'package:pos/config/language_provider.dart';
import '../../Services/apiService.dart';
import '../../config/apiConfig.dart';
import '../../Services/toastService.dart';
import 'package:url_launcher/url_launcher.dart';

class UserLoginStatus {
  final String userId;
  final String userName;
  final String role;
  final bool isActive;
  final String? lastLogin;
  final String status;
  final String employeeId;
  final String branchName;
  final String isTrackingLocation;
  final String currentLat;
  final String currentLng;
  final String? lastLocationUpdatedAt;

  UserLoginStatus({
    required this.userId,
    required this.userName,
    required this.role,
    required this.isActive,
    this.lastLogin,
    required this.status,
    required this.employeeId,
    required this.branchName,
    required this.isTrackingLocation,
    required this.currentLat,
    required this.currentLng,
    this.lastLocationUpdatedAt,
  });

  UserLoginStatus copyWith({
    String? userId,
    String? userName,
    String? role,
    bool? isActive,
    String? lastLogin,
    String? status,
    String? employeeId,
    String? branchName,
    String? isTrackingLocation,
    String? currentLat,
    String? currentLng,
    String? lastLocationUpdatedAt,
  }) {
    return UserLoginStatus(
      userId: userId ?? this.userId,
      userName: userName ?? this.userName,
      role: role ?? this.role,
      isActive: isActive ?? this.isActive,
      lastLogin: lastLogin ?? this.lastLogin,
      status: status ?? this.status,
      employeeId: employeeId ?? this.employeeId,
      branchName: branchName ?? this.branchName,
      isTrackingLocation: isTrackingLocation ?? this.isTrackingLocation,
      currentLat: currentLat ?? this.currentLat,
      currentLng: currentLng ?? this.currentLng,
      lastLocationUpdatedAt: lastLocationUpdatedAt ?? this.lastLocationUpdatedAt,
    );
  }
}

class UserLoginSettingsNotifier extends ChangeNotifier {
  final ApiService _apiService = ApiService();
  List<UserLoginStatus> _users = [];
  bool _isLoading = false;
  String? _selectedBranchId;
  List<Map<String, dynamic>> _branches = [];
  bool _isLoadingBranches = false;

  List<UserLoginStatus> get users => _users;
  bool get isLoading => _isLoading;
  String? get selectedBranchId => _selectedBranchId;
  List<Map<String, dynamic>> get branches => _branches;
  bool get isLoadingBranches => _isLoadingBranches;

  void setSelectedBranchId(String? branchId) {
    _selectedBranchId = branchId;
    notifyListeners();
  }

  Future<void> loadBranches() async {
    try {
      _isLoadingBranches = true;
      notifyListeners();
      final response = await _apiService.get(endpoint: ApiBath.getBranches);
      _branches =
          (response['data'] as List?)?.cast<Map<String, dynamic>>() ?? [];
    } catch (e) {
      // log error
    } finally {
      _isLoadingBranches = false;
      notifyListeners();
    }
  }

  Future<void> loadActiveEmployees({String? branchId}) async {
    try {
      _isLoading = true;
      notifyListeners();

      final loginData = await SessionStorageService.getUserInfo();
      Map<String, dynamic> queryParams = {
        'company_id': loginData?.companyId ?? '',
      };

      if (branchId != null &&
          branchId.isNotEmpty &&
          loginData?.employeeRole == 'Admin') {
        queryParams['branch_id'] = branchId;
        _selectedBranchId = branchId;
      } else if (loginData?.employeeRole != 'Admin' &&
          loginData?.branchId != null) {
        queryParams['branch_id'] = loginData?.branchId;
      }

      final response = await _apiService.get(
        endpoint: ApiBath.activeEmployeeList,
        queryParameters: queryParams,
      );

      if (response case {'success': true, 'data': final List<dynamic> data}) {
        if (data.isEmpty) {
          _users = [];
          notifyListeners();
          return;
        }

        _users = data.map((employee) {
          final Map<String, dynamic> employeeData =
              Map<String, dynamic>.from(employee ?? {});
          final loginStatus = employee['login_status']?.toString() ?? '';

          String? lastLogin;
          final lastLoginStr = employeeData['last_login_time_ist']?.toString();
          if (lastLoginStr != null && lastLoginStr.isNotEmpty) {
            try {
              lastLogin = lastLoginStr;
            } catch (e) {
              // parse error
            }
          }

          final isTrackingLocation =
              employeeData['is_tracking_location']?.toString() ?? 'N';
          final currentLat = employeeData['current_lat']?.toString() ?? '';
          final currentLng = employeeData['current_lng']?.toString() ?? '';
          String? lastLocationUpdatedAt =
              employeeData['last_location_updated_at_ist']?.toString() ?? '';

          return UserLoginStatus(
            userId: employeeData['user_id']?.toString() ?? '',
            userName: employeeData['employee_name']?.toString() ?? 'na'.tr,
            role: employeeData['employee_status']?.toString() ?? 'na'.tr,
            isActive: loginStatus == 'LoggedIn',
            lastLogin: lastLogin,
            status: loginStatus == 'LoggedIn' ? 'Active'.tr : 'Inactive'.tr,
            employeeId: employeeData['employee_id']?.toString() ?? '',
            branchName: employeeData['branch_name']?.toString() ?? '',
            isTrackingLocation: isTrackingLocation,
            currentLat: currentLat,
            currentLng: currentLng,
            lastLocationUpdatedAt: lastLocationUpdatedAt,
          );
        }).toList();
      } else {
        _users = [];
        ToastificationService.showToast(
          description: 'Failed to load employees: ${response['message']}',
          type: ToastType.danger,
        );
      }
    } catch (e) {
      assert(() { return true; }());
      _users = [];
      ToastificationService.showToast(
        description: 'Error loading employees: ${e.toString()}',
        type: ToastType.danger,
      );
    } finally {
      _isLoading = false;
      notifyListeners();
    }
  }

  Future<bool> forceLogout(String userId, String employeeId) async {
    try {
      final loginData = await SessionStorageService.getUserInfo();
      final response = await _apiService.post(
        endpoint: ApiBath.forceLogout,
        data: {
          "selected_employee_user_id": userId,
          "admin_user_id": loginData?.userId ?? '',
          "company_id": loginData?.companyId ?? '',
        },
        queryParameters: {
          "company_id": loginData?.companyId ?? '',
        },
      );

      if (response['success'] == true) {
        final userIndex = _users.indexWhere((user) => user.userId == userId);
        if (userIndex != -1) {
          _users[userIndex] = _users[userIndex].copyWith(
            isActive: false,
            status: "Inactive",
          );
          notifyListeners();
        }
        return true;
      } else {
        return false;
      }
    } catch (e) {
      assert(() { return true; }());
      return false;
    }
  }
}

class UserLoginSettingsScreen extends StatefulWidget {
  @override
  _UserLoginSettingsScreenState createState() =>
      _UserLoginSettingsScreenState();
}

class _UserLoginSettingsScreenState extends State<UserLoginSettingsScreen> {
  UserModel? loggedInUserData;
  bool _isAdmin = false;
  late UserLoginSettingsNotifier _userNotifier;

  @override
  void initState() {
    super.initState();
    _checkUserRole();
  }

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    _userNotifier =
        Provider.of<UserLoginSettingsNotifier>(context, listen: false);
  }

  Future<void> _checkUserRole() async {
    loggedInUserData = await SessionStorageService.getUserInfo();
    setState(() {
      _isAdmin = loggedInUserData?.employeeRole == "Admin";
    });

    if (_isAdmin) {
      await _userNotifier.loadBranches();
      await _userNotifier.loadActiveEmployees();
    } else {
      await _userNotifier.loadActiveEmployees();
    }
  }

  void _openUserLocationOnMap(UserLoginStatus user) {
    _getLatLngFromAddress(user.currentLat, user.currentLng, user.userName);
  }

  Future<void> _getLatLngFromAddress(
      String lat, String lng, String userName) async {
    try {
      if (lat.isEmpty || lng.isEmpty) {
        ToastificationService.showToast(
          description: 'Location data not available for $userName',
          type: ToastType.warning,
        );
        return;
      }

      final double parsedLat = double.tryParse(lat) ?? 0.0;
      final double parsedLng = double.tryParse(lng) ?? 0.0;

      if (parsedLat == 0.0 || parsedLng == 0.0) {
        ToastificationService.showToast(
          description: 'Invalid location coordinates for $userName',
          type: ToastType.warning,
        );
        return;
      }

      final Uri googleMapUrl = Uri.parse(
        'https://www.google.com/maps/dir/?api=1&destination=$parsedLat,$parsedLng&travelmode=driving',
      );

      if (await canLaunchUrl(googleMapUrl)) {
        await launchUrl(googleMapUrl, mode: LaunchMode.externalApplication);
      } else {
        ToastificationService.showToast(
          description: 'Could not open maps application',
          type: ToastType.danger,
        );
      }
    } catch (e) {
      ToastificationService.showToast(
        description: 'Error opening location: ${e.toString()}',
        type: ToastType.danger,
      );
    }
  }

  @override
  Widget build(BuildContext context) {
    if (!_isAdmin) {
      return PublicScaffold(
        title: 'user_login_settings'.tr,
        body: Center(
          child: Column(
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              Icon(
                FontAwesomeIcons.lock,
                size: 64,
                color: AppColors.darkGrey,
              ),
              SizedBox(height: 16),
              Text(
                'access_denied'.tr,
                style: TextStyle(
                  fontSize: 20,
                  fontWeight: FontWeight.bold,
                  color: AppColors.lightGrey,
                ),
              ),
              SizedBox(height: 8),
              Text(
                'admin_only_feature'.tr,
                style: TextStyle(
                  fontSize: 16,
                  color: AppColors.lightGrey,
                ),
                textAlign: TextAlign.center,
              ),
            ],
          ),
        ),
      );
    }

    return PublicScaffold(
      title: 'user_login_settings'.tr,
      body: Column(
        children: [
          if (_isAdmin)
            Consumer<UserLoginSettingsNotifier>(
              builder: (context, userNotifier, child) {
                return Padding(
                  padding: const EdgeInsets.all(16.0),
                  child: CustomDropdown(
                    searchableDropdown: false,
                    labelText: 'select_branch'.tr,
                    value: userNotifier.selectedBranchId,
                    items: [
                      {"id": "", "name": 'all_branches'.tr},
                      ...userNotifier.branches.map((branch) {
                        final branchMap = branch;
                        return {
                          "id": branchMap['branch_id'].toString(),
                          "name": (branchMap['branch_name'] ?? 'Unknown Branch')
                              .toString(),
                        };
                      }).toList(),
                    ],
                    onChanged: (value) async {
                      await userNotifier.loadActiveEmployees(branchId: value);
                    },
                  ),
                );
              },
            ),
          Expanded(
            child: Consumer<UserLoginSettingsNotifier>(
              builder: (context, provider, child) {
                if (provider.isLoading) {
                  return Center(
                      child: CircularProgressIndicator(
                          color: AppColors.primaryDarkColor));
                }
                return _buildUserList(provider);
              },
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildUserList(UserLoginSettingsNotifier provider) {
    if (provider.users.isEmpty) {
      return Center(
        child: Column(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            Icon(
              FontAwesomeIcons.users,
              size: 64,
              color: AppColors.darkGrey,
            ),
            SizedBox(height: 10),
            Text(
              'no_users_found'.tr,
              style: TextStyle(
                fontSize: 18,
                fontWeight: FontWeight.bold,
                color: AppColors.lightGrey,
              ),
            ),
            SizedBox(height: 6),
            Text(
              'no_employees_found'.tr,
              style: TextStyle(
                fontSize: 14,
                color: AppColors.lightGrey,
              ),
            ),
            SizedBox(height: 16),
            ElevatedButton(
              onPressed: () async {
                await provider.loadActiveEmployees(
                    branchId: provider.selectedBranchId);
              },
              child: Text('retry'.tr),
            ),
          ],
        ),
      );
    }

    return Column(
      children: [
        Container(
          padding: EdgeInsets.symmetric(horizontal: 16, vertical: 2),
          decoration: BoxDecoration(
            border: Border(
              bottom: BorderSide(color: AppColors.darkGrey.withOpacity(0.2)),
            ),
          ),
          child: Row(
            children: [
              Text(
                'total_users'.tr,
                style: TextStyle(
                  fontSize: 14,
                  color: AppColors.darkGray,
                ),
              ),
              Text(
                '${provider.users.length}',
                style: TextStyle(
                  fontSize: 14,
                  fontWeight: FontWeight.bold,
                  color: AppColors.primaryDarkColor,
                ),
              ),
              Spacer(),
              Text(
                '${'active_label'.tr}${provider.users.where((user) => user.isActive).length}',
                style: TextStyle(
                  fontSize: 14,
                  color: AppColors.successColor,
                  fontWeight: FontWeight.bold,
                ),
              ),
            ],
          ),
        ),
        Expanded(
          child: ListView.builder(
            padding: EdgeInsets.all(12),
            itemCount: provider.users.length,
            itemBuilder: (context, index) {
              final user = provider.users[index];
              return _buildUserCard(user);
            },
          ),
        ),
      ],
    );
  }

  Widget _buildUserCard(UserLoginStatus user) {
    return Container(
      margin: EdgeInsets.only(bottom: 8),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(12),
        boxShadow: [
          BoxShadow(
            color: Colors.black12,
            blurRadius: 3,
            offset: Offset(0, 6),
          ),
        ],
      ),
      child: Padding(
        padding: EdgeInsets.all(12),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              children: [
                Container(
                  width: 32,
                  height: 32,
                  decoration: BoxDecoration(
                    color: AppColors.primarylight.withOpacity(0.1),
                    shape: BoxShape.circle,
                  ),
                  child: Icon(
                    FontAwesomeIcons.user,
                    color: AppColors.primarylight,
                    size: 14,
                  ),
                ),
                SizedBox(width: 10),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        user.userName,
                        style: TextStyle(
                          fontWeight: FontWeight.bold,
                          fontSize: 14,
                          color: AppColors.primaryDarkColor,
                        ),
                      ),
                      SizedBox(height: 2),
                      Text(
                        user.role,
                        style: TextStyle(
                          color: AppColors.darkGrey,
                          fontSize: 12,
                        ),
                      ),
                    ],
                  ),
                ),
                if (user.isTrackingLocation == 'Y' &&
                    user.currentLat.isNotEmpty &&
                    user.currentLng.isNotEmpty) ...[
                  TextButton.icon(
                    onPressed: () => _openUserLocationOnMap(user),
                    icon: Icon(
                      Icons.directions,
                      size: 14,
                      color: AppColors.primaryDarkColor,
                    ),
                    label: Text(
                      'direction'.tr,
                      style: TextStyle(
                        fontSize: 12,
                        color: AppColors.primaryDarkColor,
                        fontWeight: FontWeight.w600,
                      ),
                    ),
                    style: TextButton.styleFrom(
                      padding: EdgeInsets.symmetric(horizontal: 8, vertical: 4),
                    ),
                  ),
                ],
                Container(
                  padding: EdgeInsets.symmetric(horizontal: 8, vertical: 4),
                  decoration: BoxDecoration(
                    color: user.isActive
                        ? AppColors.successColor.withOpacity(0.1)
                        : AppColors.dangerColor.withOpacity(0.1),
                    borderRadius: BorderRadius.circular(12),
                    border: Border.all(
                      color: user.isActive
                          ? AppColors.successColor
                          : AppColors.dangerColor,
                      width: 1,
                    ),
                  ),
                  child: Row(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      Container(
                        width: 6,
                        height: 6,
                        decoration: BoxDecoration(
                          color: user.isActive
                              ? AppColors.successColor
                              : AppColors.dangerColor,
                          shape: BoxShape.circle,
                        ),
                      ),
                      SizedBox(width: 4),
                      Text(
                        user.status,
                        style: TextStyle(
                          fontSize: 10,
                          fontWeight: FontWeight.bold,
                          color: user.isActive
                              ? AppColors.successColor
                              : AppColors.dangerColor,
                        ),
                      ),
                    ],
                  ),
                ),
              ],
            ),
            SizedBox(height: 8),
            Row(
              children: [
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      if (user.branchName.isNotEmpty) ...[
                        SizedBox(height: 2),
                        Text(
                          '${'branch_label'.tr}${user.branchName}',
                          style: TextStyle(
                            color: AppColors.darkGray,
                            fontSize: 11,
                          ),
                        ),
                      ],
                    ],
                  ),
                ),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        'last_login'.tr,
                        style: TextStyle(
                          fontSize: 11,
                          color: AppColors.darkGrey,
                        ),
                      ),
                      SizedBox(height: 2),
                      Text(
                        user.lastLogin != null
                            ? user.lastLogin!
                            : 'never_logged_in'.tr,
                        style: TextStyle(
                          fontSize: 11,
                          fontWeight: FontWeight.w500,
                          color: AppColors.primaryDarkColor,
                        ),
                      ),
                    ],
                  ),
                ),
              ],
            ),
            if (user.isTrackingLocation == 'Y' &&
                user.lastLocationUpdatedAt != null)
              SizedBox(height: 8),
            Row(
              mainAxisAlignment: MainAxisAlignment.end,
              children: [
                Icon(Icons.location_on_outlined,
                    color: AppColors.darkGrey, size: 12),
                SizedBox(width: 4),
                Text(
                  '${'last_location'.tr}${user.lastLocationUpdatedAt!}',
                  style: TextStyle(
                    fontSize: 10,
                    color: AppColors.darkGray,
                    fontStyle: FontStyle.italic,
                  ),
                ),
              ],
            ),
            SizedBox(height: 8),
            if (user.isActive) ...[
              SizedBox(
                width: double.infinity,
                height: 32,
                child: OutlinedButton(
                  onPressed: () => _showForceLogoutConfirmation(user),
                  style: OutlinedButton.styleFrom(
                    foregroundColor: AppColors.dangerColor,
                    side: BorderSide(color: AppColors.dangerColor),
                    shape: RoundedRectangleBorder(
                      borderRadius: BorderRadius.circular(6),
                    ),
                  ),
                  child: Row(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      Icon(FontAwesomeIcons.signOutAlt, size: 12),
                      SizedBox(width: 6),
                      Text(
                        'force_logout'.tr,
                        style: TextStyle(
                          fontSize: 12,
                          fontWeight: FontWeight.w500,
                        ),
                      ),
                    ],
                  ),
                ),
              ),
            ],
          ],
        ),
      ),
    );
  }

  String _formatDateTime(DateTime dateTime) {
    final now = DateTime.now();
    final difference = now.difference(dateTime);

    if (difference.inMinutes < 1) {
      return 'just_now'.tr;
    } else if (difference.inHours < 1) {
      return '${difference.inMinutes}${'mins_ago'.tr}';
    } else if (difference.inDays < 1) {
      return '${difference.inHours}${'hours_ago'.tr}';
    } else {
      return DateFormat('MMM dd, yyyy - hh:mm a').format(dateTime);
    }
  }

  void _showForceLogoutConfirmation(UserLoginStatus user) {
    showDialog(
      context: context,
      builder: (BuildContext dialogContext) {
        return AlertDialog(
          title: Row(
            children: [
              Icon(
                FontAwesomeIcons.exclamationTriangle,
                color: AppColors.secondaryDarkColor,
              ),
              SizedBox(width: 12),
              Text('force_logout'.tr),
            ],
          ),
          content: Text(
            '${'force_logout_confirm'.tr} ${user.userName}? '
            '${'force_logout_desc'.tr}',
          ),
          actions: [
            TextButton(
              onPressed: () => Navigator.of(dialogContext).pop(),
              child: Text(
                'cancel'.tr,
                style: TextStyle(color: AppColors.darkGrey),
              ),
            ),
            ElevatedButton(
              onPressed: () async {
                Navigator.of(dialogContext).pop();

                showDialog(
                  context: context,
                  barrierDismissible: false,
                  builder: (BuildContext loadingContext) {
                    return Dialog(
                      child: Padding(
                        padding: EdgeInsets.all(20),
                        child: Row(
                          mainAxisSize: MainAxisSize.min,
                          children: [
                            CircularProgressIndicator(),
                            SizedBox(width: 20),
                            Text('${'logging_out'.tr} ${user.userName}...'),
                          ],
                        ),
                      ),
                    );
                  },
                );

                try {
                  bool success = await _userNotifier.forceLogout(
                      user.userId, user.employeeId);

                  Navigator.of(context, rootNavigator: true).pop();

                  if (success) {
                    ToastificationService.showToast(
                      description:
                          '${user.userName} ${'logout_success'.tr}',
                      type: ToastType.success,
                    );
                  } else {
                    ToastificationService.showToast(
                      description:
                          '${'logout_failed'.tr} ${user.userName}. ${'please_try_again'.tr}',
                      type: ToastType.danger,
                    );
                  }
                } catch (e) {
                  Navigator.of(context, rootNavigator: true).pop();
                  ToastificationService.showToast(
                    description: 'Error: ${e.toString()}',
                    type: ToastType.danger,
                  );
                }
              },
              style: ElevatedButton.styleFrom(
                backgroundColor: AppColors.dangerColor,
              ),
              child: Text('force_logout'.tr),
            ),
          ],
        );
      },
    );
  }
}
