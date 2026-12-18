import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../core/formats/formatters.dart';
import '../../logic/stays/stay_service.dart';
import '../auth/auth_providers.dart';

class StaysPage extends ConsumerStatefulWidget {
  const StaysPage({super.key});

  @override
  ConsumerState<StaysPage> createState() => _StaysPageState();
}

class _StaysPageState extends ConsumerState<StaysPage> {
  late Future<List<StayRecord>> _stays;

  @override
  void initState() {
    super.initState();
    _stays = _load();
  }

  Future<List<StayRecord>> _load() =>
      ref.read(stayServiceProvider).activeStays(ref.read(sessionProvider)!);

  void _reload() => setState(() => _stays = _load());

  Future<void> _checkIn() async {
    final idController = TextEditingController();
    final reservationId = await showDialog<int>(
      context: context,
      builder: (context) => AlertDialog(
        title: const Text('Enregistrer une arrivée'),
        content: TextField(
            controller: idController,
            keyboardType: TextInputType.number,
            decoration:
                const InputDecoration(labelText: 'ID de la réservation')),
        actions: [
          TextButton(
              onPressed: () => Navigator.pop(context),
              child: const Text('Annuler')),
          FilledButton(
              onPressed: () =>
                  Navigator.pop(context, int.tryParse(idController.text)),
              child: const Text('Arrivée')),
        ],
      ),
    );
    idController.dispose();
    if (reservationId == null || !mounted) return;
    try {
      final service = ref.read(stayServiceProvider);
      final reservation = await service.findReservation(reservationId);
      if (reservation == null) throw Exception('Réservation introuvable.');
      await service.checkIn(ref.read(sessionProvider)!, reservation);
      if (!mounted) return;
      _reload();
    } catch (error) {
      if (mounted) {
        ScaffoldMessenger.of(context)
            .showSnackBar(SnackBar(content: Text(error.toString())));
      }
    }
  }

  @override
  Widget build(BuildContext context) => Padding(
        padding: const EdgeInsets.all(32),
        child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
          Row(children: [
            Expanded(
                child: Text('Séjours et arrivées',
                    style: Theme.of(context).textTheme.headlineMedium)),
            FilledButton.icon(
                onPressed: _checkIn,
                icon: const Icon(Icons.login),
                label: const Text('Enregistrer une arrivée')),
          ]),
          const SizedBox(height: 8),
          const Text(
              'Les séjours en cours et les clients actuellement présents.'),
          const SizedBox(height: 24),
          Expanded(
            child: FutureBuilder<List<StayRecord>>(
              future: _stays,
              builder: (context, snapshot) {
                if (snapshot.connectionState != ConnectionState.done) {
                  return const Center(child: CircularProgressIndicator());
                }
                if (snapshot.hasError) {
                  return Center(child: Text(snapshot.error.toString()));
                }
                final stays = snapshot.data ?? [];
                if (stays.isEmpty) {
                  return const Center(
                      child: Text('Aucun client présent actuellement.'));
                }
                return ListView.separated(
                  itemCount: stays.length,
                  separatorBuilder: (_, __) => const Divider(height: 1),
                  itemBuilder: (_, index) {
                    final stay = stays[index];
                    return ListTile(
                      leading: const CircleAvatar(child: Icon(Icons.person)),
                      title: Text(
                          'Chambre ${stay.roomId} · Client ${stay.clientId}'),
                      subtitle: Text(
                          '${AppFormatters.date.format(stay.arrivalDate)} → ${AppFormatters.date.format(stay.departureDate)} · ${stay.departureDate.difference(stay.arrivalDate).inDays} nuits'),
                      trailing: Chip(label: Text(stay.status.label)),
                    );
                  },
                );
              },
            ),
          ),
        ]),
      );
}
