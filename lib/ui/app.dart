import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import 'auth/auth_providers.dart';
import 'auth/login_page.dart';
import 'billing/billing_page.dart';
import '../../logic/auth/session_timeout.dart';
import 'clients/clients_page.dart';
import 'rooms/rooms_page.dart';
import 'reservations/planning_page.dart';
import 'restaurant/restaurant_page.dart';
import 'reports/reports_page.dart';
import 'settings/settings_page.dart';
import 'stays/stays_page.dart';
import 'theme/app_theme.dart';

class HotelGestApp extends ConsumerWidget {
  const HotelGestApp({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final user = ref.watch(sessionProvider);
    if (user == null) {
      return MaterialApp(
        title: 'HotelGest',
        theme: AppTheme.light(),
        home: const LoginPage(),
        debugShowCheckedModeBanner: false,
      );
    }
    if (user.mustChangePassword) {
      return MaterialApp(
        title: 'HotelGest',
        theme: AppTheme.light(),
        home: ChangePasswordPage(user: user),
        debugShowCheckedModeBanner: false,
      );
    }
    return MaterialApp.router(
      title: 'HotelGest',
      theme: AppTheme.light(),
      routerConfig: _router,
      debugShowCheckedModeBanner: false,
    );
  }
}

final _router = GoRouter(
  initialLocation: '/accueil',
  routes: [
    ShellRoute(
      builder: (context, state, child) =>
          _SessionWatcher(child: _AppShell(child: child)),
      routes: [
        GoRoute(
            path: '/accueil', builder: (context, state) => const _HomePage()),
        for (final entry in _pageTitles.entries)
          GoRoute(
              path: entry.key,
              builder: (context, state) => _pageFor(entry.key, entry.value)),
      ],
    ),
  ],
);

const _pageTitles = {
  '/planning': 'Planning',
  '/sejours': 'Séjours',
  '/clients': 'Clients',
  '/chambres': 'Chambres',
  '/restauration': 'Restauration',
  '/facturation': 'Facturation',
  '/rapports': 'Rapports',
  '/parametrage': 'Paramétrage',
};
final _routes = ['/accueil', ..._pageTitles.keys];

Widget _pageFor(String path, String title) {
  switch (path) {
    case '/clients':
      return const ClientsPage();
    case '/chambres':
      return const RoomsPage();
    case '/planning':
      return const PlanningPage();
    case '/sejours':
      return const StaysPage();
    case '/restauration':
      return const RestaurantPage();
    case '/facturation':
      return const BillingPage();
    case '/rapports':
      return const ReportsPage();
    case '/parametrage':
      return const SettingsPage();
    default:
      return _PlaceholderPage(title: title);
  }
}

class _AppShell extends ConsumerWidget {
  const _AppShell({required this.child});

  final Widget child;

  @override
  Widget build(BuildContext context, WidgetRef ref) => Scaffold(
        body: Row(
          children: [
            NavigationRail(
              selectedIndex: _selectedIndex(context),
              onDestinationSelected: (index) => context.go(_routes[index]),
              labelType: NavigationRailLabelType.all,
              leading: Padding(
                padding: const EdgeInsets.fromLTRB(8, 20, 8, 28),
                child: Text('HG',
                    style: Theme.of(context).textTheme.headlineSmall),
              ),
              trailing: IconButton(
                tooltip: 'Se déconnecter',
                onPressed: () =>
                    ref.read(sessionProvider.notifier).state = null,
                icon: const Icon(Icons.logout),
              ),
              destinations: const [
                NavigationRailDestination(
                    icon: Icon(Icons.dashboard_outlined),
                    selectedIcon: Icon(Icons.dashboard),
                    label: Text('Accueil')),
                NavigationRailDestination(
                    icon: Icon(Icons.calendar_month_outlined),
                    selectedIcon: Icon(Icons.calendar_month),
                    label: Text('Planning')),
                NavigationRailDestination(
                    icon: Icon(Icons.bed_outlined),
                    selectedIcon: Icon(Icons.bed),
                    label: Text('Séjours')),
                NavigationRailDestination(
                    icon: Icon(Icons.people_outline),
                    selectedIcon: Icon(Icons.people),
                    label: Text('Clients')),
                NavigationRailDestination(
                    icon: Icon(Icons.meeting_room_outlined),
                    selectedIcon: Icon(Icons.meeting_room),
                    label: Text('Chambres')),
                NavigationRailDestination(
                    icon: Icon(Icons.restaurant_outlined),
                    selectedIcon: Icon(Icons.restaurant),
                    label: Text('Restauration')),
                NavigationRailDestination(
                    icon: Icon(Icons.receipt_long_outlined),
                    selectedIcon: Icon(Icons.receipt_long),
                    label: Text('Facturation')),
                NavigationRailDestination(
                    icon: Icon(Icons.bar_chart_outlined),
                    selectedIcon: Icon(Icons.bar_chart),
                    label: Text('Rapports')),
                NavigationRailDestination(
                    icon: Icon(Icons.tune_outlined),
                    selectedIcon: Icon(Icons.tune),
                    label: Text('Paramétrage')),
              ],
            ),
            const VerticalDivider(width: 1),
            Expanded(child: child),
          ],
        ),
      );

