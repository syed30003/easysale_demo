import 'package:flutter/material.dart';
import 'package:flutter/foundation.dart'; // Import kDebugMode
import '../config/AppColors.dart';
import 'package:pos/config/language_provider.dart';

class SubscriptionScreen extends StatelessWidget {
  const SubscriptionScreen({super.key});

  // Form data
  static final _formKey = GlobalKey<FormState>();
  static String _name = '';
  static String _issue = '';
  static String _phone = '';
  static final _subject = ValueNotifier<String?>(null);
  static String _message = '';
  static final _showEnquiryForm = ValueNotifier<bool>(false);

  void _submitForm(BuildContext context) {
    if (_formKey.currentState!.validate()) {
      _formKey.currentState!.save();
      // Simulate form submission
      ScaffoldMessenger.of(context).showSnackBar( SnackBar(
          content: Text('form_submitted'.tr),
          backgroundColor: AppColors.successColor,
        ),
      );
    } else {
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content:  Text('fill_all_fields'.tr),
          backgroundColor: Colors.red,
        ),
      );
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title:  Text(
          'subscription'.tr,
          style: TextStyle(color: Colors.white, fontWeight: FontWeight.bold),
        ),
        centerTitle: true,
        backgroundColor: AppColors.primaryDarkColor, // Use primaryDarkColor for AppBar
        elevation: 0.0, // Use flat design
        iconTheme: const IconThemeData(color: Colors.white),
      ),
      body: ListView.builder(
        padding: const EdgeInsets.all(16.0),
        itemCount: 2, // 1 for plans, 1 for form/button
        itemBuilder: (context, index) {
          if (index == 0) {
            return const _PlanSelection();
          }
          return ValueListenableBuilder<bool>(
            valueListenable: _showEnquiryForm,
            builder: (context, showForm, child) {
              return AnimatedSwitcher(
                duration: const Duration(milliseconds: 300),
                child: showForm
                    ? _EnquiryForm(
                        formKey: _formKey,
                        subjectNotifier: _subject,
                        onSubmit: () => _submitForm(context),
                        onNameSaved: (val) => _name = val ?? '',
                        onIssueSaved: (val) => _issue = val ?? '',
                        onPhoneSaved: (val) => _phone = val ?? '',
                        onMessageSaved: (val) => _message = val ?? '',
                      )
                    : child,
              );
            },
            child: Center(
              key: const ValueKey('enquiryButton'),
              child: ElevatedButton(
                onPressed: () => _showEnquiryForm.value = true,
                style: ElevatedButton.styleFrom(
                  backgroundColor: AppColors.primaryDarkColor,
                ),
                child:  Text(
                  'enquiry_here'.tr,
                  style: TextStyle(
                    fontWeight: FontWeight.bold,
                    color: Colors.white,
                  ),
                ),
              ),
            ),
          );
        },
      ),
    );
  }
}

class _PlanSelection extends StatelessWidget {
  const _PlanSelection();

  @override
  Widget build(BuildContext context) {
    return Container(
      margin: const EdgeInsets.only(bottom: 20.0),
      padding: const EdgeInsets.all(16.0),
      decoration: BoxDecoration(
        border: Border.all(color: AppColors.darkGray),
        borderRadius: BorderRadius.circular(12.0),
      ),
      child: Column(
        children: [
           Text(
            'choose_plan'.tr,
            style: TextStyle(
              fontSize: 18,
              fontWeight: FontWeight.bold,
              color: AppColors.primaryDarkColor,
            ),
            textAlign: TextAlign.center,
          ),
          const SizedBox(height: 16),
          Row(
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              Expanded(
                child: _PlanCard(
                  icon: Icons.calendar_month,
                  title: "1 Month",
                  subtitle: "₹100/month",
                  description:
                      'plan_monthly_desc'.tr,
                  onPressed: () {
                    if (kDebugMode) print("1 Month plan selected");
                  },
                ),
              ),
              const SizedBox(width: 16),
              Expanded(
                child: _PlanCard(
                  icon: Icons.calendar_view_month,
                  title: "3 Months",
                  subtitle: "₹270/3 months",
                  description:
                      'plan_quarterly_desc'.tr,
                  onPressed: () {
                    if (kDebugMode) print("3 Months plan selected");
                  },
                ),
              ),
            ],
          ),
          const SizedBox(height: 16),
          Row(
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              Expanded(
                child: _PlanCard(
                  icon: Icons.calendar_today,
                  title: "1 Year",
                  subtitle: "₹1000/year",
                  description:
                      'plan_yearly_desc'.tr,
                  isSpecialOffer: true,
                  onPressed: () {
                    if (kDebugMode) print("1 Year plan selected");
                  },
                ),
              ),
              const SizedBox(width: 16),
              Expanded(
                child: _PlanCard(
                  icon: Icons.workspace_premium,
                  title: 'plan_professional'.tr,
                  subtitle: "₹5000/lifetime",
                  description:
                      'plan_lifetime_desc'.tr,
                  onPressed: () {
                    if (kDebugMode) print("Professional plan selected");
                  },
                ),
              ),
            ],
          ),
        ],
      ),
    );
  }
}

class _PlanCard extends StatelessWidget {
  const _PlanCard({
    required this.icon,
    required this.title,
    required this.subtitle,
    required this.description,
    this.isSpecialOffer = false,
    required this.onPressed,
  });

  final IconData icon;
  final String title;
  final String subtitle;
  final String description;
  final bool isSpecialOffer;
  final VoidCallback onPressed;

