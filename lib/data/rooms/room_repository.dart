import 'package:drift/drift.dart';

import '../../logic/rooms/room_service.dart';
import '../../logic/rooms/room_status.dart';
import '../database/app_database.dart';

class DriftRoomRepository implements RoomRepository {
  DriftRoomRepository(this._database);

  final AppDatabase _database;

  @override
  Future<List<RoomRecord>> list() async {
    final rooms = await (_database.select(_database.rooms)
          ..where((room) => room.isDeleted.equals(false)))
        .get();
    return rooms
        .map((room) => RoomRecord(
              id: room.id,
              number: room.number,
              categoryId: room.categoryId,
              status: RoomStatus.fromLabel(room.status),
              notes: room.notes,
            ))
        .toList();
  }

  @override
  Future<void> updateStatus(int roomId, RoomStatus status,
      {required int userId, String? reason}) async {
    await _database.transaction(() async {
      final room = await (_database.select(_database.rooms)
            ..where((item) => item.id.equals(roomId)))
          .getSingle();
      await (_database.update(_database.rooms)
            ..where((item) => item.id.equals(roomId)))
          .write(
        RoomsCompanion(
            status: Value(status.label),
            updatedAt: Value(DateTime.now()),
            updatedByUserId: Value(userId)),
      );
      await _database.into(_database.roomStatusHistory).insert(
            RoomStatusHistoryCompanion.insert(
              roomId: roomId,
              fromStatus: Value(room.status),
              toStatus: status.label,
              reason: Value(reason),
              updatedByUserId: Value(userId),
            ),
          );
    });
  }
}
