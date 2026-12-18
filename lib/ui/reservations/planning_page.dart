import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:intl/intl.dart';

import '../../core/formats/formatters.dart';
import '../../logic/reservations/reservation_service.dart';
import '../auth/auth_providers.dart';

class PlanningPage extends ConsumerStatefulWidget {
  const PlanningPage({super.key});

  @override
  ConsumerState<PlanningPage> createState() => _PlanningPageState();
}

class _PlanningPageState extends ConsumerState<PlanningPage> {
  var _period = 'semaine';
  late DateTime _anchor;
  late Future<List<ReservationRecord>> _reservations;

  @override
  void initState() {
    super.initState();
    _anchor = DateTime.now();
    _reservations = _loadReservations();
  }

  DateTime get _from => DateTime(_anchor.year, _anchor.month,
      _anchor.day - (_period == 'semaine' ? _anchor.weekday - 1 : 0));
  DateTime get _to => _period == 'jour'
      ? _from.add(const Duration(days: 1))
      : _from.add(Duration(days: _period == 'semaine' ? 7 : 30));

  Future<List<ReservationRecord>> _loadReservations() => ref
      .read(reservationServiceProvider)
      .list(ref.read(sessionProvider)!, from: _from, to: _to);

  void _reload() => setState(() => _reservations = _loadReservations());

  Future<void> _createReservation() async {
    final input = await showDialog<ReservationInput>(
        context: context, builder: (_) => const _ReservationDialog());
    if (input == null || !mounted) return;
    try {
      await ref
          .read(reservationServiceProvider)
          .create(ref.read(sessionProvider)!, input);
      if (!mounted) return;
      _reload();
    } catch (error) {
      if (mounted) {
        ScaffoldMessenger.of(context)
            .showSnackBar(SnackBar(content: Text(error.toString())));
      }
    }
  }

  void _move(int days) {
    setState(() {
      _anchor = _anchor.add(Duration(days: days));
      _reservations = _loadReservations();
    });
  }

  @override
  Widget build(BuildContext context) => Padding(
        padding: const EdgeInsets.all(32),
        child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
          Row(children: [
            Expanded(
                child: Text('Planning',
                    style: Theme.of(context).textTheme.headlineMedium)),
            FilledButton.icon(
                onPressed: _createReservation,
                icon: const Icon(Icons.add),
                label: const Text('Nouvelle réservation')),
          ]),
          const SizedBox(height: 8),
          Row(children: [
            IconButton(
                onPressed: () => _move(-(_period == 'jour'
                    ? 1
                    : _period == 'semaine'
                        ? 7
                        : 30)),
                icon: const Icon(Icons.chevron_left)),
            Text(
                '${AppFormatters.date.format(_from)} – ${AppFormatters.date.format(_to.subtract(const Duration(days: 1)))}'),
            IconButton(
                onPressed: () => _move(_period == 'jour'
                    ? 1
                    : _period == 'semaine'
                        ? 7
                        : 30),
                icon: const Icon(Icons.chevron_right)),
            const SizedBox(width: 20),
            SegmentedButton<String>(
                segments: const [
                  ButtonSegment(value: 'jour', label: Text('Jour')),
                  ButtonSegment(value: 'semaine', label: Text('Semaine')),
                  ButtonSegment(value: 'période', label: Text('Période'))
                ],
                selected: {
                  _period
                },
                onSelectionChanged: (selection) {
                  setState(() {
                    _period = selection.first;
                    _reservations = _loadReservations();
                  });
                }),
          ]),
          const SizedBox(height: 24),
          Expanded(
            child: FutureBuilder<List<ReservationRecord>>(
              future: _reservations,
              builder: (context, snapshot) {
                if (snapshot.connectionState != ConnectionState.done) {
                  return const Center(child: CircularProgressIndicator());
                }
                if (snapshot.hasError) {
                  return Center(child: Text(snapshot.error.toString()));
                }
                final reservations = snapshot.data ?? [];
                if (reservations.isEmpty) {
                  return const Center(
                      child: Text('Aucune réservation sur cette période.'));
                }
                return ListView.separated(
                  itemCount: reservations.length,
                  separatorBuilder: (_, __) => const Divider(height: 1),
                  itemBuilder: (_, index) {
                    final reservation = reservations[index];
                    final color =
                        reservation.status == ReservationStatus.confirmed
                            ? Theme.of(context).colorScheme.primary
                            : Theme.of(context).colorScheme.error;
                    return ListTile(
                      leading: CircleAvatar(
                          backgroundColor: color,
                          child: const Icon(Icons.hotel, color: Colors.white)),
                      title: Text(
                          '${reservation.number} · Chambre ${reservation.roomId}'),
                      subtitle: Text(
                          '${AppFormatters.date.format(reservation.arrivalDate)} → ${AppFormatters.date.format(reservation.departureDate)} · ${reservation.nightsLabel}'),
                      trailing: Text(reservation.status.label),
                    );
                  },
                );
              },
            ),
          ),
        ]),
      );
}

