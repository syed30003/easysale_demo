import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter/foundation.dart';
import 'package:pos/config/AppColors.dart';
import 'package:dropdown_search/dropdown_search.dart';
import 'package:font_awesome_flutter/font_awesome_flutter.dart';
import 'package:pos/main.dart';
import 'package:pos/widgets/buttonsWidget.dart';
import 'package:pos/config/language_provider.dart';

import '../DataStruncture/LoginData.dart';
import '../screens/branchesScreen.dart';
import '../utils/date_picker_helper.dart';
import 'dialogWidget.dart';
import 'package:intl/intl.dart';
import 'package:provider/provider.dart';
class SearchField extends StatelessWidget {
  final String hintText;
  final ValueChanged<String> onChanged;
  final VoidCallback? onClear;
  final TextEditingController? controller;
  final bool autofocus;
  final List<TextInputFormatter>? inputFormatters;
  final TextStyle? hintStyle;
  final TextStyle? textStyle;
  final EdgeInsetsGeometry? padding;
  final Color? backgroundColor;
  final Color? borderColor;
  final double borderRadius;
  final Widget? prefixIcon;
  final Widget? suffixIcon;

   SearchField({
    Key? key,
    this.hintText = 'Search...',
    required this.onChanged,
    this.onClear,
    this.controller,
    this.autofocus = false,
    this.inputFormatters,
    this.hintStyle,
    this.textStyle,
    this.padding,
    this.backgroundColor,
    this.borderColor,
    this.borderRadius = 8.0,
    this.prefixIcon,
    this.suffixIcon,
  }) : super(key: key);

  @override
  Widget build(BuildContext context) {
    // Use a local controller if none is provided, but this is less ideal for stateless widgets.
    // It's better to always provide a controller from the parent widget.
    final textController = controller ?? TextEditingController();

    return Container(
      // Use  for default padding
      padding: padding ??  EdgeInsets.symmetric(horizontal: 16.0),
      decoration: BoxDecoration(
        // Use flat color, remove gradients/shadows
        color: backgroundColor ?? AppColors.primarylight,
        borderRadius: BorderRadius.circular(borderRadius),
        border: borderColor != null
            ? Border.all(color: borderColor!)
            : null,
      ),
      child: Row(
        children: [
          prefixIcon ??
               Icon(Icons.search, color: Colors.blue),
           SizedBox(width: 8),
          Expanded(
            child: TextField(
              controller: textController,
              onChanged: onChanged,
              autofocus: autofocus,
              inputFormatters: inputFormatters,
              style: textStyle ??  TextStyle(fontSize: 16),
              keyboardType: TextInputType.text,
              textInputAction: TextInputAction.search,
              decoration: InputDecoration(
                hintText: hintText,
                hintStyle: hintStyle ??  TextStyle(color: Colors.black54),
                border: InputBorder.none,
                isDense: true,
                contentPadding:  EdgeInsets.symmetric(vertical: 12),
              ),
            ),
          ),
          // Use ValueListenableBuilder instead of setState to show/hide the clear button
          ValueListenableBuilder<TextEditingValue>(
            valueListenable: textController,
            builder: (context, value, _) {
              if (value.text.isNotEmpty) {
                return IconButton(
                  icon:  Icon(Icons.clear, size: 20),
                  onPressed: () {
                    textController.clear();
                    onChanged('');
                    onClear?.call();
                  },
                  tooltip: 'clear_search'.tr,
                );
              }
              if (suffixIcon != null) {
                return suffixIcon!;
              }
              return  SizedBox.shrink();
            },
          )
        ],
      ),
    );
  }
}
class CustomTextField extends StatelessWidget {
  final String labelText;
  final bool isPassword;
  final TextInputType inputType;
  final Function(String)? onChanged;
  final String? Function(String?)? validator;
  final int? maxLength;
  final TextCapitalization textCapitalization;
  final TextEditingController? controller;
  final int maxLine;

   CustomTextField({
    super.key,
    required this.labelText,
    this.isPassword = false,
    this.inputType = TextInputType.text,
    this.onChanged,
    this.validator,
    this.maxLength,
    this.textCapitalization = TextCapitalization.none,
    this.controller,
    this.maxLine=1
  });

