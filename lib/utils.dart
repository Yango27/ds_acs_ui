import 'package:material_ui/material_ui.dart';

// Date and time in the format that the server expects: yyyy-MM-ddTHH:mm (for instance
// 2026-12-15T10:00). Done by hand, without the intl package, because it is only zero padding.
class Utils {
  static String _two(int n) => n.toString().padLeft(2, '0');

  static String formattedDate(DateTime date) {
    return "${date.year.toString().padLeft(4, '0')}-${_two(date.month)}-${_two(date.day)}";
  }

  static String formattedTime(TimeOfDay time) {
    return "${_two(time.hour)}:${_two(time.minute)}";
  }

  static String formattedDateTime(DateTime date, TimeOfDay time) {
    return "${formattedDate(date)}T${formattedTime(time)}";
  }
}
