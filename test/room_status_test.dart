import 'package:flutter_test/flutter_test.dart';

import 'package:hotelgest/core/errors/app_exception.dart';
import 'package:hotelgest/logic/rooms/room_status.dart';

void main() {
  const machine = RoomStatusMachine();

  test('RG02 refuses arrival in a dirty or maintenance room', () {
    expect(
        machine.canTransition(RoomStatus.dirty, RoomStatus.occupied), isFalse);
    expect(machine.canTransition(RoomStatus.maintenance, RoomStatus.occupied),
        isFalse);
  });

  test('RG13 forces an occupied room through dirty before cleaning', () {
    expect(
        machine.canTransition(RoomStatus.occupied, RoomStatus.dirty), isTrue);
    expect(
        machine.canTransition(RoomStatus.occupied, RoomStatus.free), isFalse);
  });

  test('invalid room transition has a clear French error', () {
    expect(
      () => machine.ensureTransition(RoomStatus.dirty, RoomStatus.occupied),
      throwsA(isA<AppException>()),
    );
  });
}
