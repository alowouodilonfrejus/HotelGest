import 'package:flutter_test/flutter_test.dart';

import 'package:hotelgest/core/errors/app_exception.dart';
import 'package:hotelgest/logic/auth/auth_models.dart';
import 'package:hotelgest/logic/reservations/reservation_service.dart';

void main() {
  const admin = AuthUser(
      id: 1,
      username: 'admin',
      displayName: 'Admin',
      role: UserRole.administrator,
      permissions: {'*'},
      mustChangePassword: false);
  final arrival = DateTime(2026, 6, 20);
  final departure = DateTime(2026, 6, 23);

  test('RG01 rejects two confirmed reservations on the same room', () async {
    final repository = _FakeReservationRepository()..hasOverlap = true;
    final service = ReservationService(repository);

    expect(
      () => service.create(
          admin,
          ReservationInput(
              number: 'RES-1',
              clientId: 1,
              roomId: 12,
              arrivalDate: arrival,
              departureDate: departure)),
      throwsA(isA<AppException>()),
    );
  });

  test('RG03 calculates nights as departure minus arrival', () {
    expect(const ReservationCalculator().nights(arrival, departure), 3);
  });

  test('RG04 and RG05 sum one rate for each night', () {
    final total = const ReservationCalculator().accommodationTotal(
        arrivalDate: arrival,
        departureDate: departure,
        rateForNight: (_) => 15000);
    expect(total, 45000);
  });

  test('RG04 selects the season rate for each individual night', () {
    final total = const ReservationCalculator().seasonalAccommodationTotal(
      arrivalDate: arrival,
      departureDate: departure,
      rates: [
        SeasonRate(
            startsOn: DateTime(2026, 6, 20),
            endsOn: DateTime(2026, 6, 22),
            nightlyRate: 15000),
        SeasonRate(
            startsOn: DateTime(2026, 6, 22),
            endsOn: DateTime(2026, 6, 23),
            nightlyRate: 20000),
      ],
    );
    expect(total, 50000);
  });

  test('RG06 calculates occupation over rooms and days', () {
    final rate = const ReservationCalculator().occupancyRate(
        soldNights: 10, roomCount: 25, from: arrival, to: departure);
    expect(rate, closeTo(13.333, 0.001));
  });

  test('RG12 requires a cancellation reason', () async {
    final reservation = ReservationRecord(
        id: 1,
        status: ReservationStatus.confirmed,
        number: 'RES-1',
        clientId: 1,
        roomId: 12,
        arrivalDate: arrival,
        departureDate: departure);
    final service = ReservationService(_FakeReservationRepository());

    expect(() => service.cancel(admin, reservation, ''),
        throwsA(isA<AppException>()));
  });

  test('RG15 and RG16 reject missing numbers and invalid dates', () async {
    final service = ReservationService(_FakeReservationRepository());
    final invalid = ReservationInput(
        number: '',
        clientId: 1,
        roomId: 12,
        arrivalDate: departure,
        departureDate: arrival);

    expect(() => service.create(admin, invalid), throwsA(isA<AppException>()));
  });
}

class _FakeReservationRepository implements ReservationRepository {
  bool hasOverlap = false;

  @override
  Future<bool> hasConfirmedOverlap(
          {required int roomId,
          required DateTime arrivalDate,
          required DateTime departureDate}) async =>
      hasOverlap;

  @override
  Future<ReservationRecord> create(ReservationInput input,
          {required int userId}) async =>
      ReservationRecord(
          id: 1,
          status: ReservationStatus.confirmed,
          number: input.number,
          clientId: input.clientId,
          roomId: input.roomId,
          arrivalDate: input.arrivalDate,
          departureDate: input.departureDate,
          depositAmount: input.depositAmount);

  @override
  Future<List<ReservationRecord>> list(
          {required DateTime from, required DateTime to}) async =>
      [];

  @override
  Future<void> cancel(int id,
      {required String reason, required int userId}) async {}
}
