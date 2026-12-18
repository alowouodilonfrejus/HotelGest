import 'package:drift/drift.dart';

import '../../logic/reports/report_service.dart';
import '../database/app_database.dart';

class DriftReportRepository implements ReportRepository {
  DriftReportRepository(this._database);

  final AppDatabase _database;

  @override
  Future<ReportData> load(
      {required DateTime from,
      required DateTime to,
      required int roomCount}) async {
    final rooms = await (_database.select(_database.rooms)
          ..where((room) => room.isDeleted.equals(false)))
        .get();
    final reservations = await (_database.select(_database.reservations)
          ..where((reservation) => reservation.status.equals('confirmée'))
          ..where(
              (reservation) => reservation.arrivalDate.isSmallerThanValue(to))
          ..where((reservation) =>
              reservation.departureDate.isBiggerThanValue(from)))
        .get();
    final soldNights = reservations.fold<int>(0, (sum, reservation) {
      final start = reservation.arrivalDate.isAfter(from)
          ? reservation.arrivalDate
          : from;
      final end = reservation.departureDate.isBefore(to)
          ? reservation.departureDate
          : to;
      return sum + end.difference(start).inDays;
    });
    final days = to.difference(from).inDays;
    final double occupancy =
        days <= 0 || roomCount <= 0 ? 0 : soldNights / (roomCount * days) * 100;
    final roomStatusCounts = <String, int>{};
    final maintenanceRooms = <String>[];
    for (final room in rooms) {
      roomStatusCounts.update(room.status, (value) => value + 1,
          ifAbsent: () => 1);
      if (room.status == 'en maintenance') maintenanceRooms.add(room.number);
    }
    final invoices = await (_database.select(_database.invoices)
          ..where((invoice) => invoice.createdAt.isBiggerOrEqualValue(from))
          ..where((invoice) => invoice.createdAt.isSmallerThanValue(to)))
        .get();
    final invoiceIds = invoices.map((invoice) => invoice.id).toSet();
    final lines = await (_database.select(_database.invoiceLines)
          ..where((line) => line.invoiceId.isIn(invoiceIds)))
        .get();
    final revenueByService = <String, int>{};
    for (final line in lines) {
      revenueByService.update(line.lineType, (value) => value + line.total,
          ifAbsent: () => line.total);
    }
    final methods = await _database.select(_database.paymentMethods).get();
    final methodNames = {for (final method in methods) method.id: method.name};
    final payments = await (_database.select(_database.payments)
          ..where((payment) => payment.paidAt.isBiggerOrEqualValue(from))
          ..where((payment) => payment.paidAt.isSmallerThanValue(to)))
        .get();
    final revenueByPaymentMethod = <String, int>{};
    for (final payment in payments) {
      final name = methodNames[payment.paymentMethodId] ?? 'Inconnu';
      revenueByPaymentMethod.update(name, (value) => value + payment.amount,
          ifAbsent: () => payment.amount);
    }
    return ReportData(
        from: from,
        to: to,
        occupancyRate: occupancy,
        revenueByService: revenueByService,
        revenueByPaymentMethod: revenueByPaymentMethod,
        roomStatusCounts: roomStatusCounts,
        maintenanceRooms: maintenanceRooms);
  }
}
