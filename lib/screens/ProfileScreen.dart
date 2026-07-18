import 'package:flutter/material.dart';
import 'package:pos/Providers/HomeProvider.dart';
import 'package:pos/config/AssetsPath.dart';
import 'package:pos/config/language_provider.dart';
import 'package:pos/widgets/CommonWidget.dart';
import 'package:pos/widgets/headerWidget.dart';

import '../DataStruncture/LoginData.dart';
import '../Services/storageService.dart';
import 'package:provider/provider.dart';

class ProfileScreen extends StatefulWidget {
  const ProfileScreen({super.key});

  @override
  _ProfileScreenState createState() => _ProfileScreenState();
}

class _ProfileScreenState extends State<ProfileScreen> {
  UserModel? _loginData;
  bool _isLoading = false;

  @override
  void initState() {
    super.initState();
    _loadInit();
  }

  Future<void> _loadInit() async {
    if (!mounted) return;
    setState(() => _isLoading = true);

    _loginData = await SessionStorageService.getUserInfo();
    if (mounted) {
      // No need to call setState just for _loginData, as it's used in the async gap
      final productNotifier = Provider.of<HomeNotifier>(context, listen: false);
      await productNotifier.loadMyProfile(
          '${_loginData?.employeeId ?? ''}', productNotifier.myProfile);
    }

    if (mounted) {
      setState(() => _isLoading = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    // Using a Consumer to rebuild only necessary parts when the provider notifies listeners
    return Consumer<HomeNotifier>(
      builder: (context, homeNotifier, child) {
        final profile =
            homeNotifier.myProfile.isNotEmpty ? homeNotifier.myProfile[0] : null;

        // Use a final list to hold our profile data for the ListView.builder
        final List<Map<String, dynamic>> profileItems = profile == null
            ? []
            : [
                {'type': 'header'},
                {'type': 'title', 'value': 'Personal Details'},
                {'type': 'info', 'label': 'Employee Code', 'value': profile.employeeName},
                {'type': 'info', 'label': 'status'.tr, 'value': profile.employeeStatus},
                {'type': 'info', 'label': 'mobile_number'.tr, 'value': profile.mobileNumber},
                {'type': 'info', 'label': 'Email Address', 'value': profile.emailAddress},
                {'type': 'info', 'label': 'address'.tr, 'value': profile.employeeAddress},
                {'type': 'spacer'},
                {'type': 'title', 'value': 'branch_details'.tr},
                {'type': 'info', 'label': 'branch_name_label'.tr, 'value': profile.branchName},
                {'type': 'info', 'label': 'branch_code'.tr, 'value': profile.branchCode},
                {'type': 'info', 'label': 'Branch Address', 'value': profile.branchName},
                {'type': 'spacer'},
                {'type': 'title', 'value': 'Account Details'},
                {'type': 'info', 'label': 'username'.tr, 'value': _loginData?.username},
                {'type': 'info', 'label': 'status'.tr, 'value': _loginData?.userStatus},
                {'type': 'spacer'},
              ];

        return PublicScaffold(
          appBar:  CustomAppBar2(title: 'my_profile'.tr),
          // Use ListView.builder for performance on long lists
          body: ListView.builder(
            itemCount: profileItems.length,
            itemBuilder: (context, index) {
              final item = profileItems[index];
              switch (item['type']) {
                case 'header':
                  return _ProfileHeader(
                    name: profile?.employeeName,
                    role: profile?.roleName,
                  );
                case 'title':
                  return _SectionTitle(title: item['value']);
                case 'info':
                  return _InfoRow(label: item['label'], value: item['value']);
                case 'spacer':
                  return const SizedBox(height: 20);
                default:
                  return const SizedBox.shrink(); // Return an empty widget for unknown types
              }
            },
          ),
          isLoading: _isLoading,
        );
      },
    );
  }
}

// --- Reusable Widgets Extracted for Clarity and Performance ---

class _ProfileHeader extends StatelessWidget {
  final String? name;
  final String? role;

  const _ProfileHeader({this.name, this.role});

  @override
  Widget build(BuildContext context) {
    // Using const for immutable widgets
    return Container(
      padding: const EdgeInsets.all(20),
      decoration: const BoxDecoration(
        // Use flat color directly
        color: Color(0xFF004D40), // AppColors.primaryDarkColor
        borderRadius: BorderRadius.vertical(bottom: Radius.circular(20)),
      ),
      child: Column(
        children: [
          const CircleAvatar(
            radius: 50,
            backgroundImage: AssetImage(ImagesPath.man),
          ),
          const SizedBox(height: 10),
          Text(
            name ?? 'na'.tr,
            style: const TextStyle(
              fontSize: 22,
              fontWeight: FontWeight.bold,
              color: Colors.white,
            ),
          ),
          const SizedBox(height: 5),
          Text(
            role ?? 'na'.tr,
            style: const TextStyle(fontSize: 16, color: Colors.white70),
          ),
        ],
      ),
    );
  }
}

class _SectionTitle extends StatelessWidget {
  final String title;
  const _SectionTitle({required this.title});

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: 20.0, vertical: 10.0),
      child: Text(
        title,
        style: const TextStyle(
          fontSize: 16,
          fontWeight: FontWeight.bold,
          color: Color(0xFF004D40), // AppColors.primaryDarkColor
        ),
      ),
    );
  }
}

class _InfoRow extends StatelessWidget {
  final String label;
  final String? value;

  const _InfoRow({required this.label, this.value});

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: 20.0, vertical: 8.0),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Expanded(
            flex: 2,
            child: Text(
              '$label:',
              style: const TextStyle(
                fontWeight: FontWeight.bold,
                color: Colors.black87,
                fontSize: 14,
              ),
            ),
          ),
          const SizedBox(width: 10),
          Expanded(
            flex: 3,
            child: Text(
              value ?? 'na'.tr,
              style: const TextStyle(fontSize: 13, color: Colors.black54),
              overflow: TextOverflow.clip,
            ),
          ),
        ],
      ),
    );
  }
}
