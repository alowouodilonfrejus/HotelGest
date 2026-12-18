import '../../core/errors/app_exception.dart';
import '../auth/auth_models.dart';
import 'room_status.dart';

class RoomRecord {
  const RoomRecord(
      {required this.id,
      required this.number,
      required this.categoryId,
      required this.status,
      this.notes});

  final int id;
  final String number;
  final int categoryId;
  final RoomStatus status;
  final String? notes;
}

abstract interface class RoomRepository {
  Future<List<RoomRecord>> list();
  Future<void> updateStatus(int roomId, RoomStatus status,
      {required int userId, String? reason});
}

class RoomService {
  RoomService(this._repository,
      {RoomStatusMachine machine = const RoomStatusMachine()})
      : _machine = machine;

  final RoomRepository _repository;
  final RoomStatusMachine _machine;

  Future<List<RoomRecord>> list(AuthUser user) {
    if (!user.can('rooms.read')) {
      throw const AppException('Vous n’avez pas accès à l’état des chambres.');
    }
    return _repository.list();
  }

  Future<void> changeStatus(
      {required AuthUser user,
      required RoomRecord room,
      required RoomStatus nextStatus,
      String? reason}) async {
    if (!user.can('rooms.write')) {
      throw const AppException(
          'Vous n’avez pas le droit de modifier une chambre.');
    }
    _machine.ensureTransition(room.status, nextStatus);
    await _repository.updateStatus(room.id, nextStatus,
        userId: user.id, reason: reason);
  }
}
