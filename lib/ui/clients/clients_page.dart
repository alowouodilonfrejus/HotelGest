import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../logic/clients/client_service.dart';
import '../auth/auth_providers.dart';

class ClientsPage extends ConsumerStatefulWidget {
  const ClientsPage({super.key});

  @override
  ConsumerState<ClientsPage> createState() => _ClientsPageState();
}

class _ClientsPageState extends ConsumerState<ClientsPage> {
  final _searchController = TextEditingController();
  late Future<List<ClientRecord>> _clients;

  @override
  void initState() {
    super.initState();
    _clients = _loadClients();
  }

  Future<List<ClientRecord>> _loadClients() {
    final user = ref.read(sessionProvider);
    return ref
        .read(clientServiceProvider)
        .search(user!, _searchController.text);
  }

  void _reload() => setState(() => _clients = _loadClients());

  @override
  void dispose() {
    _searchController.dispose();
    super.dispose();
  }

  Future<void> _addClient() async {
    final input = await showDialog<ClientInput>(
        context: context, builder: (_) => const _ClientDialog());
    if (input == null || !mounted) return;
    try {
      await ref
          .read(clientServiceProvider)
          .create(ref.read(sessionProvider)!, input);
      _reload();
    } catch (error) {
      _showError(error.toString());
    }
  }

  void _showError(String message) => ScaffoldMessenger.of(context)
      .showSnackBar(SnackBar(content: Text(message)));

  @override
  Widget build(BuildContext context) => Padding(
        padding: const EdgeInsets.all(32),
        child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
          Row(children: [
            Expanded(
                child: Text('Clients',
                    style: Theme.of(context).textTheme.headlineMedium)),
            FilledButton.icon(
                onPressed: _addClient,
                icon: const Icon(Icons.person_add),
                label: const Text('Nouveau client')),
          ]),
          const SizedBox(height: 24),
          SizedBox(
            width: 420,
            child: TextField(
              controller: _searchController,
              decoration: const InputDecoration(
                  labelText: 'Rechercher par nom ou téléphone',
                  prefixIcon: Icon(Icons.search)),
              onChanged: (_) => _reload(),
            ),
          ),
          const SizedBox(height: 24),
          Expanded(
            child: FutureBuilder<List<ClientRecord>>(
              future: _clients,
              builder: (context, snapshot) {
                if (snapshot.connectionState != ConnectionState.done) {
                  return const Center(child: CircularProgressIndicator());
                }
                if (snapshot.hasError) {
                  return Center(child: Text(snapshot.error.toString()));
                }
                final clients = snapshot.data ?? [];
                if (clients.isEmpty) {
                  return const Center(
                      child: Text(
                          'Aucun client enregistré. Ajoutez la première fiche.'));
                }
                return ListView.separated(
                  itemCount: clients.length,
                  separatorBuilder: (_, __) => const Divider(height: 1),
                  itemBuilder: (_, index) {
                    final client = clients[index];
                    return ListTile(
                      leading: CircleAvatar(
                          child: Text(
                              client.firstName.characters.first.toUpperCase())),
                      title: Text('${client.firstName} ${client.lastName}'),
                      subtitle: Text(client.phone),
                      trailing: Text(
                          client.nationality ?? 'Nationalité non renseignée'),
                    );
                  },
                );
              },
            ),
          ),
        ]),
      );
}

class _ClientDialog extends StatefulWidget {
  const _ClientDialog();

  @override
  State<_ClientDialog> createState() => _ClientDialogState();
}

class _ClientDialogState extends State<_ClientDialog> {
  final _firstName = TextEditingController();
  final _lastName = TextEditingController();
  final _phone = TextEditingController();
  final _address = TextEditingController();
  final _nationality = TextEditingController();
  final _identity = TextEditingController();
  final _email = TextEditingController();

  @override
  void dispose() {
    for (final controller in [
      _firstName,
      _lastName,
      _phone,
      _address,
      _nationality,
      _identity,
      _email
    ]) {
      controller.dispose();
    }
    super.dispose();
  }

  @override
  Widget build(BuildContext context) => AlertDialog(
        title: const Text('Nouveau client'),
        content: SizedBox(
          width: 520,
          child: SingleChildScrollView(
            child: Column(children: [
              Row(children: [
                Expanded(
                    child: TextField(
                        controller: _firstName,
                        decoration:
                            const InputDecoration(labelText: 'Prénom'))),
                const SizedBox(width: 12),
                Expanded(
                    child: TextField(
                        controller: _lastName,
                        decoration: const InputDecoration(labelText: 'Nom')))
              ]),
              TextField(
                  controller: _phone,
                  decoration: const InputDecoration(labelText: 'Téléphone')),
              TextField(
                  controller: _address,
                  decoration: const InputDecoration(labelText: 'Adresse')),
              Row(children: [
                Expanded(
                    child: TextField(
                        controller: _nationality,
                        decoration:
                            const InputDecoration(labelText: 'Nationalité'))),
                const SizedBox(width: 12),
                Expanded(
                    child: TextField(
                        controller: _identity,
                        decoration: const InputDecoration(
                            labelText: 'Pièce d’identité')))
              ]),
              TextField(
                  controller: _email,
                  decoration: const InputDecoration(labelText: 'E-mail')),
            ]),
          ),
        ),
        actions: [
          TextButton(
              onPressed: () => Navigator.pop(context),
              child: const Text('Annuler')),
          FilledButton(
              onPressed: () => Navigator.pop(
                  context,
                  ClientInput(
                      firstName: _firstName.text,
                      lastName: _lastName.text,
                      phone: _phone.text,
                      address: _address.text,
                      nationality: _nationality.text,
                      identityDocument: _identity.text,
                      email: _email.text)),
              child: const Text('Enregistrer')),
        ],
      );
}
