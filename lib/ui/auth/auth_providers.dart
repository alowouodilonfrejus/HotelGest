import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../data/auth/auth_repository.dart';
import '../../data/clients/client_repository.dart';
import '../../data/database/app_database.dart';
import '../../data/rooms/room_repository.dart';
import '../../data/reservations/reservation_repository.dart';
import '../../data/stays/stay_repository.dart';
import '../../data/restaurant/restaurant_repository.dart';
import '../../data/billing/billing_repository.dart';
import '../../data/reports/report_repository.dart';
import '../../logic/clients/client_service.dart';
import '../../logic/auth/auth_models.dart';
import '../../logic/auth/auth_service.dart';
import '../../logic/rooms/room_service.dart';
import '../../logic/reservations/reservation_service.dart';
import '../../logic/stays/stay_service.dart';
import '../../logic/restaurant/restaurant_service.dart';
import '../../logic/billing/billing_service.dart';
import '../../logic/backup/backup_service.dart';
import '../../logic/exports/export_service.dart';
import '../../logic/reports/report_service.dart';

final authServiceProvider = Provider<AuthService>((ref) {
  final database = ref.watch(databaseProvider);
  return AuthService(
    repository: DriftAuthRepository(database),
    auditRepository: DriftAuditRepository(database),
  );
});

final sessionProvider = StateProvider<AuthUser?>((ref) => null);
final lastActivityProvider = StateProvider<DateTime>((ref) => DateTime.now());

final clientServiceProvider = Provider<ClientService>((ref) {
  return ClientService(DriftClientRepository(ref.watch(databaseProvider)));
});

final roomServiceProvider = Provider<RoomService>((ref) {
  return RoomService(DriftRoomRepository(ref.watch(databaseProvider)));
});

final reservationServiceProvider = Provider<ReservationService>((ref) {
  return ReservationService(
      DriftReservationRepository(ref.watch(databaseProvider)));
});

final stayServiceProvider = Provider<StayService>((ref) {
  return StayService(DriftStayRepository(ref.watch(databaseProvider)));
});

final restaurantServiceProvider = Provider<RestaurantService>((ref) {
  return RestaurantService(
      DriftRestaurantRepository(ref.watch(databaseProvider)));
});

final billingServiceProvider = Provider<BillingService>((ref) {
  return BillingService(DriftBillingRepository(ref.watch(databaseProvider)));
});

final reportServiceProvider = Provider<ReportService>((ref) {
  return ReportService(DriftReportRepository(ref.watch(databaseProvider)));
});

final exportServiceProvider =
    Provider<ExportService>((ref) => const ExportService());
final backupServiceProvider =
    Provider<BackupService>((ref) => const BackupService());
