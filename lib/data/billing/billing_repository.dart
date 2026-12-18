import 'package:drift/drift.dart';

import '../../logic/billing/billing_service.dart';
import '../database/app_database.dart';

class DriftBillingRepository implements BillingRepository {
  DriftBillingRepository(this._database);

  final AppDatabase _database;

  @override
  Future<InvoiceRecord> createInvoice(InvoiceInput input,
      {required int userId}) async {
    final calculator = const InvoiceCalculator();
    final subtotal = calculator.subtotal(input.lines);
    final total =
        calculator.total(lines: input.lines, discount: input.discount);
    final id = await _database.transaction(() async {
      final invoiceId = await _database.into(_database.invoices).insert(
            InvoicesCompanion.insert(
              number: input.number.trim(),
              clientId: input.clientId,
              stayId: Value(input.stayId),
              subtotal: subtotal,
              discount: Value(input.discount),
              deposit: Value(input.deposit),
              total: total,
              paidAmount: const Value(0),
              status: InvoiceStatus.open.label,
              updatedAt: Value(DateTime.now()),
              updatedByUserId: Value(userId),
            ),
          );
      for (final line in input.lines) {
        await _database.into(_database.invoiceLines).insert(
              InvoiceLinesCompanion.insert(
                  invoiceId: invoiceId,
                  label: line.label,
                  quantity: line.quantity,
                  unitPrice: line.unitPrice,
                  total: line.total,
                  lineType: line.lineType,
                  updatedByUserId: Value(userId)),
            );
      }
      return invoiceId;
    });
    return InvoiceRecord(
        id: id,
        number: input.number.trim(),
        clientId: input.clientId,
        total: total,
        deposit: input.deposit,
        paidAmount: 0,
        status: InvoiceStatus.open);
  }

  @override
  Future<InvoiceRecord?> findInvoice(int id) async {
    final invoice = await (_database.select(_database.invoices)
          ..where((item) => item.id.equals(id))
          ..where((item) => item.isDeleted.equals(false)))
        .getSingleOrNull();
    return invoice == null ? null : _toRecord(invoice);
  }

  @override
  Future<List<InvoiceRecord>> listInvoices() async {
    final invoices = await (_database.select(_database.invoices)
          ..where((item) => item.isDeleted.equals(false))
          ..orderBy([(item) => OrderingTerm.desc(item.createdAt)]))
        .get();
    return invoices.map(_toRecord).toList();
  }

  @override
  Future<void> addPayment(int invoiceId, int amount,
      {required int paymentMethodId,
      required int userId,
      String? receipt}) async {
    await _database.transaction(() async {
      final invoice = await (_database.select(_database.invoices)
            ..where((item) => item.id.equals(invoiceId)))
          .getSingle();
      await _database.into(_database.payments).insert(PaymentsCompanion.insert(
          invoiceId: invoiceId,
          paymentMethodId: paymentMethodId,
          amount: amount,
          paidAt: DateTime.now(),
          receipt: Value(receipt),
          updatedByUserId: Value(userId)));
      await (_database.update(_database.invoices)
            ..where((item) => item.id.equals(invoiceId)))
          .write(InvoicesCompanion(
              paidAmount: Value(invoice.paidAmount + amount),
              updatedAt: Value(DateTime.now()),
              updatedByUserId: Value(userId)));
    });
  }

  @override
  Future<void> closeInvoice(int invoiceId, {required int userId}) {
    return (_database.update(_database.invoices)
          ..where((item) => item.id.equals(invoiceId)))
        .write(InvoicesCompanion(
            status: Value(InvoiceStatus.closed.label),
            closedAt: Value(DateTime.now()),
            updatedAt: Value(DateTime.now()),
            updatedByUserId: Value(userId)));
  }

  InvoiceRecord _toRecord(Invoice invoice) => InvoiceRecord(
      id: invoice.id,
      number: invoice.number,
      clientId: invoice.clientId,
      total: invoice.total,
      deposit: invoice.deposit,
      paidAmount: invoice.paidAmount,
      status: InvoiceStatus.values.firstWhere(
          (status) => status.label == invoice.status,
          orElse: () => InvoiceStatus.open));
}
