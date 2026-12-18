import 'package:drift/native.dart';
import 'package:flutter_test/flutter_test.dart';

import 'package:hotelgest/data/database/app_database.dart';

void main() {
  test('creates the phase one schema', () async {
    final database = AppDatabase(NativeDatabase.memory());

    expect(await database.select(database.roles).get(), isEmpty);

    await database.close();
  });
}