  @override
  Widget build(BuildContext context) {
    return TextFormField(
      controller: controller,
      obscureText: isPassword,
      keyboardType: inputType,
      maxLength: maxLength,
      maxLines: maxLine,
      // minLines: 1,
      textCapitalization: textCapitalization,
      enableInteractiveSelection: true,
      decoration: InputDecoration(
        labelText: labelText,
        // border: OutlineInputBorder(), // `widget` is not available in a StatelessWidget's build method directly. `labelText` is a property of the class itself.
        border: OutlineInputBorder(
          borderRadius: BorderRadius.circular(8.0),
        ),
        enabledBorder: OutlineInputBorder(
          borderRadius: BorderRadius.circular(8.0),
          borderSide:  BorderSide(color: Colors.grey, width: 1.0), // Light border color when enabled
        ),
        focusedBorder: OutlineInputBorder(
          borderRadius: BorderRadius.circular(8.0),
          borderSide:  BorderSide(color: AppColors.primaryDarkColor),
        ),
         // The validation icon logic with setState is removed. AutovalidateMode handles this.
      ),
      onChanged: onChanged,
      validator: validator,
      autovalidateMode: AutovalidateMode.onUserInteraction,
    );
  }
}
class CustomTextField2 extends StatelessWidget {
  final String labelText;
  final String? hintText;
  final TextEditingController controller;
  final TextInputType keyboardType;
  final bool obscureText;
  final IconData? prefixIcon;
  final IconData? suffixIcon;
  final String? Function(String?)? validator;
  final VoidCallback? onSuffixIconPressed;
  final int? maxLength;
  final bool enabled; // Added enabled property
  final Function(String)? onChanged; // Added onChanged property
  final TextCapitalization textCapitalization;
  final bool readOnly;
  final List<TextInputFormatter>? inputFormatters;
  int? maxLine;
   CustomTextField2({
    Key? key,
    required this.labelText,
    this.hintText,
    required this.controller,
    this.keyboardType = TextInputType.text,
    this.obscureText = false,
    this.prefixIcon,
    this.suffixIcon,
    this.validator,
    this.onSuffixIconPressed,
    this.maxLength,
    this.enabled = true, // Default to true to allow editing by default
    this.onChanged, // Default value for onChanged
    this.textCapitalization = TextCapitalization.none,
    this.readOnly = false,
    this.maxLine =1,
    this.inputFormatters = const [],
  }) : super(key: key);

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding:  EdgeInsets.symmetric(vertical: 8.0),
      child: TextFormField(
        maxLines: maxLine,
        controller: controller,
        keyboardType: keyboardType,
        obscureText: obscureText,
        validator: validator,
        maxLength: maxLength,
        enabled: enabled, // Add the enabled property to TextFormField
        onChanged: onChanged,
        autovalidateMode: AutovalidateMode.onUserInteraction,
        textCapitalization: textCapitalization,
        readOnly: readOnly,
        inputFormatters: inputFormatters,
// Pass the onChanged function here
        decoration: InputDecoration(
          labelText: labelText,
          labelStyle:  TextStyle(fontWeight: FontWeight.bold,fontSize: 16),
          hintText: hintText,

          prefixIcon: prefixIcon != null
              ? Icon(prefixIcon, color: AppColors.primaryDarkColor)
              : null,

        suffixIcon: Row(
        mainAxisSize: MainAxisSize.min,
          children: [
            ValueListenableBuilder<TextEditingValue>(
              valueListenable: controller,
              builder: (context, value, child) {
                if (value.text.isNotEmpty && !readOnly && enabled) {
                  return IconButton(
                    icon:  FaIcon(
                      FontAwesomeIcons.circleXmark,
                      color: AppColors.primaryDarkColor,
                    ),
                    onPressed: () {
                        controller.clear(); // Clear the text field
                        onChanged?.call('');
                    },
                  );
                }
                return  SizedBox.shrink();
              },
            ),


            if (suffixIcon != null)
              IconButton(
                icon: FaIcon( // This assumes FaIcon is desired, can be simplified if not needed
                  suffixIcon, // Pass FontAwesome icon here
                  color: Colors.blueAccent,
                ),
                onPressed: enabled ? onSuffixIconPressed : null,
              ),
          ],
        ),

        border: OutlineInputBorder(
            borderRadius: BorderRadius.circular(8.0),
          ),
          enabledBorder: OutlineInputBorder(
            borderRadius: BorderRadius.circular(8.0),
            borderSide:  BorderSide(color: Colors.grey, width: 1.0), // Light border color when enabled
          ),
          focusedBorder: OutlineInputBorder(
            borderRadius: BorderRadius.circular(8.0),
            borderSide:  BorderSide(color: AppColors.primaryDarkColor),
          ),
          disabledBorder: UnderlineInputBorder( // Optional styling for disabled state
            // borderRadius: BorderRadius.circular(8.0),
            borderSide:  BorderSide(color: Colors.grey),

          ),
        ),
      ),
    );
  }
}
class CustomDropdown extends StatelessWidget {
  final String labelText;
  final String? hintText;
  final String? value;
  final List<Map<String, String>> items;
  final void Function(String?)? onChanged;
  final String? Function(String?)? validator;
  final bool searchableDropdown;

  final bool enabled;

   CustomDropdown({
    Key? key,
    required this.labelText,
    this.hintText,
    required this.value,
    required this.items,
    this.onChanged,
    this.validator,
    this.searchableDropdown = false,
    this.enabled = true,
  }) : super(key: key);

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding:  EdgeInsets.symmetric(vertical: 8.0),
      child: searchableDropdown
          ? DropdownSearch<String>(
        items: (filter, ListViewProps)=> items.map((item) => item['name'] ?? '').toList(),
        selectedItem: items.firstWhere(
              (item) => item['id'] == value,
          orElse: () => {'id': '', 'name': ''},
        )['name'] ??
            '',
        decoratorProps: DropDownDecoratorProps(
          decoration: InputDecoration(
            labelText: labelText,
            labelStyle:  TextStyle(fontWeight: FontWeight.bold,fontSize: 16),
            border: OutlineInputBorder(
              borderRadius: BorderRadius.circular(8.0),
            ),
            enabledBorder: OutlineInputBorder(
              borderRadius: BorderRadius.circular(8.0),
              borderSide:  BorderSide(color: Colors.grey, width: 1.0), // Light border color when enabled
            ),
            focusedBorder: OutlineInputBorder(
              borderRadius: BorderRadius.circular(8.0),
              borderSide:  BorderSide(color: AppColors.primaryDarkColor),
            ),
          ),
        ),
        popupProps: PopupProps.menu(
          // title: 'search'.tr,
          showSearchBox: true,
          searchFieldProps: TextFieldProps(
            decoration: InputDecoration(
              labelText: 'search'.tr,
              hintText: 'type_to_search'.tr,
              prefixIcon: Icon(Icons.search),
              border: UnderlineInputBorder(
                // borderRadius: BorderRadius.circular(8),
                // borderSide: BorderSide(color: Colors.blue),
              ),
            ),
          ),
        ),
        onChanged: (selectedName) {
          final selectedItem = items.firstWhere(
                (item) => item['name'] == selectedName,
            orElse: () => {'id': ''},
          );
          onChanged?.call(selectedItem['id']);
        },
        validator: validator,
      )
          : DropdownButtonFormField<String>(
        initialValue: value,
        decoration: InputDecoration(
          labelText: labelText,
          labelStyle:  TextStyle(fontWeight: FontWeight.bold,fontSize: 16),
          hintText: hintText,
          border: OutlineInputBorder(
            borderRadius: BorderRadius.circular(8.0),
          ),
          enabledBorder: OutlineInputBorder(
            borderRadius: BorderRadius.circular(8.0),
            borderSide:  BorderSide(color: Colors.grey, width: 1.0), // Light border color when enabled
          ),
          focusedBorder: OutlineInputBorder(
            borderRadius: BorderRadius.circular(8.0),
            borderSide:  BorderSide(color: AppColors.primaryDarkColor),
          ),
        ),
        items: items.map((item) {
          return DropdownMenuItem<String>(
            value: item['id'],
            child: Text(item['name'] ?? ''),
          );
        }).toList(),
        onChanged: onChanged,
        validator: validator,
      ),
    );
  }
}
class CustomDropdownWithDialog extends StatefulWidget {
  final String labelText;
  final String? hintText;
  final String? value;
  final List<Map<String, String>> items;
  final void Function(String?)? onChanged;
  final String? Function(String?)? validator;
  final String customOptionLabel;

