import 'package:flutter_test/flutter_test.dart';

import 'package:hotelgest/core/errors/app_exception.dart';
import 'package:hotelgest/logic/auth/auth_models.dart';
import 'package:hotelgest/logic/reservations/reservation_service.dart';
import 'package:hotelgest/logic/rooms/room_status.dart';
import 'package:hotelgest/logic/stays/stay_service.dart';

void main() {
  const admin = AuthUser(
      id: 1,
      username: 'admin',
      displayName: 'Admin',
      role: UserRole.administrator,
      permissions: {'*'},
      mustChangePassword: false);
  final reservation = ReservationRecord(
      id: 3,
      status: ReservationStatus.confirmed,
      number: 'RES-3',
      clientId: 7,
      roomId: 12,
      arrivalDate: DateTime(2026, 6, 20),
      departureDate: DateTime(2026, 6, 23));

  test('RG02 refuses check-in when room is dirty', () async {
    final service = StayService(_FakeStayRepository(room: RoomStatus.dirty));

    expect(() => service.checkIn(admin, reservation),
        throwsA(isA<AppException>()));
  });

  test('RG02 refuses check-in when room is in maintenance', () async {
    final service =
        StayService(_FakeStayRepository(room: RoomStatus.maintenance));

    expect(() => service.checkIn(admin, reservation),
        throwsA(isA<AppException>()));
  });

  test('RG03 counts the stay nights correctly', () {
    final stay = StayRecord(
        id: 1,
        reservationId: 3,
        clientId: 7,
        roomId: 12,
        arrivalDate: DateTime(2026, 6, 20),
        departureDate: DateTime(2026, 6, 23),
        status: StayStatus.active);

    expect(StayService(_FakeStayRepository()).nights(stay), 3);
  });

  test('reducing a stay before arrival is rejected', () async {
    final service = StayService(_FakeStayRepository());
    final stay = StayRecord(
        id: 1,
        reservationId: 3,
        clientId: 7,
        roomId: 12,
        arrivalDate: reservation.arrivalDate,
        departureDate: reservation.departureDate,
        status: StayStatus.active);

    expect(
        () => service.changeDeparture(
            user: admin,
            stay: stay,
            reservation: reservation,
            departureDate: reservation.arrivalDate),
        throwsA(isA<AppException>()));
  });
}

class _FakeStayRepository implements StayRepository {
  _FakeStayRepository({this.room = RoomStatus.clean});

  final RoomStatus room;

  @override
  Future<ReservationRecord?> findReservation(int reservationId) async => null;

  @override
  Future<RoomStatus> roomStatus(int roomId) async => room;

  @override
  Future<StayRecord> checkIn(ReservationRecord reservation,
          {required int userId}) async =>
      StayRecord(
          id: 1,
          reservationId: reservation.id,
          clientId: reservation.clientId,
          roomId: reservation.roomId,
          arrivalDate: reservation.arrivalDate,
          departureDate: reservation.departureDate,
          status: StayStatus.active);

  @override
  Future<List<StayRecord>> activeStays() async => [];

  @override
  Future<bool> hasReservationOverlap(
          {required int roomId,
          required DateTime arrivalDate,
          required DateTime departureDate,
          required int reservationId}) async =>
      false;

  @override
  Future<void> updateDates(
      int stayId, int reservationId, DateTime departureDate,
      {required int userId}) async {}
}
