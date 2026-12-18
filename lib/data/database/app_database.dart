import 'package:drift/drift.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import 'tables.dart';

part 'app_database.g.dart';

@DriftDatabase(
  tables: [
    Users,
    Roles,
    RoomCategories,
    Rooms,
    Seasons,
    SeasonRates,
    Services,
    PaymentMethods,
    Clients,
    Reservations,
    Stays,
    Articles,
    Consumptions,
    Invoices,
    InvoiceLines,
    Payments,
    RoomStatusHistory,
    AuditLog,
    Documents,
    Settings,
  ],
)
class AppDatabase extends _$AppDatabase {
  AppDatabase(super.executor);

  @override
  int get schemaVersion => 1;

  @override
  MigrationStrategy get migration => MigrationStrategy(
        onCreate: (Migrator m) => m.createAll(),
        onUpgrade: (Migrator m, int from, int to) async {
          if (from < 1) {
            await m.createAll();
          }
        },
      );
}

final databaseProvider = Provider<AppDatabase>((ref) {
  throw StateError('The database provider must be overridden at startup.');
});

final databasePathProvider = Provider<String>((ref) {
  throw StateError('The database path provider must be overridden at startup.');
});
