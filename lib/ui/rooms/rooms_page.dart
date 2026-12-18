import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../logic/rooms/room_service.dart';
import '../../logic/rooms/room_status.dart';
import '../auth/auth_providers.dart';

class RoomsPage extends ConsumerStatefulWidget {
  const RoomsPage({super.key});

  @override
  ConsumerState<RoomsPage> createState() => _RoomsPageState();
}

class _RoomsPageState extends ConsumerState<RoomsPage> {
  late Future<List<RoomRecord>> _rooms;

  @override
  void initState() {
    super.initState();
    _rooms = _loadRooms();
  }

  Future<List<RoomRecord>> _loadRooms() =>
      ref.read(roomServiceProvider).list(ref.read(sessionProvider)!);

  void _reload() => setState(() => _rooms = _loadRooms());

  Future<void> _changeStatus(RoomRecord room, RoomStatus status) async {
    try {
      await ref.read(roomServiceProvider).changeStatus(
          user: ref.read(sessionProvider)!, room: room, nextStatus: status);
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
          Text('Chambres', style: Theme.of(context).textTheme.headlineMedium),
          const SizedBox(height: 8),
          const Text(
              'Un changement d’état est toujours tracé dans l’historique.'),
          const SizedBox(height: 28),
          Expanded(
            child: FutureBuilder<List<RoomRecord>>(
              future: _rooms,
              builder: (context, snapshot) {
                if (snapshot.connectionState != ConnectionState.done) {
                  return const Center(child: CircularProgressIndicator());
                }
                if (snapshot.hasError) {
                  return Center(child: Text(snapshot.error.toString()));
                }
                final rooms = snapshot.data ?? [];
                if (rooms.isEmpty) {
                  return const Center(
                      child: Text('Aucune chambre paramétrée pour le moment.'));
                }
                return GridView.builder(
                  gridDelegate: const SliverGridDelegateWithMaxCrossAxisExtent(
                      maxCrossAxisExtent: 260,
                      mainAxisExtent: 150,
                      crossAxisSpacing: 16,
                      mainAxisSpacing: 16),
                  itemCount: rooms.length,
                  itemBuilder: (_, index) {
                    final room = rooms[index];
                    return Card(
                        child: Padding(
                            padding: const EdgeInsets.all(16),
                            child: Column(
                                crossAxisAlignment: CrossAxisAlignment.start,
                                children: [
                                  Text('Chambre ${room.number}',
                                      style: Theme.of(context)
                                          .textTheme
                                          .titleLarge),
                                  const Spacer(),
                                  DropdownButton<RoomStatus>(
                                      value: room.status,
                                      isExpanded: true,
                                      items: RoomStatus.values
                                          .map((status) => DropdownMenuItem(
                                              value: status,
                                              child: Text(status.label)))
                                          .toList(),
                                      onChanged: (value) => value == null
                                          ? null
                                          : _changeStatus(room, value)),
                                ])));
                  },
                );
              },
            ),
          ),
        ]),
      );
}
