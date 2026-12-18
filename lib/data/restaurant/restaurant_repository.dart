import 'package:drift/drift.dart';

import '../../logic/restaurant/restaurant_service.dart';
import '../database/app_database.dart';

class DriftRestaurantRepository implements RestaurantRepository {
  DriftRestaurantRepository(this._database);

  final AppDatabase _database;

  @override
  Future<List<ArticleRecord>> listArticles() async {
    final rows = await (_database.select(_database.articles)
          ..where((article) => article.isDeleted.equals(false)))
        .get();
    return rows.map(_toArticle).toList();
  }

  @override
  Future<ArticleRecord?> findArticle(int id) async {
    final row = await (_database.select(_database.articles)
          ..where((article) => article.id.equals(id))
          ..where((article) => article.isDeleted.equals(false)))
        .getSingleOrNull();
    return row == null ? null : _toArticle(row);
  }

  @override
  Future<List<ConsumptionRecord>> listConsumptions({int? stayId}) async {
    final query = _database.select(_database.consumptions)
      ..where((consumption) => consumption.isDeleted.equals(false))
      ..where((consumption) =>
          consumption.status.equals(ConsumptionStatus.active.label));
    if (stayId != null) {
      query.where((consumption) => consumption.stayId.equals(stayId));
    }
    final rows = await query.get();
    return rows.map(_toConsumption).toList();
  }

  @override
  Future<ConsumptionRecord> createConsumption(ConsumptionInput input,
      {required int unitPrice, required int userId}) async {
    final now = DateTime.now();
    final id = await _database.into(_database.consumptions).insert(
          ConsumptionsCompanion.insert(
            articleId: input.articleId,
            stayId: Value(input.stayId),
            tableReference: Value(input.tableReference?.trim()),
            quantity: input.quantity,
            unitPrice: unitPrice,
            consumedAt: now,
            status: ConsumptionStatus.active.label,
            updatedAt: Value(now),
            updatedByUserId: Value(userId),
          ),
        );
    return ConsumptionRecord(
        id: id,
        articleId: input.articleId,
        quantity: input.quantity,
        stayId: input.stayId,
        tableReference: input.tableReference,
        unitPrice: unitPrice,
        consumedAt: now,
        status: ConsumptionStatus.active);
  }

  @override
  Future<void> updateQuantity(int id, int quantity, {required int userId}) {
    return (_database.update(_database.consumptions)
          ..where((consumption) => consumption.id.equals(id)))
        .write(ConsumptionsCompanion(
            quantity: Value(quantity),
            updatedAt: Value(DateTime.now()),
            updatedByUserId: Value(userId)));
  }

  @override
  Future<void> cancelConsumption(int id, {required int userId}) {
    return (_database.update(_database.consumptions)
          ..where((consumption) => consumption.id.equals(id)))
        .write(ConsumptionsCompanion(
            status: Value(ConsumptionStatus.cancelled.label),
            updatedAt: Value(DateTime.now()),
            updatedByUserId: Value(userId)));
  }

  ArticleRecord _toArticle(Article article) => ArticleRecord(
      id: article.id,
      name: article.name,
      category: article.category,
      unitPrice: article.unitPrice,
      isActive: article.isActive);

  ConsumptionRecord _toConsumption(Consumption consumption) =>
      ConsumptionRecord(
          id: consumption.id,
          articleId: consumption.articleId,
          quantity: consumption.quantity,
          stayId: consumption.stayId,
          tableReference: consumption.tableReference,
          unitPrice: consumption.unitPrice,
          consumedAt: consumption.consumedAt,
          status: ConsumptionStatus.values.firstWhere(
              (status) => status.label == consumption.status,
              orElse: () => ConsumptionStatus.active));
}