  @override
  Widget build(BuildContext context) {
    return Container(
      decoration: BoxDecoration(
        color: Colors.white,
        border: isSpecialOffer
            ? Border.all(color: Colors.yellow, width: 2)
            : Border.all(color: AppColors.darkGray.withOpacity(0.5)),
        borderRadius: BorderRadius.circular(12.0),
      ),
      padding: const EdgeInsets.all(12.0),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Icon(icon, color: AppColors.primaryDarkColor, size: 20),
              const SizedBox(width: 8),
              Expanded(
                child: Text(
                  title,
                  style: const TextStyle(fontWeight: FontWeight.bold, fontSize: 16),
                  overflow: TextOverflow.ellipsis,
                ),
              ),
            ],
          ),
          const SizedBox(height: 8),
          Text(
            subtitle,
            style: const TextStyle(fontSize: 14, color: AppColors.darkGray),
          ),
          const SizedBox(height: 8),
          Expanded(
            child: Text(
              description,
              style: const TextStyle(
                fontSize: 12,
                fontWeight: FontWeight.bold,
                color: Colors.black,
              ),
            ),
          ),
          const SizedBox(height: 8),
          ElevatedButton(
            onPressed: onPressed,
            style: ElevatedButton.styleFrom(
              backgroundColor: AppColors.primaryDarkColor,
              minimumSize: const Size(double.infinity, 40),
              padding: EdgeInsets.zero,
            ),
            child:  Text(
              'subscribe_now'.tr,
              textAlign: TextAlign.center,
              style: TextStyle(
                fontWeight: FontWeight.bold,
                color: Colors.white,
                fontSize: 12,
              ),
            ),
          ),
        ],
      ),
    );
  }
}

class _EnquiryForm extends StatelessWidget {
  const _EnquiryForm({
    required this.formKey,
    required this.subjectNotifier,
    required this.onSubmit,
    required this.onNameSaved,
    required this.onIssueSaved,
    required this.onPhoneSaved,
    required this.onMessageSaved,
  });

  final GlobalKey<FormState> formKey;
  final ValueNotifier<String?> subjectNotifier;
  final VoidCallback onSubmit;
  final ValueSetter<String?> onNameSaved;
  final ValueSetter<String?> onIssueSaved;
  final ValueSetter<String?> onPhoneSaved;
  final ValueSetter<String?> onMessageSaved;

  @override
  Widget build(BuildContext context) {
    const inputDecoration = InputDecoration(
      labelStyle: TextStyle(color: AppColors.primaryDarkColor),
      border: OutlineInputBorder(),
      isDense: true,
    );

    return Container(
      key: const ValueKey('enquiryForm'),
      padding: const EdgeInsets.all(16.0),
      decoration: BoxDecoration(
        border: Border.all(color: AppColors.darkGray),
        borderRadius: BorderRadius.circular(12.0),
      ),
      child: Column(
        children: [
           Text(
            'contact_us_msg'.tr,
            style: TextStyle(
              fontSize: 16,
              fontWeight: FontWeight.bold,
              color: AppColors.primaryDarkColor,
            ),
            textAlign: TextAlign.center,
          ),
          const SizedBox(height: 16),
          Form(
            key: formKey,
            child: Column(
              children: [
                TextFormField(
                  decoration: inputDecoration.copyWith(labelText: 'name'.tr),
                  validator: (value) =>
                      value!.isEmpty ? 'Name is required'.tr : null,
                  onSaved: onNameSaved,
                ),
                const SizedBox(height: 10),
                TextFormField(
                  decoration: inputDecoration.copyWith(labelText: 'issue'.tr),
                  validator: (value) =>
                      value!.isEmpty ? 'Issue is required' : null,
                  onSaved: onIssueSaved,
                ),
                const SizedBox(height: 10),
                TextFormField(
                  decoration:
                      inputDecoration.copyWith(labelText: 'phone_number'.tr),
                  keyboardType: TextInputType.phone,
                  validator: (value) =>
                      value!.isEmpty ? 'Phone number is required' : null,
                  onSaved: onPhoneSaved,
                ),
                const SizedBox(height: 10),
                ValueListenableBuilder<String?>(
                  valueListenable: subjectNotifier,
                  builder: (context, value, child) {
                    return DropdownButtonFormField<String>(
                      decoration: inputDecoration.copyWith(labelText: 'subject'.tr),
                      initialValue: value,
                      onChanged: (newValue) => subjectNotifier.value = newValue,
                      items: ['Upgrade', 'Downgrade', 'Other']
                          .map((option) =>
                              DropdownMenuItem(value: option, child: Text(option)))
                          .toList(),
                      validator: (value) =>
                          value == null || value.isEmpty ? 'Subject is required' : null,
                    );
                  },
                ),
                const SizedBox(height: 10),
                TextFormField(
                  decoration: inputDecoration.copyWith(labelText: 'message'.tr),
                  maxLines: 3,
                  validator: (value) =>
                      value!.isEmpty ? 'Message is required' : null,
                  onSaved: onMessageSaved,
                ),
                const SizedBox(height: 20),
                ElevatedButton(
                  onPressed: onSubmit,
                  style: ElevatedButton.styleFrom(
                    backgroundColor: AppColors.primaryDarkColor,
                    minimumSize: const Size(double.infinity, 50),
                  ),
                  child:  Text(
                    'submit'.tr,
                    style: TextStyle(
                      fontWeight: FontWeight.bold,
                      color: Colors.white,
                    ),
                  ),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}