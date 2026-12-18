import '../../core/errors/app_exception.dart';
import '../auth/auth_models.dart';
import '../reservations/reservation_service.dart';
import '../rooms/room_status.dart';

enum StayStatus {
  active('en cours'),
  completed('terminé');

  const StayStatus(this.label);

  final String label;
}

class StayRecord {
  const StayRecord(
      {required this.id,
      required this.reservationId,
      required this.clientId,
      required this.roomId,
      required this.arrivalDate,
      required this.departureDate,
      required this.status});

  final int id;
  final int reservationId;
  final int clientId;
  final int roomId;
  final DateTime arrivalDate;
  final DateTime departureDate;
  final StayStatus status;
}

abstract interface class StayRepository {
  Future<ReservationRecord?> findReservation(int reservationId);
  Future<RoomStatus> roomStatus(int roomId);
  Future<StayRecord> checkIn(ReservationRecord reservation,
      {required int userId});
  Future<List<StayRecord>> activeStays();
  Future<bool> hasReservationOverlap(
      {required int roomId,
      required DateTime arrivalDate,
      required DateTime departureDate,
      required int reservationId});
  Future<void> updateDates(
      int stayId, int reservationId, DateTime departureDate,
      {required int userId});
}

class StayService {
  StayService(this._repository);

  final StayRepository _repository;

  Future<ReservationRecord?> findReservation(int reservationId) =>
      _repository.findReservation(reservationId);

  Future<StayRecord> checkIn(
      AuthUser user, ReservationRecord reservation) async {
    _ensureCan(user, 'stays.check_in');
    if (reservation.status != ReservationStatus.confirmed) {
      throw const AppException(
          'Seule une réservation confirmée peut donner lieu à une arrivée.');
    }
    final status = await _repository.roomStatus(reservation.roomId);
    if (status == RoomStatus.dirty || status == RoomStatus.maintenance) {
      throw const AppException(
          'Cette chambre ne peut pas recevoir une arrivée dans son état actuel.');
    }
    return _repository.checkIn(reservation, userId: user.id);
  }

  Future<List<StayRecord>> activeStays(AuthUser user) {
    _ensureCan(user, 'stays.read');
    return _repository.activeStays();
  }

  Future<void> changeDeparture(
      {required AuthUser user,
      required StayRecord stay,
      required ReservationRecord reservation,
      required DateTime departureDate}) async {
    _ensureCan(user, 'stays.write');
    if (departureDate.isBefore(stay.arrivalDate) ||
        departureDate.isAtSameMomentAs(stay.arrivalDate)) {
      throw const AppException(
          'La date de départ doit être après la date d’arrivée.');
    }
    if (await _repository.hasReservationOverlap(
        roomId: stay.roomId,
        arrivalDate: stay.arrivalDate,
        departureDate: departureDate,
        reservationId: reservation.id)) {
      throw const AppException(
          'La nouvelle date chevauche une autre réservation.');
    }
    await _repository.updateDates(stay.id, reservation.id, departureDate,
        userId: user.id);
  }

  int nights(StayRecord stay) =>
      stay.departureDate.difference(stay.arrivalDate).inDays;

  void _ensureCan(AuthUser user, String permission) {
    if (!user.can(permission)) {
      throw const AppException(
          'Vous n’avez pas les droits nécessaires pour cette opération.');
    }
  }
}
