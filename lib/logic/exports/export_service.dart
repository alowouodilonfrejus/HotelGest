import 'dart:typed_data';

import 'package:csv/csv.dart';
import 'package:excel/excel.dart';

class ExportService {
  const ExportService();

  Uint8List csv(
      {required List<String> headers, required List<List<Object?>> rows}) {
    final content = const ListToCsvConverter().convert([headers, ...rows]);
    return Uint8List.fromList(content.codeUnits);
  }

  Uint8List xlsx(
      {required String sheetName,
      required List<String> headers,
      required List<List<Object?>> rows}) {
    final workbook = Excel.createExcel();
    final sheet = workbook[sheetName];
    sheet.appendRow(headers.map((value) => TextCellValue(value)).toList());
    for (final row in rows) {
      sheet.appendRow(
          row.map((value) => TextCellValue(value?.toString() ?? '')).toList());
    }
    return Uint8List.fromList(workbook.encode()!);
  }
}