   CustomDropdownWithDialog({
    Key? key,
    required this.labelText,
    this.hintText,
    required this.value,
    required this.items,
    this.onChanged,
    this.validator,
    this.customOptionLabel = "Enter Custom Value", // Default label
  }) : super(key: key);

  @override
  State<CustomDropdownWithDialog> createState() => _CustomDropdownWithDialogState();
}
class _CustomDropdownWithDialogState extends State<CustomDropdownWithDialog> {
  String? _selectedValue;
  bool _isCustomInput = false;
  String? _customValue;
  List<Map<String, String>> _dropdownItems = [];

  @override
  void initState() {
    super.initState();
    _dropdownItems = List<Map<String, String>>.from(widget.items);
    _selectedValue = widget.value;
    _isCustomInput = !_isValueInItems(widget.value);
    _customValue = _isCustomInput ? widget.value : null;

    // If custom value is pre-selected, add it to the list
    if (_isCustomInput && _customValue != null) {
      _dropdownItems.add({'id': _customValue!, 'name': _customValue!});
    }
  }

  bool _isValueInItems(String? value) {
    return _dropdownItems.any((item) => item['id'] == value);
  }
  Future<void> _showCustomInputDialog() async {
    String? tempValue = _customValue;
    bool isSaving = false;
    String? errorMessage;

    await showDialog(
      context: context,
      barrierDismissible: false, // Prevent closing by tapping outside
      builder: (context) {
        return StatefulBuilder(
          builder: (context, setState) {
            return CustomDialog(
              title: widget.customOptionLabel,
              content: Column(
                mainAxisSize: MainAxisSize.min,
                children: [
                  TextField(
                    autofocus: true,
                    decoration: InputDecoration(
                      hintText: 'custom_value'.tr,
                      errorText: errorMessage,
                    ),
                    onChanged: (text) {
                      tempValue = text;
                      setState(() {
                        errorMessage = null;
                      });
                    },
                  ),
                  if (isSaving)
                     Padding(
                      padding: EdgeInsets.only(top: 8.0),
                      child: CircularProgressIndicator(),
                    ),
                ],
              ),
              actions: [
                TextButton(

                  onPressed: () {
                    if (!isSaving) Navigator.of(context).pop();
                  },
                  child:  Text('cancel'.tr),
                ),
                SmallButton(
                  onPressed: isSaving
                      ? ()async {
                    return null;
                  }
                      : () async{
                    if (tempValue == null || tempValue!.isEmpty) {
                      setState(() {
                        errorMessage = 'please_enter_value'.tr;
                      });
                      return;
                    }

                    setState(() {
                      isSaving = true;
                    });

                    // Simulate saving process (e.g., API call)
                    await Future.delayed( Duration(milliseconds: 500), () {
                      setState(() {
                        _customValue = tempValue;
                        _selectedValue = _customValue;
                        _isCustomInput = true;

                        // Add the custom value to the list if not already present
                        if (!_isValueInItems(_customValue)) {
                          _dropdownItems.add({
                            'id': _customValue!,
                            'name': _customValue!,
                          });
                        }
                        isSaving = false;
                      });
                      widget.onChanged?.call(_customValue);
                      if (mounted) Navigator.of(context).pop(); // Close the dialog only after saving
                    });
                  },
                  text: 'okay'.tr,
                ),
              ],
            );
          },
        );
      },
    );
  }

  // Future<void> _showCustomInputDialog() async {
  //   String? tempValue = _customValue;
  //   await showDialog(
  //     context: context,
  //     builder: (context) {
  //
  //       return  CustomDialog(
  //         title: widget.customOptionLabel,
  //         content:
  //         TextField(
  //           autofocus: true,
  //           decoration:  InputDecoration(hintText: 'custom_value'.tr),
  //           onChanged: (text) {
  //             tempValue = text;
  //           },
  //         ),
  //         actions: [
  //           TextButton(
  //             onPressed: () {
  //               Navigator.of(context).pop();
  //             },
  //             child:  Text('cancel'.tr),
  //           ),
  //           SmallButton(
  //             onPressed: () {
  //               setState(() {
  //                 _customValue = tempValue;
  //                 _selectedValue = _customValue;
  //                 _isCustomInput = true;
  //
  //                 // Add the custom value to the list if not already present
  //                 if (!_isValueInItems(_customValue)) {
  //                   _dropdownItems.add({
  //                     'id': _customValue!,
  //                     'name': _customValue!,
  //                   });
  //                 }
  //               });
  //               widget.onChanged?.call(_customValue);
  //               Navigator.of(context).pop();
  //             },
  //             text: 'okay'.tr
  //
  //           ),
  //         ],
  //       );
  //     },
  //   );
  // }

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding:  EdgeInsets.symmetric(vertical: 8.0),
      child: DropdownButtonFormField<String>(
        initialValue: _isCustomInput ? _customValue : _selectedValue,
        decoration: InputDecoration(
          labelText: widget.labelText,
          labelStyle:  TextStyle(fontWeight: FontWeight.bold, fontSize: 16),
          hintText: widget.hintText,
          border: OutlineInputBorder(
            borderRadius: BorderRadius.circular(8.0),
          ),
          enabledBorder: OutlineInputBorder(
            borderRadius: BorderRadius.circular(8.0),
            borderSide:  BorderSide(color: Colors.grey, width: 1.0),
          ),
          focusedBorder: OutlineInputBorder(
            borderRadius: BorderRadius.circular(8.0),
            borderSide:  BorderSide(color: Colors.blue),
          ),
        ),
        items: _dropdownItems.map((item) {
          return DropdownMenuItem<String>(
            value: item['id'],
            child: Text(item['name'] ?? ''),
          );
        }).toList()
          ..add(DropdownMenuItem<String>(
            value: 'custom_input',
            child: Text(
              widget.customOptionLabel,
              style:  TextStyle(
                fontWeight: FontWeight.bold,
                color: AppColors.primaryDarkColor, // Change to your desired color
              ),
            ),
          )),
        onChanged: (value) {
          if (value == 'custom_input') {
            _showCustomInputDialog();
          } else {
            setState(() {
              _isCustomInput = false;
              _selectedValue = value;
              _customValue = null;
            });
            widget.onChanged?.call(value);
          }
        },
        validator: widget.validator,
      ),
    );
  }
}
class CustomMultiSelectDropdown extends StatefulWidget {
  final String labelText;
  final String? hintText;
  final List<Map<String, String>> items;
  final List<String> selectedValues;
  final void Function(List<String>)? onChanged;
  final String? Function(List<String>)? validator;
  final bool searchableDropdown;

