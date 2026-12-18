import 'package:drift/drift.dart';

import '../../logic/clients/client_service.dart';
import '../database/app_database.dart';

class DriftClientRepository implements ClientRepository {
  DriftClientRepository(this._database);

  final AppDatabase _database;

  @override
  Future<List<ClientRecord>> search(String query) async {
    final clients = await (_database.select(_database.clients)
          ..where((client) => client.isDeleted.equals(false)))
        .get();
    final normalized = query.toLowerCase();
    return clients
        .where((client) =>
            normalized.isEmpty ||
            '${client.firstName} ${client.lastName}'
                .toLowerCase()
                .contains(normalized) ||
            client.phone.contains(query))
        .map(_toRecord)
        .toList();
  }

  @override
  Future<ClientRecord> create(ClientInput input, {required int userId}) async {
    final now = DateTime.now();
    final id = await _database.into(_database.clients).insert(
          ClientsCompanion.insert(
            firstName: input.firstName.trim(),
            lastName: input.lastName.trim(),
            phone: input.phone.trim(),
            address: Value(input.address?.trim()),
            nationality: Value(input.nationality?.trim()),
            identityDocument: Value(input.identityDocument?.trim()),
            email: Value(input.email?.trim()),
            updatedAt: Value(now),
            updatedByUserId: Value(userId),
          ),
        );
    return ClientRecord(
      id: id,
      firstName: input.firstName.trim(),
      lastName: input.lastName.trim(),
      phone: input.phone.trim(),
      address: input.address,
      nationality: input.nationality,
      identityDocument: input.identityDocument,
      email: input.email,
    );
  }

  @override
  Future<void> update(int id, ClientInput input, {required int userId}) {
    return (_database.update(_database.clients)
          ..where((client) => client.id.equals(id)))
        .write(
      ClientsCompanion(
        firstName: Value(input.firstName.trim()),
        lastName: Value(input.lastName.trim()),
        phone: Value(input.phone.trim()),
        address: Value(input.address?.trim()),
        nationality: Value(input.nationality?.trim()),
        identityDocument: Value(input.identityDocument?.trim()),
        email: Value(input.email?.trim()),
        updatedAt: Value(DateTime.now()),
        updatedByUserId: Value(userId),
      ),
    );
  }

  @override
  Future<void> delete(int id, {required int userId}) {
    return (_database.update(_database.clients)
          ..where((client) => client.id.equals(id)))
        .write(
      ClientsCompanion(
          isDeleted: const Value(true),
          updatedAt: Value(DateTime.now()),
          updatedByUserId: Value(userId)),
    );
  }

  ClientRecord _toRecord(Client client) => ClientRecord(
        id: client.id,
        firstName: client.firstName,
        lastName: client.lastName,
        phone: client.phone,
        address: client.address,
        nationality: client.nationality,
        identityDocument: client.identityDocument,
        email: client.email,
      );
}
