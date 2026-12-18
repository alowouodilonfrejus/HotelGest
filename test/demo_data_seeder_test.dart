import 'package:drift/native.dart';
import 'package:flutter_test/flutter_test.dart';

import 'package:hotelgest/data/auth/auth_repository.dart';
import 'package:hotelgest/data/database/app_database.dart';
import 'package:hotelgest/logic/auth/password_service.dart';

void main() {
  test('first administrator creation seeds the HotelGest demo catalog',
      () async {
    final database = AppDatabase(NativeDatabase.memory());
    final repository = DriftAuthRepository(database);

    await repository.createFirstAdmin(
        username: 'admin',
        displayName: 'Administrateur',
        passwordHash: const PasswordService().hash('HotelGest1'));

    expect(await database.select(database.users).get(), hasLength(3));
    expect(await database.select(database.roles).get(), hasLength(4));
    expect(await database.select(database.rooms).get(), hasLength(25));
    expect(await database.select(database.seasons).get(), hasLength(3));
    expect(await database.select(database.seasonRates).get(), hasLength(9));
    expect(await database.select(database.articles).get(), hasLength(8));
    expect(await database.select(database.paymentMethods).get(), hasLength(2));
    expect(await database.select(database.services).get(), hasLength(2));

    await database.close();
  });
}
