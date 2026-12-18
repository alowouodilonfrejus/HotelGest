import 'package:flutter_test/flutter_test.dart';

import 'package:hotelgest/core/errors/app_exception.dart';
import 'package:hotelgest/logic/auth/auth_models.dart';
import 'package:hotelgest/logic/restaurant/restaurant_service.dart';

void main() {
  const server = AuthUser(
      id: 4,
      username: 'serveur',
      displayName: 'Serveur',
      role: UserRole.server,
      permissions: {'consumptions.read', 'consumptions.write'},
      mustChangePassword: false);
  const administrator = AuthUser(
      id: 1,
      username: 'admin',
      displayName: 'Admin',
      role: UserRole.administrator,
      permissions: {'*'},
      mustChangePassword: false);

  test('RG09 records article, quantity, target, unit price and date', () async {
    final repository = _FakeRestaurantRepository();
    final consumption = await RestaurantService(repository).add(
        server, const ConsumptionInput(articleId: 1, quantity: 2, stayId: 8));

    expect(consumption.articleId, 1);
    expect(consumption.quantity, 2);
    expect(consumption.unitPrice, 1500);
    expect(consumption.total, 3000);
    expect(consumption.consumedAt, isNotNull);
  });

  test('RG11 keeps the original price when the article price changes',
      () async {
    final repository = _FakeRestaurantRepository();
    final service = RestaurantService(repository);
    final first = await service.add(
        server, const ConsumptionInput(articleId: 1, quantity: 1, stayId: 8));
    repository.article = const ArticleRecord(
        id: 1,
        name: 'Plat',
        category: 'restaurant',
        unitPrice: 2000,
        isActive: true);

    expect(first.unitPrice, 1500);
    expect(
        (await service.add(server,
                const ConsumptionInput(articleId: 1, quantity: 1, stayId: 8)))
            .unitPrice,
        2000);
  });

  test('server cannot cancel a consumption without the permission', () {
    final consumption = ConsumptionRecord(
        id: 1,
        articleId: 1,
        quantity: 1,
        stayId: 8,
        unitPrice: 1500,
        consumedAt: DateTime.now(),
        status: ConsumptionStatus.active);

    expect(
        () => RestaurantService(_FakeRestaurantRepository())
            .cancel(server, consumption),
        throwsA(isA<AppException>()));
    expect(RestaurantService(_FakeRestaurantRepository()), isNotNull);
    expect(administrator.can('consumptions.cancel'), isTrue);
  });
}

class _FakeRestaurantRepository implements RestaurantRepository {
  ArticleRecord article = const ArticleRecord(
      id: 1,
      name: 'Plat',
      category: 'restaurant',
      unitPrice: 1500,
      isActive: true);

  @override
  Future<List<ArticleRecord>> listArticles() async => [article];

  @override
  Future<ArticleRecord?> findArticle(int id) async =>
      article.id == id ? article : null;

  @override
  Future<List<ConsumptionRecord>> listConsumptions({int? stayId}) async => [];

  @override
  Future<ConsumptionRecord> createConsumption(ConsumptionInput input,
          {required int unitPrice, required int userId}) async =>
      ConsumptionRecord(
          id: 1,
          articleId: input.articleId,
          quantity: input.quantity,
          stayId: input.stayId,
          tableReference: input.tableReference,
          unitPrice: unitPrice,
          consumedAt: DateTime.now(),
          status: ConsumptionStatus.active);

  @override
  Future<void> updateQuantity(int id, int quantity,
      {required int userId}) async {}

  @override
  Future<void> cancelConsumption(int id, {required int userId}) async {}
}
