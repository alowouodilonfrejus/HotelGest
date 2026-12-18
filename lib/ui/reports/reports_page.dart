import 'dart:io';

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../core/formats/formatters.dart';
import '../../data/database/app_database.dart';
import '../../logic/reports/report_service.dart';
import '../auth/auth_providers.dart';

class ReportsPage extends ConsumerStatefulWidget {
  const ReportsPage({super.key});

  @override
  ConsumerState<ReportsPage> createState() => _ReportsPageState();
}

class _ReportsPageState extends ConsumerState<ReportsPage> {
  late DateTime _from;
  late DateTime _to;
  late Future<ReportData> _report;

  @override
  void initState() {
    super.initState();
    _to = DateTime.now();
    _from = _to.subtract(const Duration(days: 30));
    _report = _load();
  }

  Future<ReportData> _load() => ref
      .read(reportServiceProvider)
      .load(ref.read(sessionProvider)!, from: _from, to: _to);

  Future<void> _pickDates() async {
    final from = await showDatePicker(
        context: context,
        firstDate: DateTime(2020),
        lastDate: DateTime(2100),
        initialDate: _from);
    if (from == null || !mounted) return;
    final to = await showDatePicker(
        context: context,
        firstDate: from.add(const Duration(days: 1)),
        lastDate: DateTime(2100),
        initialDate:
            _to.isAfter(from) ? _to : from.add(const Duration(days: 1)));
    if (to == null || !mounted) return;
    setState(() {
      _from = from;
      _to = to;
      _report = _load();
    });
  }

  Future<String?> _askPath(String title, String initial) async {
    final controller = TextEditingController(text: initial);
    final path = await showDialog<String>(
        context: context,
        builder: (context) => AlertDialog(
                title: Text(title),
                content: TextField(
                    controller: controller,
                    decoration:
                        const InputDecoration(labelText: 'Chemin du fichier')),
                actions: [
                  TextButton(
                      onPressed: () => Navigator.pop(context),
                      child: const Text('Annuler')),
                  FilledButton(
                      onPressed: () =>
                          Navigator.pop(context, controller.text.trim()),
                      child: const Text('Continuer'))
                ]));
    controller.dispose();
    return path;
  }

  Future<void> _export(ReportData report, {required bool xlsx}) async {
    final extension = xlsx ? 'xlsx' : 'csv';
    final path =
        await _askPath('Exporter le rapport', 'hotelgest-rapport.$extension');
    if (path == null || path.isEmpty || !mounted) return;
    final rows = <List<Object?>>[
      ['Taux d’occupation', '${report.occupancyRate.toStringAsFixed(2)} %'],
      ...report.revenueByService.entries
          .map((entry) => ['Recette ${entry.key}', entry.value]),
      ...report.revenueByPaymentMethod.entries
          .map((entry) => ['Paiement ${entry.key}', entry.value]),
      ...report.roomStatusCounts.entries
          .map((entry) => ['Chambres ${entry.key}', entry.value]),
    ];
    final service = ref.read(exportServiceProvider);
    final bytes = xlsx
        ? service.xlsx(
            sheetName: 'Rapport',
            headers: const ['Indicateur', 'Valeur'],
            rows: rows)
        : service.csv(headers: const ['Indicateur', 'Valeur'], rows: rows);
    await File(path).writeAsBytes(bytes, flush: true);
    if (mounted) {
      ScaffoldMessenger.of(context)
          .showSnackBar(SnackBar(content: Text('Rapport exporté vers $path')));
    }
  }

  Future<void> _backup() async {
    final path =
        await _askPath('Créer une sauvegarde', 'hotelgest-backup.sqlite');
    if (path == null || path.isEmpty || !mounted) return;
    try {
      await ref.read(backupServiceProvider).create(ref.read(sessionProvider)!,
          databasePath: ref.read(databasePathProvider), destinationPath: path);
      if (mounted) {
        ScaffoldMessenger.of(context)
            .showSnackBar(SnackBar(content: Text('Sauvegarde créée : $path')));
      }
    } catch (error) {
      if (mounted) {
        ScaffoldMessenger.of(context)
            .showSnackBar(SnackBar(content: Text(error.toString())));
      }
    }
  }