extension on ReservationRecord {
  String get nightsLabel {
    final nights = departureDate.difference(arrivalDate).inDays;
    return '$nights nuit${nights > 1 ? 's' : ''}';
  }
}

class _ReservationDialog extends StatefulWidget {
  const _ReservationDialog();

  @override
  State<_ReservationDialog> createState() => _ReservationDialogState();
}

class _ReservationDialogState extends State<_ReservationDialog> {
  final _client = TextEditingController();
  final _room = TextEditingController();
  final _arrival = TextEditingController(
      text: DateFormat('dd/MM/yyyy').format(DateTime.now()));
  final _departure = TextEditingController(
      text: DateFormat('dd/MM/yyyy')
          .format(DateTime.now().add(const Duration(days: 1))));
  final _deposit = TextEditingController(text: '0');

  @override
  void dispose() {
    for (final controller in [_client, _room, _arrival, _departure, _deposit]) {
      controller.dispose();
    }
    super.dispose();
  }

  DateTime _parseDate(String value) {
    final parts = value.split('/').map(int.parse).toList();
    return DateTime(parts[2], parts[1], parts[0]);
  }

  void _save() {
    try {
      final arrival = _parseDate(_arrival.text);
      final departure = _parseDate(_departure.text);
      Navigator.pop(
          context,
          ReservationInput(
              number: 'RES-${DateTime.now().millisecondsSinceEpoch}',
              clientId: int.parse(_client.text),
              roomId: int.parse(_room.text),
              arrivalDate: arrival,
              departureDate: departure,
              depositAmount: int.parse(_deposit.text)));
    } catch (_) {
      ScaffoldMessenger.of(context).showSnackBar(const SnackBar(
          content: Text('Saisissez des identifiants et des dates valides.')));
    }
  }

  @override
  Widget build(BuildContext context) => AlertDialog(
        title: const Text('Nouvelle réservation'),
        content: SizedBox(
            width: 460,
            child: Column(mainAxisSize: MainAxisSize.min, children: [
              Row(children: [
                Expanded(
                    child: TextField(
                        controller: _client,
                        decoration:
                            const InputDecoration(labelText: 'ID client'))),
                const SizedBox(width: 12),
                Expanded(
                    child: TextField(
                        controller: _room,
                        decoration:
                            const InputDecoration(labelText: 'ID chambre')))
              ]),
              Row(children: [
                Expanded(
                    child: TextField(
                        controller: _arrival,
                        decoration: const InputDecoration(
                            labelText: 'Arrivée (jj/mm/aaaa)'))),
                const SizedBox(width: 12),
                Expanded(
                    child: TextField(
                        controller: _departure,
                        decoration: const InputDecoration(
                            labelText: 'Départ (jj/mm/aaaa)')))
              ]),
              TextField(
                  controller: _deposit,
                  decoration:
                      const InputDecoration(labelText: 'Acompte en F CFA')),
            ])),
        actions: [
          TextButton(
              onPressed: () => Navigator.pop(context),
              child: const Text('Annuler')),
          FilledButton(onPressed: _save, child: const Text('Confirmer'))
        ],
      );
}
