import 'dart:convert';

import 'package:drift/drift.dart';

import '../database/app_database.dart';

class DemoDataSeeder {
  DemoDataSeeder(this._database);

  final AppDatabase _database;

  Future<void> seed({required String temporaryPasswordHash}) async {
    await _database.transaction(() async {
      final roles = await _ensureRoles();
      await _ensureUsers(roles, temporaryPasswordHash);
      await _ensureCatalog();
    });
  }

  Future<Map<String, int>> _ensureRoles() async {
    const permissions = {
      'administrator': ['*'],
      'receptionist': [
        'clients.read',
        'clients.write',
        'reservations.read',
        'reservations.write',
        'reservations.cancel',
        'stays.read',
        'stays.check_in',
        'stays.write',
        'consumptions.read',
        'invoices.read',
        'invoices.write',
        'payments.write',
        'invoices.close',
        'reports.read'
      ],
      'server': ['consumptions.read', 'consumptions.write'],
      'housekeeper': ['rooms.read', 'rooms.write'],
    };
    final result = <String, int>{};
    for (final entry in permissions.entries) {
      final existing = await (_database.select(_database.roles)
            ..where((role) => role.name.equals(entry.key)))
          .getSingleOrNull();
      result[entry.key] = existing?.id ??
          await _database.into(_database.roles).insert(RolesCompanion.insert(
              name: entry.key, permissionsJson: jsonEncode(entry.value)));
    }
    return result;
  }

  Future<void> _ensureUsers(
      Map<String, int> roles, String temporaryPasswordHash) async {
    final existing = await (_database.select(_database.users)
          ..where((user) => user.isDeleted.equals(false)))
        .get();
    final usernames = existing.map((user) => user.username).toSet();
    final users = [
      ('reception', 'Réception', 'receptionist'),
      ('serveur', 'Serveur', 'server')
    ];
    for (final user in users) {
      if (!usernames.contains(user.$1)) {
        await _database.into(_database.users).insert(UsersCompanion.insert(
            username: user.$1,
            displayName: user.$2,
            passwordHash: temporaryPasswordHash,
            roleId: roles[user.$3]!));
      }
    }
  }

  Future<void> _ensureCatalog() async {
    final categories = await (_database.select(_database.roomCategories)
          ..where((item) => item.isDeleted.equals(false)))
        .get();
    if (categories.isEmpty) {
      final standard = await _database.into(_database.roomCategories).insert(
          RoomCategoriesCompanion.insert(
              name: 'Standard',
              capacity: 2,
              description: const Value('Chambre double')));
      final confort = await _database.into(_database.roomCategories).insert(
          RoomCategoriesCompanion.insert(
              name: 'Confort',
              capacity: 2,
              description: const Value('Chambre supérieure')));
      final suite = await _database.into(_database.roomCategories).insert(
          RoomCategoriesCompanion.insert(
              name: 'Suite',
              capacity: 4,
              description: const Value('Suite familiale')));
      for (var number = 1; number <= 25; number++) {
        final categoryId = number <= 15
            ? standard
            : number <= 22
                ? confort
                : suite;
        await _database.into(_database.rooms).insert(RoomsCompanion.insert(
            number: '$number', categoryId: categoryId, status: 'propre'));
      }
      await _ensureSeasons([standard, confort, suite]);
    }
    if ((await _database.select(_database.paymentMethods).get()).isEmpty) {
      await _database
          .into(_database.paymentMethods)
          .insert(PaymentMethodsCompanion.insert(name: 'Espèces'));
      await _database
          .into(_database.paymentMethods)
          .insert(PaymentMethodsCompanion.insert(name: 'Mobile Money'));
    }
    if ((await _database.select(_database.articles).get()).isEmpty) {
      final articles = [
        ('Poulet braisé', 'restaurant', 4500),
        ('Poisson grillé', 'restaurant', 5000),
        ('Riz sauce arachide', 'restaurant', 3000),
        ('Salade fraîche', 'restaurant', 2000),
        ('Eau minérale', 'bar', 1000),
        ('Jus de bissap', 'bar', 1500),
        ('Bière locale', 'bar', 2000),
        ('Cocktail maison', 'bar', 3500)
      ];
      for (final article in articles) {
        await _database.into(_database.articles).insert(
            ArticlesCompanion.insert(
                name: article.$1, category: article.$2, unitPrice: article.$3));
      }
    }
    if ((await _database.select(_database.services).get()).isEmpty) {
      await _database.into(_database.services).insert(ServicesCompanion.insert(
          name: 'Restaurant',
          description: const Value('Service de restauration')));
      await _database.into(_database.services).insert(ServicesCompanion.insert(
          name: 'Bar', description: const Value('Service du bar')));
    }
  }

  Future<void> _ensureSeasons(List<int> categories) async {
    if ((await _database.select(_database.seasons).get()).isNotEmpty) return;
    final year = DateTime.now().year;
    final definitions = [
      ('Basse saison', DateTime(year, 1, 1), DateTime(year, 6, 1)),
      ('Moyenne saison', DateTime(year, 6, 1), DateTime(year, 10, 1)),
      ('Haute saison', DateTime(year, 10, 1), DateTime(year + 1, 1, 1))
    ];
    for (var index = 0; index < definitions.length; index++) {
      final definition = definitions[index];
      final seasonId = await _database.into(_database.seasons).insert(
          SeasonsCompanion.insert(
              name: definition.$1,
              startsOn: definition.$2,
              endsOn: definition.$3));
      for (var categoryIndex = 0;
          categoryIndex < categories.length;
          categoryIndex++) {
        await _database.into(_database.seasonRates).insert(
            SeasonRatesCompanion.insert(
                seasonId: seasonId,
                categoryId: categories[categoryIndex],
                nightlyRate: 15000 + index * 5000 + categoryIndex * 5000));
      }
    }
  }
}