  Future<void> _restore() async {
    final path =
        await _askPath('Restaurer une sauvegarde', 'hotelgest-backup.sqlite');
    if (path == null || path.isEmpty || !mounted) return;
    try {
      await ref.read(backupServiceProvider).restore(ref.read(sessionProvider)!,
          backupPath: path, databasePath: ref.read(databasePathProvider));
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(const SnackBar(
            content: Text('Sauvegarde restaurée. Redémarrez HotelGest.')));
      }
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
              child: Text('Rapports',
                  style: Theme.of(context).textTheme.headlineMedium)),
          OutlinedButton.icon(
              onPressed: _pickDates,
              icon: const Icon(Icons.date_range),
              label: Text(
                  '${AppFormatters.date.format(_from)} – ${AppFormatters.date.format(_to)}'))
        ]),
        const SizedBox(height: 8),
        const Text(
            'Occupation, recettes, moyens de paiement et état du parc chambres.'),
        const SizedBox(height: 20),
        Expanded(
            child: FutureBuilder<ReportData>(
                future: _report,
                builder: (context, snapshot) {
                  if (snapshot.connectionState != ConnectionState.done) {
                    return const Center(child: CircularProgressIndicator());
                  }
                  if (snapshot.hasError) {
                    return Center(child: Text(snapshot.error.toString()));
                  }
                  final report = snapshot.data!;
                  return ListView(children: [
                    Wrap(spacing: 16, runSpacing: 16, children: [
                      _ReportCard(
                          title: 'Taux d’occupation',
                          value:
                              '${report.occupancyRate.toStringAsFixed(2)} %'),
                      _ReportCard(
                          title: 'Chambres en maintenance',
                          value: '${report.maintenanceRooms.length}'),
                      _ReportCard(
                          title: 'Chambres suivies',
                          value:
                              '${report.roomStatusCounts.values.fold(0, (sum, value) => sum + value)}'),
                    ]),
                    const SizedBox(height: 24),
                    Text('Recettes par service',
                        style: Theme.of(context).textTheme.titleLarge),
                    ...report.revenueByService.entries.map((entry) => ListTile(
                        title: Text(entry.key),
                        trailing:
                            Text(AppFormatters.formatAmount(entry.value)))),
                    const SizedBox(height: 16),
                    Text('Recettes par moyen de paiement',
                        style: Theme.of(context).textTheme.titleLarge),
                    ...report.revenueByPaymentMethod.entries.map((entry) =>
                        ListTile(
                            title: Text(entry.key),
                            trailing:
                                Text(AppFormatters.formatAmount(entry.value)))),
                    const SizedBox(height: 16),
                    Wrap(spacing: 12, children: [
                      OutlinedButton.icon(
                          onPressed: () => _export(report, xlsx: false),
                          icon: const Icon(Icons.table_view),
                          label: const Text('Exporter CSV')),
                      OutlinedButton.icon(
                          onPressed: () => _export(report, xlsx: true),
                          icon: const Icon(Icons.grid_on),
                          label: const Text('Exporter XLSX')),
                      OutlinedButton.icon(
                          onPressed: _backup,
                          icon: const Icon(Icons.save),
                          label: const Text('Sauvegarder')),
                      OutlinedButton.icon(
                          onPressed: _restore,
                          icon: const Icon(Icons.restore),
                          label: const Text('Restaurer'))
                    ]),
                  ]);
                }))
      ]));
}

class _ReportCard extends StatelessWidget {
  const _ReportCard({required this.title, required this.value});

  final String title;
  final String value;

  @override
  Widget build(BuildContext context) => SizedBox(
        width: 220,
        child: Card(
          child: Padding(
            padding: const EdgeInsets.all(20),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(value, style: Theme.of(context).textTheme.headlineMedium),
                Text(title),
              ],
            ),
          ),
        ),
      );
}
