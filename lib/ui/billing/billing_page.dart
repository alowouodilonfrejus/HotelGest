import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:printing/printing.dart';

import '../../core/formats/formatters.dart';
import '../../data/documents/pdf_document_service.dart';
import '../../logic/billing/billing_service.dart';
import '../auth/auth_providers.dart';

class BillingPage extends ConsumerStatefulWidget {
  const BillingPage({super.key});

  @override
  ConsumerState<BillingPage> createState() => _BillingPageState();
}

class _BillingPageState extends ConsumerState<BillingPage> {
  late Future<List<InvoiceRecord>> _invoices;

  @override
  void initState() {
    super.initState();
    _invoices = _load();
  }

  Future<List<InvoiceRecord>> _load() =>
      ref.read(billingServiceProvider).listInvoices(ref.read(sessionProvider)!);

  void _reload() => setState(() => _invoices = _load());

  Future<void> _createInvoice() async {
    final input = await showDialog<InvoiceInput>(
        context: context, builder: (_) => const _InvoiceDialog());
    if (input == null || !mounted) return;
    try {
      await ref
          .read(billingServiceProvider)
          .createInvoice(ref.read(sessionProvider)!, input);
      _reload();
    } catch (error) {
      if (mounted) {
        ScaffoldMessenger.of(context)
            .showSnackBar(SnackBar(content: Text(error.toString())));
      }
    }
  }

  Future<void> _pay(InvoiceRecord invoice) async {
    final controller = TextEditingController();
    final amount = await showDialog<int>(
        context: context,
        builder: (context) => AlertDialog(
                title: Text('Paiement ${invoice.number}'),
                content: TextField(
                    controller: controller,
                    keyboardType: TextInputType.number,
                    decoration:
                        const InputDecoration(labelText: 'Montant en F CFA')),
                actions: [
                  TextButton(
                      onPressed: () => Navigator.pop(context),
                      child: const Text('Annuler')),
                  FilledButton(
                      onPressed: () =>
                          Navigator.pop(context, int.tryParse(controller.text)),
                      child: const Text('Enregistrer'))
                ]));
    controller.dispose();
    if (amount == null || !mounted) return;
    try {
      await ref.read(billingServiceProvider).addPayment(
          ref.read(sessionProvider)!, invoice,
          amount: amount, paymentMethodId: 1);
      _reload();
    } catch (error) {
      if (mounted) {
        ScaffoldMessenger.of(context)
            .showSnackBar(SnackBar(content: Text(error.toString())));
      }
    }
  }

  Future<void> _close(InvoiceRecord invoice) async {
    try {
      await ref
          .read(billingServiceProvider)
          .closeInvoice(ref.read(sessionProvider)!, invoice);
      _reload();
    } catch (error) {
      if (mounted) {
        ScaffoldMessenger.of(context)
            .showSnackBar(SnackBar(content: Text(error.toString())));
      }
    }
  }

  Future<void> _print(InvoiceRecord invoice) async {
    final service = PdfDocumentService();
    await Printing.layoutPdf(
        onLayout: (_) =>
            service.invoice(hotelName: 'HotelGest', invoice: invoice, lines: [
              InvoiceLineInput(
                  label: 'Facture ${invoice.number}',
                  quantity: 1,
                  unitPrice: invoice.total,
                  lineType: 'total')
            ]));
  }

