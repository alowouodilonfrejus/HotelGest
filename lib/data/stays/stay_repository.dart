import 'package:drift/drift.dart';

import '../../logic/reservations/reservation_service.dart';
import '../../logic/rooms/room_status.dart';
import '../../logic/stays/stay_service.dart';
import '../database/app_database.dart';

class DriftStayRepository implements StayRepository {
  DriftStayRepository(this._database);

  final AppDatabase _database;

  @override
  Future<ReservationRecord?> findReservation(int reservationId) async {
    final reservation = await (_database.select(_database.reservations)
          ..where((item) => item.id.equals(reservationId)))
        .getSingleOrNull();
    if (reservation == null) return null;
    return ReservationRecord(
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
        notes: reservation.notes);
  }

  @override
  Future<RoomStatus> roomStatus(int roomId) async {
    final room = await (_database.select(_database.rooms)
          ..where((item) => item.id.equals(roomId)))
        .getSingle();
    return RoomStatus.fromLabel(room.status);
  }

  @override
  Future<StayRecord> checkIn(ReservationRecord reservation,
      {required int userId}) async {
    return _database.transaction(() async {
      final id = await _database.into(_database.stays).insert(
          StaysCompanion.insert(
              reservationId: reservation.id,
              clientId: reservation.clientId,
              roomId: reservation.roomId,
              arrivalDate: reservation.arrivalDate,
              departureDate: reservation.departureDate,
              checkedInAt: DateTime.now(),
              status: StayStatus.active.label,
              updatedByUserId: Value(userId)));
      final room = await (_database.select(_database.rooms)
            ..where((item) => item.id.equals(reservation.roomId)))
          .getSingle();
      await (_database.update(_database.rooms)
            ..where((item) => item.id.equals(reservation.roomId)))
          .write(RoomsCompanion(
              status: Value(RoomStatus.occupied.label),
              updatedAt: Value(DateTime.now()),
              updatedByUserId: Value(userId)));
      await _database.into(_database.roomStatusHistory).insert(
          RoomStatusHistoryCompanion.insert(
              roomId: reservation.roomId,
              fromStatus: Value(room.status),
              toStatus: RoomStatus.occupied.label,
              reason: const Value('arrivée'),
              updatedByUserId: Value(userId)));
      return StayRecord(
          id: id,
          reservationId: reservation.id,
          clientId: reservation.clientId,
          roomId: reservation.roomId,
          arrivalDate: reservation.arrivalDate,
          departureDate: reservation.departureDate,
          status: StayStatus.active);
    });
  }

  @override
  Future<List<StayRecord>> activeStays() async {
    final stays = await (_database.select(_database.stays)
          ..where((item) => item.status.equals(StayStatus.active.label))
          ..where((item) => item.isDeleted.equals(false)))
        .get();
    return stays
        .map((stay) => StayRecord(
            id: stay.id,
            reservationId: stay.reservationId,
            clientId: stay.clientId,
            roomId: stay.roomId,
            arrivalDate: stay.arrivalDate,
            departureDate: stay.departureDate,
            status: StayStatus.active))
        .toList();
  }

  @override
  Future<bool> hasReservationOverlap(
      {required int roomId,
      required DateTime arrivalDate,
      required DateTime departureDate,
      required int reservationId}) async {
    final rows = await (_database.select(_database.reservations)
          ..where((item) => item.id.isNotIn([reservationId]))
          ..where((item) => item.roomId.equals(roomId))
          ..where(
              (item) => item.status.equals(ReservationStatus.confirmed.label))
          ..where((item) => item.arrivalDate.isSmallerThanValue(departureDate))
          ..where((item) => item.departureDate.isBiggerThanValue(arrivalDate)))
        .get();
    return rows.isNotEmpty;
  }

  @override
  Future<void> updateDates(
      int stayId, int reservationId, DateTime departureDate,
      {required int userId}) async {
    await _database.transaction(() async {
      await (_database.update(_database.stays)
            ..where((item) => item.id.equals(stayId)))
          .write(StaysCompanion(
              departureDate: Value(departureDate),
              updatedAt: Value(DateTime.now()),
              updatedByUserId: Value(userId)));
      await (_database.update(_database.reservations)
            ..where((item) => item.id.equals(reservationId)))
          .write(ReservationsCompanion(
              departureDate: Value(departureDate),
              updatedAt: Value(DateTime.now()),
              updatedByUserId: Value(userId)));
    });
  }
}
