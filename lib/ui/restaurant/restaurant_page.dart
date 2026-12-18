import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../core/formats/formatters.dart';
import '../../logic/restaurant/restaurant_service.dart';
import '../auth/auth_providers.dart';

class RestaurantPage extends ConsumerStatefulWidget {
  const RestaurantPage({super.key});

  @override
  ConsumerState<RestaurantPage> createState() => _RestaurantPageState();
}

class _RestaurantPageState extends ConsumerState<RestaurantPage> {
  late Future<List<ArticleRecord>> _articles;
  late Future<List<ConsumptionRecord>> _consumptions;

  @override
  void initState() {
    super.initState();
    _articles = _loadArticles();
    _consumptions = _loadConsumptions();
  }

  Future<List<ArticleRecord>> _loadArticles() => ref
      .read(restaurantServiceProvider)
      .listArticles(ref.read(sessionProvider)!);
  Future<List<ConsumptionRecord>> _loadConsumptions() => ref
      .read(restaurantServiceProvider)
      .listConsumptions(ref.read(sessionProvider)!);

  void _reload() => setState(() {
        _articles = _loadArticles();
        _consumptions = _loadConsumptions();
      });

  Future<void> _addConsumption() async {
    final input = await showDialog<ConsumptionInput>(
        context: context, builder: (_) => const _ConsumptionDialog());
    if (input == null || !mounted) return;
    try {
      await ref
          .read(restaurantServiceProvider)
          .add(ref.read(sessionProvider)!, input);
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
                child: Text('Restauration',
                    style: Theme.of(context).textTheme.headlineMedium)),
            FilledButton.icon(
                onPressed: _addConsumption,
                icon: const Icon(Icons.add_shopping_cart),
                label: const Text('Saisir une consommation')),
          ]),
          const SizedBox(height: 8),
          const Text(
              'Articles du restaurant et du bar, avec prix figé à la saisie.'),
          FutureBuilder<List<ArticleRecord>>(
            future: _articles,
            builder: (context, snapshot) => Padding(
              padding: const EdgeInsets.only(top: 8),
              child:
                  Text('Articles disponibles : ${snapshot.data?.length ?? 0}'),
            ),
          ),
          const SizedBox(height: 24),
          Expanded(
              child: FutureBuilder<List<ConsumptionRecord>>(
                  future: _consumptions,
                  builder: (context, snapshot) {
                    if (snapshot.connectionState != ConnectionState.done) {
                      return const Center(child: CircularProgressIndicator());
                    }
                    if (snapshot.hasError) {
                      return Center(child: Text(snapshot.error.toString()));
                    }
                    final rows = snapshot.data ?? [];
                    if (rows.isEmpty) {
                      return const Center(
                          child: Text('Aucune consommation enregistrée.'));
                    }
                    return ListView.separated(
                        itemCount: rows.length,
                        separatorBuilder: (_, __) => const Divider(height: 1),
                        itemBuilder: (_, index) {
                          final row = rows[index];
                          return ListTile(
                              leading: const CircleAvatar(
                                  child: Icon(Icons.restaurant)),
                              title: Text(
                                  'Article ${row.articleId} · ${row.quantity} unité(s)'),
                              subtitle: Text(row.stayId == null
                                  ? 'Table ${row.tableReference}'
                                  : 'Séjour ${row.stayId} · ${AppFormatters.formatAmount(row.unitPrice)} l’unité'),
                              trailing:
                                  Text(AppFormatters.formatAmount(row.total)));
                        });
                  })),
        ]),
      );
}

class _ConsumptionDialog extends StatefulWidget {
  const _ConsumptionDialog();

  @override
  State<_ConsumptionDialog> createState() => _ConsumptionDialogState();
}

class _ConsumptionDialogState extends State<_ConsumptionDialog> {
  final _article = TextEditingController();
  final _quantity = TextEditingController(text: '1');
  final _stay = TextEditingController();
  final _table = TextEditingController();

  @override
  void dispose() {
    for (final controller in [_article, _quantity, _stay, _table]) {
      controller.dispose();
    }
    super.dispose();
  }

  void _save() {
    final articleId = int.tryParse(_article.text);
    final quantity = int.tryParse(_quantity.text);
    final stayId = int.tryParse(_stay.text);
    if (articleId == null ||
        quantity == null ||
        (stayId == null && _table.text.trim().isEmpty)) {
      ScaffoldMessenger.of(context).showSnackBar(const SnackBar(
          content:
              Text('Article, quantité et séjour ou table sont obligatoires.')));
      return;
    }
    Navigator.pop(
        context,
        ConsumptionInput(
            articleId: articleId,
            quantity: quantity,
            stayId: stayId,
            tableReference: _table.text));
  }

  @override
  Widget build(BuildContext context) => AlertDialog(
          title: const Text('Nouvelle consommation'),
          content: SizedBox(
              width: 420,
              child: Column(mainAxisSize: MainAxisSize.min, children: [
                TextField(
                    controller: _article,
                    keyboardType: TextInputType.number,
                    decoration: const InputDecoration(labelText: 'ID article')),
                TextField(
                    controller: _quantity,
                    keyboardType: TextInputType.number,
                    decoration: const InputDecoration(labelText: 'Quantité')),
                Row(children: [
                  Expanded(
                      child: TextField(
                          controller: _stay,
                          keyboardType: TextInputType.number,
                          decoration:
                              const InputDecoration(labelText: 'ID séjour'))),
                  const SizedBox(width: 12),
                  Expanded(
                      child: TextField(
                          controller: _table,
                          decoration:
                              const InputDecoration(labelText: 'Table')))
                ])
              ])),
          actions: [
            TextButton(
                onPressed: () => Navigator.pop(context),
                child: const Text('Annuler')),
            FilledButton(onPressed: _save, child: const Text('Enregistrer'))
          ]);
}