   CustomMultiSelectDropdown({
    Key? key,
    required this.labelText,
    this.hintText,
    required this.items,
    required this.selectedValues,
    this.onChanged,
    this.validator,
    this.searchableDropdown = false,
  }) : super(key: key);

  @override
  State<CustomMultiSelectDropdown> createState() => _CustomMultiSelectDropdownState();
}
class _CustomMultiSelectDropdownState extends State<CustomMultiSelectDropdown> {
  List<String> selectedIds = [];

  @override
  void initState() {
    super.initState();
    // Initialize selectedIds with selectedValues
    selectedIds = List.from(widget.selectedValues);
  }

  void _showMultiSelectDialog() async {
    List<String> tempSelectedIds = List.from(selectedIds);

    await showDialog(
      barrierDismissible: false,
      context: context,
      builder: (BuildContext context) {
        return   WillPopScope(
            onWillPop: () async => false, // Disables the back button
        child:   AlertDialog(
          title: Text(widget.labelText),
          content: StatefulBuilder(
            builder: (BuildContext context, StateSetter setState) {
              return SingleChildScrollView(
                child: Column(
                  children: widget.items.map((item) {
                    bool isDisabled = item['disabled'] == "true";
                    return CheckboxListTile(
                      title: Text(
                        item['name'] ?? '',
                        style: TextStyle(
                          color: isDisabled ? Colors.grey : Colors.black,
                        ),
                      ),
                      value: tempSelectedIds.contains(item['id']),
                      onChanged: isDisabled
                          ? null
                          : (bool? isChecked) {
                        setState(() {
                          if (isChecked == true) {
                            tempSelectedIds.add(item['id'] ?? '');
                          } else {
                            tempSelectedIds.remove(item['id']);
                          }
                          selectedIds = tempSelectedIds;
                          widget.selectedValues.clear();
                          widget.selectedValues.addAll(selectedIds);

                          // Call onChanged with the updated selected IDs
                          widget.onChanged?.call(widget.selectedValues);
                        });
                      },
                    );
                  }).toList(),
                ),
              );
            },
          ),
          actions: [
            // TextButton(
            //   onPressed: () {
            //     Navigator.pop(context);
            //   },
            //   child:  Text("CANCEL"),
            // ),
            SmallButton(
              onPressed: () {
                setState(() {
                  selectedIds = tempSelectedIds;
                  widget.selectedValues.clear();
                  widget.selectedValues.addAll(selectedIds);

                  // Call onChanged with the updated selected IDs
                  widget.onChanged?.call(widget.selectedValues);
                });
                Navigator.pop(context);
              },
              text:'ok'.tr,
            ),
          ],
        )
        );
      },
    );
  }

  @override
  Widget build(BuildContext context) {
    // Get the names for the selected IDs to display as Chips
    List<String> selectedNames = widget.items
        .where((item) => selectedIds.contains(item['id']))
        .map((item) => item['name'] ?? '')
        .toList();

    return Padding(
      padding:  EdgeInsets.symmetric(vertical: 8.0),
      child: InkWell(
        onTap: _showMultiSelectDialog,
        child: InputDecorator(
          decoration: InputDecoration(
            labelText: widget.labelText,
            labelStyle:  TextStyle(
              fontWeight: FontWeight.bold,
              fontSize: 16,
            ),
            border: OutlineInputBorder(
              borderRadius: BorderRadius.circular(8.0),
            ),
            enabledBorder: OutlineInputBorder(
              borderRadius: BorderRadius.circular(8.0),
              borderSide:  BorderSide(color: Colors.grey, width: 1.0),
            ),
            focusedBorder: OutlineInputBorder(
              borderRadius: BorderRadius.circular(8.0),
              borderSide:  BorderSide(color: Colors.blue),
            ),
            contentPadding:  EdgeInsets.all(12),
          ),
          isEmpty: selectedNames.isEmpty,
          child: selectedNames.isNotEmpty
              ? Wrap(
            spacing: 8.0,
            runSpacing: 4.0,
            children: selectedNames.map((name) {
              return Chip(
                label: Text(name),
                backgroundColor: AppColors.primarylight,
                labelStyle:  TextStyle(color: Colors.black),
                deleteIcon:  Icon(Icons.cancel, size: 18),
                onDeleted: () {
                  setState(() {
                    // Remove the selected ID
                    String? idToRemove = widget.items.firstWhere(
                          (item) => item['name'] == name,
                      orElse: () => {},
                    )['id'];

                    if (idToRemove != null) {
                      selectedIds.remove(idToRemove);
                      widget.selectedValues.clear();
                      widget.selectedValues.addAll(selectedIds);

                      // Call onChanged with the updated selected IDs
                      widget.onChanged?.call(widget.selectedValues);
                    }
                  });
                },
              );
            }).toList(),
          )
              : Text(
            widget.hintText ?? 'Select'.tr,
            style:  TextStyle(color: Colors.grey),
          ),
        ),
      ),
    );
  }

}
class CustomCheckboxTile extends StatelessWidget {
  final String title;
  final bool value;
  final ValueChanged<bool> onChanged;
  final EdgeInsets? padding;
  final Color activeColor;
  final ListTileControlAffinity controlAffinity;

