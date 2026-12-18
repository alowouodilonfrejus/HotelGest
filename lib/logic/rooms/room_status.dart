import '../../core/errors/app_exception.dart';

enum RoomStatus {
  free('libre'),
  reserved('réservée'),
  occupied('occupée'),
  dirty('sale'),
  clean('propre'),
  maintenance('en maintenance');

  const RoomStatus(this.label);

  final String label;

  static RoomStatus fromLabel(String value) => RoomStatus.values.firstWhere(
        (status) => status.label == value,
        orElse: () => RoomStatus.free,
      );
}

class RoomStatusMachine {
  const RoomStatusMachine();

  static const _allowed = {
    RoomStatus.free: {
      RoomStatus.reserved,
      RoomStatus.occupied,
      RoomStatus.maintenance
    },
    RoomStatus.reserved: {
      RoomStatus.free,
      RoomStatus.occupied,
      RoomStatus.maintenance
    },
    RoomStatus.occupied: {RoomStatus.dirty, RoomStatus.maintenance},
    RoomStatus.dirty: {RoomStatus.clean, RoomStatus.maintenance},
    RoomStatus.clean: {
      RoomStatus.free,
      RoomStatus.reserved,
      RoomStatus.occupied,
      RoomStatus.maintenance
    },
    RoomStatus.maintenance: {RoomStatus.clean, RoomStatus.free},
  };

  bool canTransition(RoomStatus from, RoomStatus to) =>
      _allowed[from]!.contains(to);

  void ensureTransition(RoomStatus from, RoomStatus to) {
    if (!canTransition(from, to)) {
      throw AppException(
          'Transition impossible : ${from.label} vers ${to.label}.');
    }
  }
}