  @override
  Widget build(BuildContext context) => Padding(
        padding: const EdgeInsets.all(32),
        child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
          Row(children: [
            Expanded(
                child: Text('Facturation',
                    style: Theme.of(context).textTheme.headlineMedium)),
            FilledButton.icon(
                onPressed: _createInvoice,
                icon: const Icon(Icons.add),
                label: const Text('Nouvelle facture'))
          ]),
          const SizedBox(height: 8),
          const Text('Factures, acomptes, paiements et soldes en francs CFA.'),
          const SizedBox(height: 24),
          Expanded(
              child: FutureBuilder<List<InvoiceRecord>>(
                  future: _invoices,
                  builder: (context, snapshot) {
                    if (snapshot.connectionState != ConnectionState.done) {
                      return const Center(child: CircularProgressIndicator());
                    }
                    if (snapshot.hasError) {
                      return Center(child: Text(snapshot.error.toString()));
                    }
                    final invoices = snapshot.data ?? [];
                    if (invoices.isEmpty) {
                      return const Center(child: Text('Aucune facture créée.'));
                    }
                    return ListView.separated(
                        itemCount: invoices.length,
                        separatorBuilder: (_, __) => const Divider(height: 1),
                        itemBuilder: (_, index) {
                          final invoice = invoices[index];
                          return ListTile(
                              title: Text(invoice.number),
                              subtitle: Text(
                                  'Client ${invoice.clientId} · Total ${AppFormatters.formatAmount(invoice.total)} · Solde ${AppFormatters.formatAmount(invoice.balance)}'),
                              trailing: Wrap(spacing: 4, children: [
                                Chip(label: Text(invoice.status.label)),
                                if (invoice.status == InvoiceStatus.open)
                                  IconButton(
                                      tooltip: 'Paiement',
                                      onPressed: () => _pay(invoice),
                                      icon:
                                          const Icon(Icons.payments_outlined)),
                                if (invoice.status == InvoiceStatus.open)
                                  IconButton(
                                      tooltip: 'Clôturer',
                                      onPressed: () => _close(invoice),
                                      icon: const Icon(Icons.lock)),
                                IconButton(
                                    tooltip: 'Imprimer',
                                    onPressed: () => _print(invoice),
                                    icon: const Icon(Icons.print))
                              ]));
                        });
                  })),
        ]),
      );
}

class _InvoiceDialog extends StatefulWidget {
  const _InvoiceDialog();

  @override
  State<_InvoiceDialog> createState() => _InvoiceDialogState();
}

class _InvoiceDialogState extends State<_InvoiceDialog> {
  final _client = TextEditingController();
  final _stay = TextEditingController();
  final _accommodation = TextEditingController(text: '0');
  final _consumptions = TextEditingController(text: '0');
  final _discount = TextEditingController(text: '0');
  final _deposit = TextEditingController(text: '0');

  @override
  void dispose() {
    for (final controller in [
      _client,
      _stay,
      _accommodation,
      _consumptions,
      _discount,
      _deposit
    ]) {
      controller.dispose();
    }
    super.dispose();
  }

  void _save() {
    final client = int.tryParse(_client.text);
    final stay = int.tryParse(_stay.text);
    final accommodation = int.tryParse(_accommodation.text);
    final consumptions = int.tryParse(_consumptions.text);
    final discount = int.tryParse(_discount.text);
    final deposit = int.tryParse(_deposit.text);
    if (client == null ||
        accommodation == null ||
        consumptions == null ||
        discount == null ||
        deposit == null) {
      ScaffoldMessenger.of(context).showSnackBar(const SnackBar(
          content: Text('Saisissez des montants et un client valides.')));
      return;
    }
    Navigator.pop(
        context,
        InvoiceInput(
            number: 'FAC-${DateTime.now().millisecondsSinceEpoch}',
            clientId: client,
            stayId: stay,
            lines: [
              InvoiceLineInput(
                  label: 'Hébergement',
                  quantity: 1,
                  unitPrice: accommodation,
                  lineType: 'accommodation'),
              InvoiceLineInput(
                  label: 'Consommations',
                  quantity: 1,
                  unitPrice: consumptions,
                  lineType: 'consumptions')
            ],
            discount: discount,
            deposit: deposit));
  }

  @override
  Widget build(BuildContext context) => AlertDialog(
          title: const Text('Nouvelle facture'),
          content: SizedBox(
              width: 460,
              child: Column(mainAxisSize: MainAxisSize.min, children: [
                TextField(
                    controller: _client,
                    keyboardType: TextInputType.number,
                    decoration: const InputDecoration(labelText: 'ID client')),
                TextField(
                    controller: _stay,
                    keyboardType: TextInputType.number,
                    decoration: const InputDecoration(
                        labelText: 'ID séjour (facultatif)')),
                TextField(
                    controller: _accommodation,
                    keyboardType: TextInputType.number,
                    decoration:
                        const InputDecoration(labelText: 'Hébergement')),
                TextField(
                    controller: _consumptions,
                    keyboardType: TextInputType.number,
                    decoration:
                        const InputDecoration(labelText: 'Consommations')),
                TextField(
                    controller: _discount,
                    keyboardType: TextInputType.number,
                    decoration: const InputDecoration(labelText: 'Réduction')),
                TextField(
                    controller: _deposit,
                    keyboardType: TextInputType.number,
                    decoration: const InputDecoration(labelText: 'Acompte'))
              ])),
          actions: [
            TextButton(
                onPressed: () => Navigator.pop(context),
                child: const Text('Annuler')),
            FilledButton(onPressed: _save, child: const Text('Créer'))
          ]);
}
