import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../core/formats/formatters.dart';
import '../../logic/reservations/reservation_service.dart';
import '../../logic/rooms/room_service.dart';
import '../../logic/rooms/room_status.dart';
import '../../logic/reports/report_service.dart';
import '../auth/auth_providers.dart';
import '../design_system/hotelgest_components.dart';
import '../theme/app_theme.dart';

class DashboardPage extends ConsumerStatefulWidget {
  const DashboardPage({super.key});

  @override
  ConsumerState<DashboardPage> createState() => _DashboardPageState();
}

class _DashboardPageState extends ConsumerState<DashboardPage> {
  late Future<_DashboardData> _data;

  @override
  void initState() {
    super.initState();
    _data = _load();
  }

  Future<_DashboardData> _load() async {
    final user = ref.read(sessionProvider)!;
    final now = DateTime.now();
    final today = DateTime(now.year, now.month, now.day);
    final tomorrow = today.add(const Duration(days: 1));
    final monthStart = DateTime(now.year, now.month, 1);
    final rooms = await ref.read(roomServiceProvider).list(user);
    final reservations = await ref
        .read(reservationServiceProvider)
        .list(user, from: today, to: tomorrow);
    ReportData? todayReport;
    ReportData? monthReport;
    if (user.can('reports.read')) {
      final reports = await Future.wait([
        ref.read(reportServiceProvider).load(user,
            from: today, to: tomorrow, roomCount: rooms.length),
        ref.read(reportServiceProvider).load(user,
            from: monthStart, to: tomorrow, roomCount: rooms.length),
      ]);
      todayReport = reports[0];
      monthReport = reports[1];
    }
    return _DashboardData(
      rooms: rooms,
      reservations: reservations,
      todayReport: todayReport,
      monthReport: monthReport,
    );
  }

  void _reload() => setState(() => _data = _load());

  @override
  Widget build(BuildContext context) => FutureBuilder<_DashboardData>(
        future: _data,
        builder: (context, snapshot) {
          if (snapshot.connectionState != ConnectionState.done) {
            return const Center(child: CircularProgressIndicator());
          }
          if (snapshot.hasError) {
            return _DashboardError(message: snapshot.error.toString(), onRetry: _reload);
          }
          return _DashboardContent(data: snapshot.data!);
        },
      );
}

class _DashboardData {
  const _DashboardData({
    required this.rooms,
    required this.reservations,
    required this.todayReport,
    required this.monthReport,
  });

  final List<RoomRecord> rooms;
  final List<ReservationRecord> reservations;
  final ReportData? todayReport;
  final ReportData? monthReport;

  int count(RoomStatus status) => rooms.where((room) => room.status == status).length;

  int get revenueToday => _sum(todayReport?.revenueByService);

  int get revenueMonth => _sum(monthReport?.revenueByService);

  int _sum(Map<String, int>? values) =>
      values?.values.fold<int>(0, (sum, value) => sum + value) ?? 0;
}

class _DashboardContent extends StatelessWidget {
  const _DashboardContent({required this.data});

  final _DashboardData data;

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.fromLTRB(32, 28, 32, 32),
      child: ListView(
        children: [
          Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text('Bonjour, équipe réception',
                        style: Theme.of(context).textTheme.headlineMedium),
                    const SizedBox(height: 6),
                    Text('Voici la situation opérationnelle de votre établissement.',
                        style: Theme.of(context).textTheme.bodyLarge),
                  ],
                ),
              ),
              Text(AppFormatters.date.format(DateTime.now()),
                  style: Theme.of(context).textTheme.labelLarge),
            ],
          ),
          const SizedBox(height: 28),
          Wrap(
            spacing: 14,
            runSpacing: 14,
            children: [
              SizedBox(
                width: 220,
                child: HotelGestMetricCard(
                  label: 'Chambres disponibles',
                  value: '${data.count(RoomStatus.free)} / ${data.rooms.length}',
                  icon: Icons.bed_outlined,
                  accent: AppTheme.success,
                ),
              ),
              SizedBox(
                width: 220,
                child: HotelGestMetricCard(
                  label: 'Chambres occupées',
                  value: '${data.count(RoomStatus.occupied)}',
                  icon: Icons.hotel,
                  accent: AppTheme.blue,
                ),
              ),
              SizedBox(
                width: 220,
                child: HotelGestMetricCard(
                  label: 'Arrivées aujourd’hui',
                  value: '${data.reservations.length}',
                  icon: Icons.login,
                  accent: AppTheme.gold,
                ),
              ),
              SizedBox(
                width: 220,
                child: HotelGestMetricCard(
                  label: 'Recettes du jour',
                  value: AppFormatters.formatAmount(data.revenueToday),
                  icon: Icons.payments_outlined,
                  accent: AppTheme.gold,
                ),
              ),
            ],
          ),
          const SizedBox(height: 28),
          Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Expanded(child: _SituationPanel(data: data)),
              const SizedBox(width: 18),
              Expanded(child: _ArrivalsPanel(reservations: data.reservations)),
            ],
          ),
          const SizedBox(height: 18),
          HotelGestMetricCard(
            label: 'Recettes du mois',
            value: AppFormatters.formatAmount(data.revenueMonth),
            icon: Icons.trending_up,
            accent: AppTheme.blue,
            caption: data.monthReport == null ? 'Rapport indisponible pour ce rôle' : null,
          ),
        ],
      ),
    );
  }
}

