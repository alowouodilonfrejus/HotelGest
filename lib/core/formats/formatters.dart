import 'package:intl/intl.dart';

abstract final class AppFormatters {
  static final date = DateFormat('dd/MM/yyyy', 'fr_FR');
  static final amount = NumberFormat('#,##0', 'fr_FR');

  static String formatAmount(int value) => '${amount.format(value)} F CFA';
}
