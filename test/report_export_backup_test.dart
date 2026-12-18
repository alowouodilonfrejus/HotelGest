import 'dart:io';

import 'package:flutter_test/flutter_test.dart';

import 'package:hotelgest/core/errors/app_exception.dart';
import 'package:hotelgest/logic/auth/auth_models.dart';
import 'package:hotelgest/logic/backup/backup_service.dart';
import 'package:hotelgest/logic/exports/export_service.dart';
import 'package:hotelgest/logic/reports/report_service.dart';

void main() {
  const admin = AuthUser(
      id: 1,
      username: 'admin',
      displayName: 'Admin',
      role: UserRole.administrator,
      permissions: {'*'},
      mustChangePassword: false);
  const receptionist = AuthUser(
      id: 2,
      username: 'reception',
      displayName: 'Réception',
      role: UserRole.receptionist,
      permissions: {'reports.read'},
      mustChangePassword: false);

  test('exports valid CSV and XLSX bytes', () {
    const service = ExportService();
    final csv = service.csv(headers: const [
      'Nom',
      'Montant'
    ], rows: const [
      ['Hébergement', 45000]
    ]);
    final xlsx = service.xlsx(sheetName: 'Rapport', headers: const [
      'Nom',
      'Montant'
    ], rows: const [
      ['Hébergement', 45000]
    ]);

    expect(csv, isNotEmpty);
    expect(xlsx, isNotEmpty);
  });

  test('backup and restore are restricted to administrators', () async {
    final directory =
        await Directory.systemTemp.createTemp('hotelgest_backup_test');
    final source = File('${directory.path}/hotelgest.sqlite')
      ..writeAsStringSync('local');
    final backup = '${directory.path}/backup.sqlite';
    final service = const BackupService();

    expect(
        () => service.create(receptionist,
            databasePath: source.path, destinationPath: backup),
        throwsA(isA<AppException>()));
    await service.create(admin,
        databasePath: source.path, destinationPath: backup);
    source.writeAsStringSync('changed');
    await service.restore(admin, backupPath: backup, databasePath: source.path);
    expect(source.readAsStringSync(), 'local');
    await directory.delete(recursive: true);
  });

  test('reports reject an invalid date range', () {
    final service = ReportService(_FakeReportRepository());
    expect(
        () => service.load(receptionist,
            from: DateTime(2026, 1, 2), to: DateTime(2026, 1, 1)),
        throwsA(isA<AppException>()));
  });
}

class _FakeReportRepository implements ReportRepository {
  @override
  Future<ReportData> load(
          {required DateTime from,
          required DateTime to,
          required int roomCount}) async =>
      ReportData(
          from: from,
          to: to,
          occupancyRate: 0,
          revenueByService: const {},
          revenueByPaymentMethod: const {},
          roomStatusCounts: const {},
          maintenanceRooms: const []);
}
