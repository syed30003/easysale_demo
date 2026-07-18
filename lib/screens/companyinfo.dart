import 'package:flutter/material.dart';
import 'package:flutter/foundation.dart';
import '../Services/apiService.dart';
import '../config/apiConfig.dart';
import '../widgets/CommonWidget.dart';
import '../Services/toastService.dart';
import '../widgets/lebelWidget.dart';
import 'package:pos/config/language_provider.dart';

class CompanyInfoNotifier extends ChangeNotifier {
  final ApiService _apiService = ApiService();
  final ValueNotifier<Map<String, dynamic>> companyInfo = ValueNotifier({});
  final ValueNotifier<bool> isLoading = ValueNotifier(false);

  Future<void> loadCompanyInfo() async {
    try {
      isLoading.value = true;
      final response = await _apiService.get(endpoint: ApiBath.companyInfo);

      if (response['success'] == true && response['data'] != null && response['data'].isNotEmpty) {
        companyInfo.value = response['data'][0] as Map<String, dynamic>;
      } else {
        companyInfo.value = {};
        throw Exception(response['message'] ?? 'Failed to load company info');
      }
    } catch (e) {
      if (kDebugMode) {
        print('Error in loadCompanyInfo: $e');
      }
      ToastificationService.showToast(
        description: 'error_loading_company_info'.tr + ': ${e.toString()}',
        type: ToastType.danger,
      );
    } finally {
      isLoading.value = false;
    }
  }
}

class CompanyInfoScreen extends StatefulWidget {
  const CompanyInfoScreen({super.key});

  @override
  _CompanyInfoScreenState createState() => _CompanyInfoScreenState();
}

class _CompanyInfoScreenState extends State<CompanyInfoScreen> {
  late final CompanyInfoNotifier _companyInfoNotifier;

  @override
  void initState() {
    super.initState();
    _companyInfoNotifier = CompanyInfoNotifier();
    WidgetsBinding.instance.addPostFrameCallback((_) {
      _companyInfoNotifier.loadCompanyInfo();
    });
  }

  @override
  Widget build(BuildContext context) {
    return PublicScaffold(
      title: 'company_information'.tr,
      body: ValueListenableBuilder<bool>(
        valueListenable: _companyInfoNotifier.isLoading,
        builder: (context, isLoading, child) {
          if (isLoading) {
            return const Center(child: CircularProgressIndicator());
          }
          return ValueListenableBuilder<Map<String, dynamic>>(
            valueListenable: _companyInfoNotifier.companyInfo,
            builder: (context, companyInfo, child) {
              if (companyInfo.isEmpty) {
                return NoDataFoundScreen(
                  title: 'oops_nothing_here'.tr,
                  message: 'no_data_available'.tr,
                );
              }

              final List<Map<String, dynamic>> sections = [
                {
                  'title': companyInfo['company_name'] ?? 'company_details'.tr,
                  'data': [
                    {'label': 'company_code_label'.tr,        'value': companyInfo['company_code']},
                    {'label': 'address_label'.tr,             'value': companyInfo['company_address']},
                    {'label': 'email_label'.tr,               'value': companyInfo['company_email']},
                    {'label': 'alternative_email_label'.tr,   'value': companyInfo['company_email_alternative']},
                    {'label': 'mobile_label'.tr,              'value': companyInfo['company_mobile_number']},
                    {'label': 'alt_mobile_label'.tr,          'value': companyInfo['company_mobile_alternative']},
                    {'label': 'gst_number_label'.tr,          'value': companyInfo['gst_number']},
                    {'label': 'pan_number_label'.tr,          'value': companyInfo['pan_number']},
                    {'label': 'status_label'.tr,              'value': companyInfo['current_status']},
                  ],
                },
                {
                  'title': 'contact_person'.tr,
                  'data': [
                    {'label': 'name_label'.tr,          'value': companyInfo['contact_person_name']},
                    {'label': 'mobile_label'.tr,        'value': companyInfo['contact_person_mobile_number']},
                    {'label': 'alt_mobile_label'.tr,    'value': companyInfo['contact_person_alternative_mobile']},
                    {'label': 'email_label'.tr,         'value': companyInfo['contact_person_email']},
                    {'label': 'alt_email_label'.tr,     'value': companyInfo['contact_person_alternative_email']},
                    {'label': 'address_label'.tr,       'value': companyInfo['contact_person_address']},
                  ],
                },
                {
                  'title': 'business_details'.tr,
                  'data': [
                    {'label': 'business_type_label'.tr,   'value': companyInfo['business_type_name']},
                    {'label': 'description_label'.tr,     'value': companyInfo['business_description']},
                    {'label': 'state_label'.tr,           'value': '${companyInfo['state_name'] ?? ''} (${companyInfo['state_code'] ?? ''})'},
                  ],
                },
                {
                  'title': 'subscription_details'.tr,
                  'data': [
                    {'label': 'plan_label'.tr,              'value': companyInfo['plan_name']},
                    {'label': 'status_label'.tr,            'value': companyInfo['subscription_status']},
                    {'label': 'start_date_label'.tr,        'value': companyInfo['start_date']?.split('T')[0]},
                    {'label': 'end_date_label'.tr,          'value': companyInfo['end_date']?.split('T')[0]},
                    {'label': 'branches_allowed_label'.tr,  'value': companyInfo['no_of_branches']?.toString()},
                    {'label': 'users_allowed_label'.tr,     'value': companyInfo['no_of_users']?.toString()},
                  ],
                },
              ];

              return ListView.builder(
                padding: const EdgeInsets.symmetric(vertical: 8.0, horizontal: 8.0),
                itemCount: sections.length,
                itemBuilder: (context, index) {
                  final section = sections[index];
                  return _WideCard(
                    title: section['title'],
                    items: section['data'],
                  );
                },
              );
            },
          );
        },
      ),
    );
  }
}

class _InfoRow extends StatelessWidget {
  final String label;
  final String value;

  const _InfoRow({required this.label, required this.value});

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 6.0),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          SizedBox(
            width: 120,
            child: Text(
              label,
              style: const TextStyle(fontWeight: FontWeight.bold, color: Colors.black),
            ),
          ),
          Expanded(
            child: Text(
              value.isNotEmpty ? value : 'na'.tr,
              style: const TextStyle(color: Colors.black87),
            ),
          ),
        ],
      ),
    );
  }
}

class _WideCard extends StatelessWidget {
  final String title;
  final List<Map<String, dynamic>> items;

  const _WideCard({required this.title, required this.items});

  @override
  Widget build(BuildContext context) {
    return Card(
      elevation: 2,
      margin: const EdgeInsets.symmetric(vertical: 8.0),
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(8),
        side: const BorderSide(color: Colors.black26, width: 0.5),
      ),
      child: Padding(
        padding: const EdgeInsets.all(16.0),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(
              title,
              style: const TextStyle(
                fontSize: 18,
                fontWeight: FontWeight.bold,
                color: Color(0xFF1565C0),
              ),
            ),
            const SizedBox(height: 12),
            const Divider(height: 1, color: Colors.black26),
            const SizedBox(height: 12),
            ...items.map((item) => _InfoRow(
                  label: item['label'],
                  value: item['value'] ?? '',
                )),
          ],
        ),
      ),
    );
  }
}