   CustomCheckboxTile({
    Key? key,
    required this.title,
    required this.value,
    required this.onChanged,
    this.padding,
    this.activeColor = Colors.blue, // Default to blue
    this.controlAffinity = ListTileControlAffinity.leading,
  }) : super(key: key);

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: padding ??  EdgeInsets.symmetric(vertical: 4.0),
      // Small vertical padding
      child: CheckboxListTile(
        title: Text(
          title,
          style:  TextStyle(fontSize: 16, fontWeight: FontWeight.bold),
        ),
        value: value,
        onChanged: (bool? newValue) {
          onChanged(newValue ?? false);
        },
        activeColor: activeColor,
        controlAffinity: controlAffinity,
      ),
    );
  }
}
class YesNoSwitch extends StatelessWidget {
  final String title;
  final String yesText;
  final String noText;
  final bool value;
  final ValueChanged<bool> onChanged;

   YesNoSwitch({
    Key? key,
    required this.title,
    this.yesText = 'Yes',
    this.noText = 'No',
    required this.value,
    required this.onChanged,
  }) : super(key: key);

  @override
  Widget build(BuildContext context) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(
          title,
          style:  TextStyle(
            fontSize: 16,
            fontWeight: FontWeight.bold,
            color: Colors.black87,
          ),
        ),
        //  SizedBox(height: 2), // Smaller gap between title and switch
        Row(
          mainAxisAlignment: MainAxisAlignment.spaceBetween,
          children: [
            AnimatedDefaultTextStyle(
              duration:  Duration(milliseconds: 300),
              style:  TextStyle(
                fontSize: 14,
              ),
              child: Text(value ? yesText : noText),
            ),
            Transform.scale(
              scale: 0.7, // Adjust this value to make the switch smaller
              child: Switch(
                value: value,
                onChanged: onChanged,
                activeThumbColor: Colors.white,
                activeTrackColor: AppColors.primaryDarkColor,
                inactiveThumbColor: Colors.white,
                inactiveTrackColor: Colors.red,
              ),
            ),

          ],
        ),
      ],
    );
  }
}
class DateRangePickerWidget extends StatefulWidget {
  final Function(DateTimeRange?) onDateRangeSelected;

   DateRangePickerWidget({Key? key, required this.onDateRangeSelected})
      : super(key: key);

  @override
  _DateRangePickerWidgetState createState() => _DateRangePickerWidgetState();
}
class _DateRangePickerWidgetState extends State<DateRangePickerWidget> {
  DateTimeRange? _selectedDateRange;
  Future<void> _pickDateRange(BuildContext context) async {
    final DateTime today = DateTime.now();
    final DateTime firstAllowedDate = DateTime(2025, 1, 1); // First selectable date

    final DateTimeRange? picked = await showDateRangePicker(
      context: context,
      firstDate: firstAllowedDate,
      lastDate: today,
      currentDate: today,
      builder: (context, child) {
        return Theme(
          data: Theme.of(context).copyWith(
            colorScheme: ColorScheme.light(
              primary: AppColors.primaryDarkColor, // Header background
              onPrimary: Colors.white, // Header text color
              onSurface: Colors.black87, // Default text color
              surface: Colors.white, // Calendar background
            ),

            textTheme: TextTheme(
              bodyLarge:  TextStyle(fontSize: 16, fontWeight: FontWeight.bold), // Bold text
              bodyMedium:  TextStyle(fontSize: 14, fontWeight: FontWeight.bold), // Bold text
              titleLarge:  TextStyle(fontSize: 18, fontWeight: FontWeight.bold), // Bold text
            ),
            textButtonTheme: TextButtonThemeData(
              style: TextButton.styleFrom(
                foregroundColor:AppColors.secondaryDarkColor, // Button text color
                textStyle:  TextStyle(fontWeight: FontWeight.bold), // Bold button text
              ),
            ),
            dialogTheme: DialogThemeData(
              shape: RoundedRectangleBorder(
                borderRadius: BorderRadius.circular(20), // Rounded edges
              ),
            ),
            datePickerTheme: DatePickerThemeData(
              shape: RoundedRectangleBorder(
                borderRadius: BorderRadius.circular(20),
              ),
              rangePickerBackgroundColor: AppColors.primarylight,
              backgroundColor: Colors.white,
              shadowColor: Colors.black54,
              dayForegroundColor: WidgetStateProperty.resolveWith<Color>((states) {
                if (states.contains(WidgetState.disabled)) {
                  return Colors.orange.shade600; // **🔶 Previous dates in ORANGE**
                } else if (states.contains(WidgetState.selected)) {
                  return Colors.white; // Selected date text color
                }
                return Colors.black87; // Normal active dates
              }),
              todayForegroundColor: WidgetStateProperty.all(Colors.white),
              todayBackgroundColor: WidgetStateProperty.all(AppColors.primaryDarkColor), // Current date highlight
            ),
          ),
          child: child!,
        );
      },
    );

    if (picked != null) {
      setState(() {
        _selectedDateRange = picked;
      });
      widget.onDateRangeSelected(picked);
    }
  }




  // Future<void> _pickDateRange(BuildContext context) async {
  //   final DateTimeRange? picked = await showDateRangePicker(
  //     context: context,
  //     firstDate: DateTime(2025),
  //     lastDate: DateTime.now(),
  //     currentDate: DateTime.now(),
  //     builder: (context, child) {
  //       return Theme(
  //         data: Theme.of(context).copyWith(
  //           colorScheme: ColorScheme.light(
  //             primary: AppColors.primaryDarkColor, // Header background
  //             onPrimary: Colors.white, // Header text color
  //             onSurface: Colors.blue.shade800, // Body text color
  //           ),
  //           textTheme: TextTheme(
  //             bodyLarge: TextStyle(fontSize: 16, fontWeight: FontWeight.bold), // Bold text
  //             bodyMedium: TextStyle(fontSize: 14, fontWeight: FontWeight.bold), // Bold text
  //             titleLarge: TextStyle(fontSize: 18, fontWeight: FontWeight.bold), // Bold text
  //           ),
  //           textButtonTheme: TextButtonThemeData(
  //             style: TextButton.styleFrom(
  //               foregroundColor: Colors.blue.shade600, // Button text color
  //             ),
  //           ),
  //         ),
  //         child: child!,
  //       );
  //     },
  //   );
  //
  //   if (picked != null) {
  //     setState(() {
  //       _selectedDateRange = picked;
  //     });
  //     widget.onDateRangeSelected(picked);
  //   }
  // }

