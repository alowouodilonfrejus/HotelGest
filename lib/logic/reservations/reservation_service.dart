import '../../core/errors/app_exception.dart';
import '../auth/auth_models.dart';

enum ReservationStatus {
  draft('brouillon'),
  confirmed('confirmée'),
  cancelled('annulée');

  const ReservationStatus(this.label);

  final String label;
}

class ReservationInput {
  const ReservationInput(
      {required this.number,
      required this.clientId,
      required this.roomId,
      required this.arrivalDate,
      required this.departureDate,
      this.depositAmount = 0,
      this.depositPaymentMethodId,
      this.depositReceipt,
      this.notes});

  final String number;
  final int clientId;
  final int roomId;
  final DateTime arrivalDate;
  final DateTime departureDate;
  final int depositAmount;
  final int? depositPaymentMethodId;
  final String? depositReceipt;
  final String? notes;
}

class ReservationRecord extends ReservationInput {
  const ReservationRecord(
      {required this.id,
      required this.status,
      required super.number,
      required super.clientId,
      required super.roomId,
      required super.arrivalDate,
      required super.departureDate,
      super.depositAmount,
      super.depositPaymentMethodId,
      super.depositReceipt,
      super.notes});

  final int id;
  final ReservationStatus status;
}

abstract interface class ReservationRepository {
  Future<bool> hasConfirmedOverlap(
      {required int roomId,
      required DateTime arrivalDate,
      required DateTime departureDate});
  Future<ReservationRecord> create(ReservationInput input,
      {required int userId});
  Future<List<ReservationRecord>> list(
      {required DateTime from, required DateTime to});
  Future<void> cancel(int id, {required String reason, required int userId});
}

class ReservationCalculator {
  const ReservationCalculator();

  int nights(DateTime arrivalDate, DateTime departureDate) {
    final arrival =
        DateTime(arrivalDate.year, arrivalDate.month, arrivalDate.day);
    final departure =
        DateTime(departureDate.year, departureDate.month, departureDate.day);
    return departure.difference(arrival).inDays;
  }

  int accommodationTotal(
      {required DateTime arrivalDate,
      required DateTime departureDate,
      required int Function(DateTime night) rateForNight}) {
    final count = nights(arrivalDate, departureDate);
    return List<int>.generate(
            count,
            (index) => rateForNight(DateTime(
                arrivalDate.year, arrivalDate.month, arrivalDate.day + index)))
        .fold(0, (sum, rate) => sum + rate);
  }

  int seasonalAccommodationTotal({
    required DateTime arrivalDate,
    required DateTime departureDate,
    required List<SeasonRate> rates,
  }) {
    return accommodationTotal(
      arrivalDate: arrivalDate,
      departureDate: departureDate,
      rateForNight: (night) {
        for (final rate in rates) {
          if (!night.isBefore(rate.startsOn) && night.isBefore(rate.endsOn)) {
            return rate.nightlyRate;
          }
        }
        throw const AppException(
            'Aucun tarif saisonnier n’est défini pour cette nuit.');
      },
    );
  }

  double occupancyRate(
      {required int soldNights,
      required int roomCount,
      required DateTime from,
      required DateTime to}) {
    final days = nights(from, to);
    if (days <= 0 || roomCount <= 0) return 0;
    return soldNights / (roomCount * days) * 100;
  }
}

class SeasonRate {
  const SeasonRate({
    required this.startsOn,
    required this.endsOn,
    required this.nightlyRate,
  });

  final DateTime startsOn;
  final DateTime endsOn;
  final int nightlyRate;
}

class ReservationService {
  ReservationService(this._repository,
      {ReservationCalculator calculator = const ReservationCalculator()})
      : _calculator = calculator;

  final ReservationRepository _repository;
  final ReservationCalculator _calculator;

  Future<ReservationRecord> create(
      AuthUser user, ReservationInput input) async {
    _ensureCan(user, 'reservations.write');
    _validate(input);
    if (await _repository.hasConfirmedOverlap(
        roomId: input.roomId,
        arrivalDate: input.arrivalDate,
        departureDate: input.departureDate)) {
      throw const AppException(
          'Cette chambre est déjà réservée sur cette période.');
    }
    return _repository.create(input, userId: user.id);
  }

  Future<List<ReservationRecord>> list(AuthUser user,
      {required DateTime from, required DateTime to}) {
    _ensureCan(user, 'reservations.read');
    return _repository.list(from: from, to: to);
  }

  Future<void> cancel(
      AuthUser user, ReservationRecord reservation, String reason) {
    _ensureCan(user, 'reservations.cancel');
    if (reason.trim().isEmpty) {
      throw const AppException('Le motif d’annulation est obligatoire.');
    }
    if (reservation.status == ReservationStatus.cancelled) {
      throw const AppException('Cette réservation est déjà annulée.');
    }
    return _repository.cancel(reservation.id,
        reason: reason.trim(), userId: user.id);
  }

  int nights(DateTime arrivalDate, DateTime departureDate) =>
      _calculator.nights(arrivalDate, departureDate);

  double occupancyRate(
          {required int soldNights,
          required int roomCount,
          required DateTime from,
          required DateTime to}) =>
      _calculator.occupancyRate(
          soldNights: soldNights, roomCount: roomCount, from: from, to: to);

  void _ensureCan(AuthUser user, String permission) {
    if (!user.can(permission)) {
      throw const AppException(
          'Vous n’avez pas les droits nécessaires pour cette opération.');
    }
  }

  void _validate(ReservationInput input) {
    if (input.number.trim().isEmpty) {
      throw const AppException('Le numéro de réservation est obligatoire.');
    }
    if (input.clientId <= 0 || input.roomId <= 0) {
      throw const AppException('Le client et la chambre sont obligatoires.');
    }
    if (_calculator.nights(input.arrivalDate, input.departureDate) <= 0) {
      throw const AppException(
          'La date de départ doit être après la date d’arrivée.');
    }
    if (input.depositAmount < 0) {
      throw const AppException('L’acompte ne peut pas être négatif.');
    }
  }
}
