import 'package:drift/drift.dart';

import '../../logic/reservations/reservation_service.dart';
import '../database/app_database.dart';

class DriftReservationRepository implements ReservationRepository {
  DriftReservationRepository(this._database);

  final AppDatabase _database;

  @override
  Future<bool> hasConfirmedOverlap(
      {required int roomId,
      required DateTime arrivalDate,
      required DateTime departureDate}) async {
    final rows = await (_database.select(_database.reservations)
          ..where((reservation) => reservation.roomId.equals(roomId))
          ..where((reservation) =>
              reservation.status.equals(ReservationStatus.confirmed.label))
          ..where((reservation) =>
              reservation.arrivalDate.isSmallerThanValue(departureDate))
          ..where((reservation) =>
              reservation.departureDate.isBiggerThanValue(arrivalDate)))
        .get();
    return rows.isNotEmpty;
  }

  @override
  Future<ReservationRecord> create(ReservationInput input,
      {required int userId}) async {
    final id = await _database.into(_database.reservations).insert(
          ReservationsCompanion.insert(
            number: input.number.trim(),
            clientId: input.clientId,
            roomId: input.roomId,
            arrivalDate: input.arrivalDate,
            departureDate: input.departureDate,
            status: ReservationStatus.confirmed.label,
            depositAmount: Value(input.depositAmount),
            depositPaymentMethodId: Value(input.depositPaymentMethodId),
            depositReceipt: Value(input.depositReceipt?.trim()),
            notes: Value(input.notes?.trim()),
            updatedAt: Value(DateTime.now()),
            updatedByUserId: Value(userId),
          ),
        );
    return ReservationRecord(
        id: id,
        status: ReservationStatus.confirmed,
        number: input.number.trim(),
        clientId: input.clientId,
        roomId: input.roomId,
        arrivalDate: input.arrivalDate,
        departureDate: input.departureDate,
        depositAmount: input.depositAmount,
        depositPaymentMethodId: input.depositPaymentMethodId,
        depositReceipt: input.depositReceipt,
        notes: input.notes);
  }

  @override
  Future<List<ReservationRecord>> list(
      {required DateTime from, required DateTime to}) async {
    final rows = await (_database.select(_database.reservations)
          ..where((reservation) => reservation.isDeleted.equals(false))
          ..where(
              (reservation) => reservation.arrivalDate.isSmallerThanValue(to))
          ..where((reservation) =>
              reservation.departureDate.isBiggerThanValue(from))
          ..orderBy(
              [(reservation) => OrderingTerm.asc(reservation.arrivalDate)]))
        .get();
    return rows.map(_toRecord).toList();
  }

  @override
  Future<void> cancel(int id,
      {required String reason, required int userId}) async {
    await (_database.update(_database.reservations)
          ..where((reservation) => reservation.id.equals(id)))
        .write(
      ReservationsCompanion(
        status: Value(ReservationStatus.cancelled.label),
        cancellationReason: Value(reason),
        cancelledAt: Value(DateTime.now()),
        cancelledByUserId: Value(userId),
        updatedAt: Value(DateTime.now()),
        updatedByUserId: Value(userId),
      ),
    );
  }

  ReservationRecord _toRecord(Reservation reservation) => ReservationRecord(
        id: reservation.id,
        status: ReservationStatus.values.firstWhere(
            (status) => status.label == reservation.status,
            orElse: () => ReservationStatus.draft),
        number: reservation.number,
        clientId: reservation.clientId,
        roomId: reservation.roomId,
        arrivalDate: reservation.arrivalDate,
        departureDate: reservation.departureDate,
        depositAmount: reservation.depositAmount,
        depositPaymentMethodId: reservation.depositPaymentMethodId,
        depositReceipt: reservation.depositReceipt,
        notes: reservation.notes,
      );
}
