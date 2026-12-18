import '../../core/errors/app_exception.dart';
import '../auth/auth_models.dart';

class ReportData {
  const ReportData(
      {required this.from,
      required this.to,
      required this.occupancyRate,
      required this.revenueByService,
      required this.revenueByPaymentMethod,
      required this.roomStatusCounts,
      required this.maintenanceRooms});

  final DateTime from;
  final DateTime to;
  final double occupancyRate;
  final Map<String, int> revenueByService;
  final Map<String, int> revenueByPaymentMethod;
  final Map<String, int> roomStatusCounts;
  final List<String> maintenanceRooms;
}

abstract interface class ReportRepository {
  Future<ReportData> load(
      {required DateTime from, required DateTime to, required int roomCount});
}

class ReportService {
  ReportService(this._repository);

  final ReportRepository _repository;

  Future<ReportData> load(AuthUser user,
      {required DateTime from, required DateTime to, int roomCount = 25}) {
    if (!user.can('reports.read')) {
      throw const AppException('Vous n’avez pas accès aux rapports.');
    }
    if (!to.isAfter(from)) {
      throw const AppException(
          'La date de fin doit être après la date de début.');
    }
    return _repository.load(from: from, to: to, roomCount: roomCount);
  }
}