  void _clearDateRange() {
    setState(() {
      _selectedDateRange = null;
    });
    widget.onDateRangeSelected(null);
  }

  @override
  Widget build(BuildContext context) {
    final dateFormatter = DateFormat('dd MMM, yyyy');
    return GestureDetector(
      onTap: () => _pickDateRange(context),
      child: InputDecorator(
        decoration: InputDecoration(
          contentPadding:  EdgeInsets.symmetric(vertical: 14, horizontal: 16),
          border: OutlineInputBorder(borderRadius: BorderRadius.circular(12)),
        ),
        child: Row(
          children: [
             Icon(Icons.calendar_today_rounded, color: AppColors.primaryDarkColor, size: 22),
             SizedBox(width: 10),
            Expanded(
              child: Text(
                _selectedDateRange == null
                    ? 'select_date_label'.tr
                    : '${dateFormatter.format(_selectedDateRange!.start)} - ${dateFormatter.format(_selectedDateRange!.end)}',
                style:  TextStyle(fontSize: 16, fontWeight: FontWeight.w500),
              ),
            ),
            // if (_selectedDateRange != null)
              // GestureDetector(
              //   onTap: _clearDateRange,
              //   child: Container(
              //     padding: EdgeInsets.all(6),
              //     decoration: BoxDecoration(
              //       color: Colors.red.shade50,
              //       shape: BoxShape.circle,
              //     ),
              //     child: Icon(Icons.close, size: 16, color: Colors.red.shade700),
              //   ),
              // ),
          ],
        ),
      ),
    );
  }
}
class TimeRangePickerWidget extends StatefulWidget {
  final Function(TimeOfDay?, TimeOfDay?) onTimeRangeSelected;

   TimeRangePickerWidget({Key? key, required this.onTimeRangeSelected})
      : super(key: key);

  @override
  _TimeRangePickerWidgetState createState() => _TimeRangePickerWidgetState();
}
class _TimeRangePickerWidgetState extends State<TimeRangePickerWidget> {
  TimeOfDay? _startPicked;
  TimeOfDay? _endPicked;

  Future<void> _pickTimeRange(BuildContext context) async {
    final TimeOfDay? startPicked = await showTimePicker(
      context: context,
      initialTime: TimeOfDay.now(),
    );

    if (startPicked != null) {
      final TimeOfDay? endPicked = await showTimePicker(
        context: context,
        initialTime: startPicked.replacing(
          hour: (startPicked.hour + 1) % 24,
        ),
      );

      setState(() {
        _startPicked = startPicked;
        _endPicked = endPicked;
      });

      widget.onTimeRangeSelected(startPicked, endPicked);
    } else {
      widget.onTimeRangeSelected(null, null);
    }
  }
  void _clearDateRange() {
    setState(() {
      setState(() {
        _startPicked = null;
        _endPicked = null;
      });
    });

    widget.onTimeRangeSelected(null, null);  }
  @override
  Widget build(BuildContext context) {
    final localizations = MaterialLocalizations.of(context);
    return  Row(
      children: [
        Expanded(
          child: Text(
            _startPicked == null || _endPicked == null
                ? 'Select Time Range'
                : '${localizations.formatTimeOfDay(_startPicked!)} - ${localizations.formatTimeOfDay(_endPicked!)}',
            style:  TextStyle(fontSize: 16),
          ),
        ),
        if ( _startPicked != null || _endPicked != null) // Show clear button only if a range is selected
          IconButton(
            icon:  Icon(Icons.clear, color: Colors.red),
            onPressed: _clearDateRange,
          ),
        IconButton(
          icon:  Icon(Icons.access_time),
          onPressed: () => _pickTimeRange(context),
        ),
      ],
    );
  }
}
class CustomDatePickerButton extends StatelessWidget {
  final DateTime selectedDate;
  final ValueChanged<DateTime> onDateSelected;
  final Color iconColor;
  final TextStyle textStyle;

   CustomDatePickerButton({
    super.key,
    required this.selectedDate,
    required this.onDateSelected,
    this.iconColor = Colors.deepPurple, // Default color
    this.textStyle =  const TextStyle(
      fontSize: 16,
      fontWeight: FontWeight.bold,
      color: Colors.deepPurple,
    ), // Default text style
  });
  static Future<DateTime?> selectDate({required BuildContext context}) async {
    return await showDatePicker(
      context: context,
      initialDate: DateTime.now(),
      firstDate: DateTime(2025),
      lastDate: DateTime.now(),
    );
  }
  @override
  Widget build(BuildContext context) {
    return TextButton.icon(
      onPressed: () async {
        DateTime? pickedDate = await selectDate(context: context);
        if (pickedDate != null) {
          onDateSelected(pickedDate);
        }
      },
      icon: Icon(Icons.calendar_today, color: iconColor),
      label: Text(DatePickerHelper.formatDate(selectedDate), style: textStyle),
    );
  }
}
class FilterContainer extends StatefulWidget {
  final bool isAllBranch;
  final bool enableDateFilter;
  final bool enableDateRangeFilter;
  final bool enableTimeRangeFilter;
  final bool autoSelectedDate;
  final bool enableBranchFilter;
  final DateTime? selectedDate;
  final String? selectedBranch;
  final UserModel? loginData;
  final Function(DateTime) onDateSelected;
  final Function(DateTimeRange?) onDateRangeSelected;
  final Function(TimeOfDay?) onStartTimeSelected;
  final Function(TimeOfDay?) onEndTimeSelected;
  final Function(String?) onBranchSelected;

