import 'package:intl/intl.dart';

/// A utility class for handling date-related operations like picking and formatting.
class DatePickerHelper {
  // Private constructor to prevent instantiation of this utility class.
  DatePickerHelper._();

  /// A single, reusable instance of the DateFormat.
  /// This is more efficient than creating a new instance on every call.
  static final DateFormat _dateFormatter = DateFormat('dd/MM/yyyy');

  /// Opens a date picker dialog and returns the selected date.

  /// Formats a date as 'dd/MM/yyyy' for display.
  static String formatDate(DateTime date) => _dateFormatter.format(date);
}