  int _selectedIndex(BuildContext context) {
    final index = _routes.indexOf(GoRouterState.of(context).uri.path);
    return index < 0 ? 0 : index;
  }
}

class _SessionWatcher extends ConsumerStatefulWidget {
  const _SessionWatcher({required this.child});

  final Widget child;

  @override
  ConsumerState<_SessionWatcher> createState() => _SessionWatcherState();
}

class _SessionWatcherState extends ConsumerState<_SessionWatcher> {
  static const _policy = SessionTimeout();
  Timer? _timer;

  @override
  void initState() {
    super.initState();
    _timer = Timer.periodic(const Duration(minutes: 1), (_) => _checkTimeout());
  }

  @override
  void dispose() {
    _timer?.cancel();
    super.dispose();
  }

  void _checkTimeout() {
    final user = ref.read(sessionProvider);
    final lastActivity = ref.read(lastActivityProvider);
    if (user != null &&
        _policy.isExpired(lastActivity: lastActivity, now: DateTime.now())) {
      ref.read(sessionProvider.notifier).state = null;
    }
  }

  @override
  Widget build(BuildContext context) => Listener(
        onPointerDown: (_) =>
            ref.read(lastActivityProvider.notifier).state = DateTime.now(),
        child: widget.child,
      );
}

class _HomePage extends StatelessWidget {
  const _HomePage();

  @override
  Widget build(BuildContext context) => Padding(
        padding: const EdgeInsets.all(40),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text('Bonjour, équipe réception',
                style: Theme.of(context).textTheme.headlineMedium),
            const SizedBox(height: 8),
            Text('Le poste de pilotage de votre hôtel.',
                style: Theme.of(context).textTheme.bodyLarge),
            const SizedBox(height: 36),
            const Wrap(spacing: 16, runSpacing: 16, children: [
              _MetricCard(
                  label: 'Chambres', value: '25', icon: Icons.hotel_outlined),
              _MetricCard(
                  label: 'Arrivées du jour', value: '—', icon: Icons.login),
              _MetricCard(
                  label: 'Départs du jour', value: '—', icon: Icons.logout),
            ]),
            const SizedBox(height: 36),
            const Text('Votre base locale est prête pour le service du jour.'),
          ],
        ),
      );
}

class _MetricCard extends StatelessWidget {
  const _MetricCard(
      {required this.label, required this.value, required this.icon});

  final String label;
  final String value;
  final IconData icon;

  @override
  Widget build(BuildContext context) => SizedBox(
        width: 220,
        child: Card(
          child: Padding(
            padding: const EdgeInsets.all(20),
            child:
                Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
              Icon(icon, color: Theme.of(context).colorScheme.secondary),
              const SizedBox(height: 22),
              Text(value, style: Theme.of(context).textTheme.headlineMedium),
              Text(label),
            ]),
          ),
        ),
      );
}

class _PlaceholderPage extends StatelessWidget {
  const _PlaceholderPage({required this.title});

  final String title;

  @override
  Widget build(BuildContext context) => Center(
      child: Text(title, style: Theme.of(context).textTheme.headlineMedium));
}