   FilterContainer({
    Key? key,
    this.isAllBranch =false,
    required this.enableDateFilter,
    required this.enableDateRangeFilter,
    required this.enableTimeRangeFilter,
    required this.enableBranchFilter,
    required this.onDateSelected,
    required this.onDateRangeSelected,
    required this.onStartTimeSelected,
    required this.onEndTimeSelected,
    required this.onBranchSelected,

    this.selectedDate,
    this.selectedBranch,
    this.loginData,
    this.autoSelectedDate =true,
  }) : super(key: key);

  @override
  _FilterContainerState createState() => _FilterContainerState();
}

class _FilterContainerState extends State<FilterContainer> {
  DateTime? selectedDate;
  DateTimeRange? selectedDateRange;
  TimeOfDay? selectedStartTime;
  TimeOfDay? selectedEndTime;
  String? selectedBranchId;

  @override
  void initState() {
    super.initState();
    final DateTime today = DateTime.now();
    selectedDate = widget.selectedDate ?? today.subtract( Duration(days: 1)); // Default to Yesterday
    if(widget.autoSelectedDate ==true) {
      selectedDateRange = DateTimeRange(
        start: today,
        end: today, // Today
      );
    }
    selectedBranchId = widget.selectedBranch;
  }

  /// 🔹 Date Picker
  Future<void> _pickDate(BuildContext context) async {
    DateTime? pickedDate = await showDatePicker(
      context: context,
      initialDate: selectedDate ?? DateTime.now(),
      firstDate: DateTime(2000),
      lastDate: DateTime.now(),
      builder: (context, child) {
        return Theme(
          data: Theme.of(context).copyWith(
            dialogTheme: DialogThemeData(
              shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
            ),
          ),
          child: child!,
        );
      },
    );

    if (pickedDate != null) {
      setState(() {
        selectedDate = pickedDate;
      });
      widget.onDateSelected(pickedDate);
    }
  }

  /// 🔹 Date Range Picker
  Future<void> _pickDateRange(BuildContext context) async {
    final DateTime today = DateTime.now();
    final DateTimeRange? picked = await showDateRangePicker(
      context: context,
      firstDate: DateTime(2000),
      lastDate: today, // Restrict future dates
      initialDateRange: selectedDateRange,
    );

    if (picked != null) {
      setState(() {
        selectedDateRange = picked;
      });
      widget.onDateRangeSelected(picked);
    }
  }

