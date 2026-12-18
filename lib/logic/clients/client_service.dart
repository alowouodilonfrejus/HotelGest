import '../../core/errors/app_exception.dart';
import '../auth/auth_models.dart';

class ClientInput {
  const ClientInput(
      {required this.firstName,
      required this.lastName,
      required this.phone,
      this.address,
      this.nationality,
      this.identityDocument,
      this.email});

  final String firstName;
  final String lastName;
  final String phone;
  final String? address;
  final String? nationality;
  final String? identityDocument;
  final String? email;
}

class ClientRecord extends ClientInput {
  const ClientRecord(
      {required this.id,
      required super.firstName,
      required super.lastName,
      required super.phone,
      super.address,
      super.nationality,
      super.identityDocument,
      super.email});

  final int id;
}

abstract interface class ClientRepository {
  Future<List<ClientRecord>> search(String query);
  Future<ClientRecord> create(ClientInput input, {required int userId});
  Future<void> update(int id, ClientInput input, {required int userId});
  Future<void> delete(int id, {required int userId});
}

class ClientService {
  ClientService(this._repository);

  final ClientRepository _repository;

  Future<List<ClientRecord>> search(AuthUser user, String query) {
    _ensurePermission(user, 'clients.read');
    return _repository.search(query.trim());
  }

  Future<ClientRecord> create(AuthUser user, ClientInput input) {
    _ensurePermission(user, 'clients.write');
    _validate(input);
    return _repository.create(input, userId: user.id);
  }

  Future<void> update(AuthUser user, int id, ClientInput input) {
    _ensurePermission(user, 'clients.write');
    _validate(input);
    return _repository.update(id, input, userId: user.id);
  }

  Future<void> delete(AuthUser user, int id) {
    _ensurePermission(user, 'clients.delete');
    return _repository.delete(id, userId: user.id);
  }

  void _ensurePermission(AuthUser user, String permission) {
    if (!user.can(permission)) {
      throw const AppException(
          'Vous n’avez pas les droits nécessaires pour cette opération.');
    }
  }

  void _validate(ClientInput input) {
    if (input.firstName.trim().isEmpty || input.lastName.trim().isEmpty) {
      throw const AppException('Le prénom et le nom sont obligatoires.');
    }
    if (input.phone.trim().length < 6) {
      throw const AppException('Le numéro de téléphone est invalide.');
    }
  }
}
