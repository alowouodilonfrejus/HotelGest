import '../../core/errors/app_exception.dart';
import '../auth/auth_models.dart';

class ArticleRecord {
  const ArticleRecord(
      {required this.id,
      required this.name,
      required this.category,
      required this.unitPrice,
      required this.isActive});

  final int id;
  final String name;
  final String category;
  final int unitPrice;
  final bool isActive;
}

class ConsumptionInput {
  const ConsumptionInput(
      {required this.articleId,
      required this.quantity,
      this.stayId,
      this.tableReference});

  final int articleId;
  final int quantity;
  final int? stayId;
  final String? tableReference;
}

class ConsumptionRecord extends ConsumptionInput {
  const ConsumptionRecord(
      {required this.id,
      required this.unitPrice,
      required this.consumedAt,
      required this.status,
      required super.articleId,
      required super.quantity,
      super.stayId,
      super.tableReference});

  final int id;
  final int unitPrice;
  final DateTime consumedAt;
  final ConsumptionStatus status;

  int get total => quantity * unitPrice;
}

enum ConsumptionStatus {
  active('active'),
  cancelled('annulée');

  const ConsumptionStatus(this.label);

  final String label;
}

abstract interface class RestaurantRepository {
  Future<List<ArticleRecord>> listArticles();
  Future<ArticleRecord?> findArticle(int id);
  Future<List<ConsumptionRecord>> listConsumptions({int? stayId});
  Future<ConsumptionRecord> createConsumption(ConsumptionInput input,
      {required int unitPrice, required int userId});
  Future<void> updateQuantity(int id, int quantity, {required int userId});
  Future<void> cancelConsumption(int id, {required int userId});
}

class RestaurantService {
  RestaurantService(this._repository);

  final RestaurantRepository _repository;

  Future<List<ArticleRecord>> listArticles(AuthUser user) {
    _ensureCan(user, 'consumptions.read');
    return _repository.listArticles();
  }

  Future<List<ConsumptionRecord>> listConsumptions(AuthUser user,
      {int? stayId}) {
    _ensureCan(user, 'consumptions.read');
    return _repository.listConsumptions(stayId: stayId);
  }

  Future<ConsumptionRecord> add(AuthUser user, ConsumptionInput input) async {
    _ensureCan(user, 'consumptions.write');
    _validate(input);
    final article = await _repository.findArticle(input.articleId);
    if (article == null || !article.isActive) {
      throw const AppException('Cet article est introuvable ou inactif.');
    }
    return _repository.createConsumption(input,
        unitPrice: article.unitPrice, userId: user.id);
  }

  Future<void> updateQuantity(
      AuthUser user, ConsumptionRecord consumption, int quantity) async {
    _ensureCan(user, 'consumptions.write');
    if (consumption.status == ConsumptionStatus.cancelled) {
      throw const AppException(
          'Une consommation annulée ne peut plus être modifiée.');
    }
    if (quantity <= 0) {
      throw const AppException('La quantité doit être supérieure à zéro.');
    }
    await _repository.updateQuantity(consumption.id, quantity, userId: user.id);
  }

  Future<void> cancel(AuthUser user, ConsumptionRecord consumption) {
    _ensureCan(user, 'consumptions.cancel');
    if (consumption.status == ConsumptionStatus.cancelled) {
      throw const AppException('Cette consommation est déjà annulée.');
    }
    return _repository.cancelConsumption(consumption.id, userId: user.id);
  }

  void _validate(ConsumptionInput input) {
    if (input.articleId <= 0) {
      throw const AppException('L’article est obligatoire.');
    }
    if (input.quantity <= 0) {
      throw const AppException('La quantité doit être supérieure à zéro.');
    }
    if (input.stayId == null &&
        (input.tableReference == null ||
            input.tableReference!.trim().isEmpty)) {
      throw const AppException('Indiquez un séjour ou une table.');
    }
  }

  void _ensureCan(AuthUser user, String permission) {
    if (!user.can(permission)) {
      throw const AppException(
          'Vous n’avez pas les droits nécessaires pour cette opération.');
    }
  }
}