  @override
  Widget build(BuildContext context) {
    final branchNotifier = Provider.of<BranchNotifier>(context);

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [

        /// 🔹 Date Picker
        if (widget.enableDateFilter) ...[
           Text('select_date'.tr, style: TextStyle(fontSize: 16, fontWeight: FontWeight.w600)),
           SizedBox(height: 8),
          GestureDetector(
            onTap: () => _pickDate(context),
            child: _buildSelectionBox(
              selectedDate != null
                  ? DateFormat('MMM d, yyyy').format(selectedDate!)
                  : 'select_a_date'.tr,
              Icons.calendar_today,
            ),
          ),
           SizedBox(height: 10),
        ],

        /// 🔹 Date Range Picker (Default: Yesterday - Today)
        if (widget.enableDateRangeFilter) ...[
           Text('select_date_range'.tr, style: TextStyle(fontSize: 16, fontWeight: FontWeight.w600)),
           SizedBox(height: 8),
          GestureDetector(
            onTap: () => _pickDateRange(context),
            child: _buildSelectionBox(
              selectedDateRange != null
                  ? '${DateFormat('MMM d, yyyy').format(selectedDateRange!.start)} - ${DateFormat('MMM d, yyyy').format(selectedDateRange!.end)}'
                  : 'Select from and to date',
              Icons.calendar_month,
            ),
          ),
           SizedBox(height: 16),
        ],

        /// 🔹 Branch Selection
        if (widget.enableBranchFilter) ...[
          CustomDropdown(
            labelText: 'branch'.tr,
            value: selectedBranchId ?? widget.selectedBranch,
            items:
            [
              if(widget.isAllBranch==true)
                {"id": "",  "name": 'all_branches'.tr},...branchNotifier.branches.map((branch) {
              return {
                "id": branch['branch_id'].toString(),
                "name": branch['branch_name'].toString(),
              };
            }).toList()],
            onChanged: (value) {
              setState(() {
                selectedBranchId = value;
              });
              widget.onBranchSelected(value);
            },
          ),
        ],

      ],
    );
  }

  /// 🔹 Reusable Selection Box UI
  Widget _buildSelectionBox(String text, IconData icon) {
    return Container(
      padding:  EdgeInsets.symmetric(vertical: 14, horizontal: 18),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(12),
        border: Border.all(color: Colors.grey.shade300, width: 1.5),
        boxShadow: [
          BoxShadow(
            color: Colors.grey.shade200,
            blurRadius: 8,
            offset:  Offset(0, 4),
          ),
        ],
      ),
      child: Row(
        mainAxisAlignment: MainAxisAlignment.spaceBetween,
        children: [
          Expanded(
            child: Text(
              text,
              style: TextStyle(
                fontSize: 16,
                fontWeight: FontWeight.w500,
                color: text.contains("Select") ? Colors.grey.shade600 : AppColors.primaryDarkColor,
              ),
              overflow: TextOverflow.ellipsis,
            ),
          ),
           SizedBox(width: 12),
          Icon(icon, color: AppColors.primaryDarkColor, size: 24),
        ],
      ),
    );
  }
}
// class FilterContainer extends StatefulWidget {
//   final bool isAllBranch;
//   final bool enableDateFilter;
//   final bool enableDateRangeFilter;
//   final bool enableTimeRangeFilter;
//   final bool enableBranchFilter;
//   final DateTime? selectedDate;
//   final String? selectedBranch;
//   final UserModel? loginData;
//   final Function(DateTime) onDateSelected;
//   final Function(DateTimeRange?) onDateRangeSelected;
//   final Function(TimeOfDay?) onStartTimeSelected;
//   final Function(TimeOfDay?) onEndTimeSelected;
//   final Function(String?) onBranchSelected;
//
//    FilterContainer({
//     Key? key,
//      this.isAllBranch =false,
//     required this.enableDateFilter,
//     required this.enableDateRangeFilter,
//     required this.enableTimeRangeFilter,
//     required this.enableBranchFilter,
//     required this.onDateSelected,
//     required this.onDateRangeSelected,
//     required this.onStartTimeSelected,
//     required this.onEndTimeSelected,
//     required this.onBranchSelected,
//     this.selectedDate,
//     this.selectedBranch,
//     this.loginData,
//   }) : super(key: key);
//
//   @override
//   _FilterContainerState createState() => _FilterContainerState();
// }
//
// class _FilterContainerState extends State<FilterContainer> {
//   DateTime? selectedDate;
//   DateTimeRange? selectedDateRange;
//   TimeOfDay? selectedStartTime;
//   TimeOfDay? selectedEndTime;
//   String? selectedBranchId;
//
//   @override
//   void initState() {
//     super.initState();
//     final DateTime today = DateTime.now();
//     selectedDate = widget.selectedDate ?? today.subtract( Duration(days: 1)); // Default to Yesterday
//     selectedDateRange = DateTimeRange(
//       start: today.subtract( Duration(days: 1)), // Yesterday
//       end: today, // Today
//     );
//     selectedBranchId = widget.selectedBranch;
//   }
//
//   /// 🔹 Date Picker
//   Future<void> _pickDate(BuildContext context) async {
//     DateTime? pickedDate = await showDatePicker(
//       context: context,
//       initialDate: selectedDate ?? DateTime.now(),
//       firstDate: DateTime(2000),
//       lastDate: DateTime.now(),
//       builder: (context, child) {
//         return Theme(
//           data: Theme.of(context).copyWith(
//             dialogTheme: DialogTheme(
//               shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
//             ),
//           ),
//           child: child!,
//         );
//       },
//     );
//
//     if (pickedDate != null) {
//       setState(() {
//         selectedDate = pickedDate;
//       });
//       widget.onDateSelected(pickedDate);
//     }
//   }
//
//   /// 🔹 Date Range Picker
//   Future<void> _pickDateRange(BuildContext context) async {
//     final DateTime today = DateTime.now();
//     final DateTimeRange? picked = await showDateRangePicker(
//       context: context,
//       firstDate: DateTime(2000),
//       lastDate: today, // Restrict future dates
//       initialDateRange: selectedDateRange,
//     );
//
//     if (picked != null) {
//       setState(() {
//         selectedDateRange = picked;
//       });
//       widget.onDateRangeSelected(picked);
//     }
//   }
//
//   @override
//   Widget build(BuildContext context) {
//     final branchNotifier = Provider.of<BranchNotifier>(context);
//
//     return Column(
//       crossAxisAlignment: CrossAxisAlignment.start,
//       children: [
//
//         /// 🔹 Date Picker
//         if (widget.enableDateFilter) ...[
//            Text('select_date'.tr, style: TextStyle(fontSize: 16, fontWeight: FontWeight.w600)),
//            SizedBox(height: 8),
//           GestureDetector(
//             onTap: () => _pickDate(context),
//             child: _buildSelectionBox(
//               selectedDate != null
//                   ? DateFormat('MMM d, yyyy').format(selectedDate!)
//                   : 'select_a_date'.tr,
//               Icons.calendar_today,
//             ),
//           ),
//            SizedBox(height: 10),
//         ],
//
//         /// 🔹 Date Range Picker (Default: Yesterday - Today)
//         if (widget.enableDateRangeFilter) ...[
//            Text('select_date_range'.tr, style: TextStyle(fontSize: 16, fontWeight: FontWeight.w600)),
//            SizedBox(height: 8),
//           GestureDetector(
//             onTap: () => _pickDateRange(context),
//             child: _buildSelectionBox(
//               selectedDateRange != null
//                   ? '${DateFormat('MMM d, yyyy').format(selectedDateRange!.start)} - ${DateFormat('MMM d, yyyy').format(selectedDateRange!.end)}'
//                   : '${DateFormat('MMM d, yyyy').format(DateTime.now().subtract( Duration(days: 1)))} - ${DateFormat('MMM d, yyyy').format(DateTime.now())}',
//               Icons.calendar_month,
//             ),
//           ),
//            SizedBox(height: 16),
//         ],
//
//         /// 🔹 Branch Selection
//         if (widget.enableBranchFilter) ...[
//           CustomDropdown(
//             labelText: 'branch'.tr,
//             value: selectedBranchId ?? widget.selectedBranch,
//             items:
//             [
//               if(widget.isAllBranch==true)
//               {"id": "",  "name": 'all_branches'.tr},...branchNotifier.branches.map((branch) {
//               return {
//                 "id": branch['branch_id'].toString(),
//                 "name": branch['branch_name'].toString(),
//               };
//             }).toList()],
//             onChanged: (value) {
//               setState(() {
//                 selectedBranchId = value;
//               });
//               widget.onBranchSelected(value);
//             },
//           ),
//         ],
//
//       ],
//     );
//   }
//
//   /// 🔹 Reusable Selection Box UI
//   Widget _buildSelectionBox(String text, IconData icon) {
//     return Container(
//       padding:  EdgeInsets.symmetric(vertical: 14, horizontal: 18),
//       decoration: BoxDecoration(
//         color: Colors.white,
//         borderRadius: BorderRadius.circular(12),
//         border: Border.all(color: Colors.grey.shade300, width: 1.5),
//         boxShadow: [
//           BoxShadow(
//             color: Colors.grey.shade200,
//             blurRadius: 8,
//             offset:  Offset(0, 4),
//           ),
//         ],
//       ),
//       child: Row(
//         mainAxisAlignment: MainAxisAlignment.spaceBetween,
//         children: [
//           Expanded(
//             child: Text(
//               text,
//               style: TextStyle(
//                 fontSize: 16,
//                 fontWeight: FontWeight.w500,
//                 color: text.contains("Select") ? Colors.grey.shade600 : AppColors.primaryDarkColor,
//               ),
//               overflow: TextOverflow.ellipsis,
//             ),
//           ),
//            SizedBox(width: 12),
//           Icon(icon, color: AppColors.primaryDarkColor, size: 24),
//         ],
//       ),
//     );
//   }
// }