class _SituationPanel extends StatelessWidget {
  const _SituationPanel({required this.data});

  final _DashboardData data;

  @override
  Widget build(BuildContext context) => Card(
        child: Padding(
          padding: const EdgeInsets.all(22),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              HotelGestSectionHeader(
                title: 'État du parc chambres',
                action: Text(
                  '${data.todayReport?.occupancyRate.toStringAsFixed(1) ?? '—'} % occupé',
                  style: const TextStyle(color: AppTheme.gold, fontWeight: FontWeight.w700),
                ),
              ),
              const SizedBox(height: 20),
              _StatusRow(label: 'Libres', count: data.count(RoomStatus.free), color: AppTheme.success),
              _StatusRow(label: 'Réservées', count: data.count(RoomStatus.reserved), color: AppTheme.gold),
              _StatusRow(label: 'Occupées', count: data.count(RoomStatus.occupied), color: AppTheme.blue),
              _StatusRow(label: 'Sales', count: data.count(RoomStatus.dirty), color: AppTheme.danger),
              _StatusRow(label: 'Maintenance', count: data.count(RoomStatus.maintenance), color: AppTheme.muted),
            ],
          ),
        ),
      );
}

class _StatusRow extends StatelessWidget {
  const _StatusRow({required this.label, required this.count, required this.color});

  final String label;
  final int count;
  final Color color;

  @override
  Widget build(BuildContext context) => Padding(
        padding: const EdgeInsets.only(bottom: 13),
        child: Row(
          children: [
            Container(width: 9, height: 9, decoration: BoxDecoration(color: color, shape: BoxShape.circle)),
            const SizedBox(width: 10),
            Expanded(child: Text(label)),
            Text('$count', style: const TextStyle(fontWeight: FontWeight.w700)),
          ],
        ),
      );
}

class _ArrivalsPanel extends StatelessWidget {
  const _ArrivalsPanel({required this.reservations});

  final List<ReservationRecord> reservations;

  @override
  Widget build(BuildContext context) => Card(
        child: Padding(
          padding: const EdgeInsets.all(22),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              const HotelGestSectionHeader(title: 'Arrivées du jour'),
              const SizedBox(height: 12),
              if (reservations.isEmpty)
                const Padding(
                  padding: EdgeInsets.symmetric(vertical: 24),
                  child: Text('Aucune arrivée prévue aujourd’hui.'),
                )
              else
                ...reservations.take(5).map(
                      (reservation) => ListTile(
                        contentPadding: EdgeInsets.zero,
                        leading: const CircleAvatar(
                          backgroundColor: Color(0xFFEAF0F8),
                          child: Icon(Icons.person_outline, color: AppTheme.blue),
                        ),
                        title: Text(reservation.number),
                        subtitle: Text('Chambre ${reservation.roomId} · Client ${reservation.clientId}'),
                        trailing: HotelGestStatusBadge(
                          label: reservation.status.label,
                          color: AppTheme.blue,
                        ),
                      ),
                    ),
            ],
          ),
        ),
      );
}

class _DashboardError extends StatelessWidget {
  const _DashboardError({required this.message, required this.onRetry});

  final String message;
  final VoidCallback onRetry;

  @override
  Widget build(BuildContext context) => Center(
        child: Padding(
          padding: const EdgeInsets.all(32),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              const Icon(Icons.cloud_off, size: 40, color: AppTheme.danger),
              const SizedBox(height: 12),
              const Text('Le tableau de bord n’a pas pu charger les données.'),
              const SizedBox(height: 6),
              Text(message, textAlign: TextAlign.center, style: Theme.of(context).textTheme.bodySmall),
              const SizedBox(height: 16),
              OutlinedButton(onPressed: onRetry, child: const Text('Réessayer')),
            ],
          ),
        ),
      );
}
