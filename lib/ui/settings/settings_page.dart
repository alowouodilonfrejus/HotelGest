import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../infrastructure/api/api_providers.dart';

class SettingsPage extends ConsumerStatefulWidget {
  const SettingsPage({super.key});

  @override
  ConsumerState<SettingsPage> createState() => _SettingsPageState();
}

class _SettingsPageState extends ConsumerState<SettingsPage> {
  bool _checkingApi = false;
  String? _apiStatus;

  Future<void> _checkApi() async {
    setState(() {
      _checkingApi = true;
      _apiStatus = null;
    });
    try {
      final status = await ref.read(apiHealthServiceProvider).check();
      if (mounted) setState(() => _apiStatus = status);
    } catch (error) {
      if (mounted) setState(() => _apiStatus = error.toString());
    } finally {
      if (mounted) setState(() => _checkingApi = false);
    }
  }

  @override
  Widget build(BuildContext context) => Padding(
        padding: const EdgeInsets.all(32),
        child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
          Text('Paramétrage',
              style: Theme.of(context).textTheme.headlineMedium),
          const SizedBox(height: 8),
          const Text(
              'Les référentiels de l’hôtel seront gérés depuis cet espace.'),
          const SizedBox(height: 28),
          Card(
            child: Padding(
              padding: const EdgeInsets.all(20),
              child: Row(
                children: [
                  const Icon(Icons.cloud_outlined),
                  const SizedBox(width: 14),
                  const Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text('Connexion serveur'),
                        SizedBox(height: 4),
                        Text('Vérifier la disponibilité de l’API HotelGest.'),
                      ],
                    ),
                  ),
                  if (_apiStatus != null)
                    Padding(
                      padding: const EdgeInsets.only(right: 14),
                      child: Text(_apiStatus!),
                    ),
                  OutlinedButton(
                    onPressed: _checkingApi ? null : _checkApi,
                    child: Text(_checkingApi ? 'Test…' : 'Tester l’API'),
                  ),
                ],
              ),
            ),
          ),
          const SizedBox(height: 20),
          Wrap(spacing: 16, runSpacing: 16, children: const [
            _SettingsCard(
                icon: Icons.hotel,
                title: 'Catégories et chambres',
                subtitle: 'Types, capacité, numéros et état'),
            _SettingsCard(
                icon: Icons.calendar_today,
                title: 'Saisons et tarifs',
                subtitle: 'Périodes et prix par catégorie'),
            _SettingsCard(
                icon: Icons.room_service,
                title: 'Services',
                subtitle: 'Restaurant, bar et autres services'),
            _SettingsCard(
                icon: Icons.payments_outlined,
                title: 'Moyens de paiement',
                subtitle: 'Espèces et Mobile Money'),
            _SettingsCard(
                icon: Icons.people_outline,
                title: 'Utilisateurs',
                subtitle: 'Rôles et droits d’accès'),
          ]),
        ]),
      );
}

class _SettingsCard extends StatelessWidget {
  const _SettingsCard(
      {required this.icon, required this.title, required this.subtitle});

  final IconData icon;
  final String title;
  final String subtitle;

  @override
  Widget build(BuildContext context) => SizedBox(
        width: 270,
        child: Card(
          child: Padding(
            padding: const EdgeInsets.all(20),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Icon(icon, color: Theme.of(context).colorScheme.secondary),
                const SizedBox(height: 18),
                Text(title, style: Theme.of(context).textTheme.titleMedium),
                const SizedBox(height: 6),
                Text(subtitle),
              ],
            ),
          ),
        ),
      );
}
