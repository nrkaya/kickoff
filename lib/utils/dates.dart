import 'package:intl/intl.dart';

/// Maç tarihi, örneğin "31 Eki 2026, Cumartesi".
String formatMatchDate(DateTime date) {
  return DateFormat('d MMM y, EEEE', 'tr_TR').format(date);
}
