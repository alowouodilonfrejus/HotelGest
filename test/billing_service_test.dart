import 'package:flutter_test/flutter_test.dart';

import 'package:hotelgest/core/errors/app_exception.dart';
import 'package:hotelgest/logic/auth/auth_models.dart';
import 'package:hotelgest/logic/billing/billing_service.dart';

void main() {
  const receptionist = AuthUser(
      id: 2,
      username: 'reception',
      displayName: 'Réception',
      role: UserRole.receptionist,
      permissions: {
        'invoices.write',
        'invoices.read',
        'payments.write',
        'invoices.close'
      },
      mustChangePassword: false);
  const administrator = AuthUser(
      id: 1,
      username: 'admin',
      displayName: 'Admin',
      role: UserRole.administrator,
      permissions: {'*'},
      mustChangePassword: false);

  test('RG08 and reference scenario calculate total and balance', () async {
    final repository = _FakeBillingRepository();
    final invoice = await BillingService(repository).createInvoice(
        receptionist,
        const InvoiceInput(
            number: 'FAC-1',
            clientId: 7,
            lines: [
              InvoiceLineInput(
                  label: '3 nuits',
                  quantity: 3,
                  unitPrice: 15000,
                  lineType: 'accommodation'),
              InvoiceLineInput(
                  label: 'Consommations',
                  quantity: 1,
                  unitPrice: 8500,
                  lineType: 'consumptions')
            ],
            deposit: 20000));

    expect(invoice.total, 53500);
    expect(invoice.balance, 33500);
  });

  test('RG07 blocks closing an invoice with an unpaid balance', () async {
    final repository = _FakeBillingRepository();
    final invoice = InvoiceRecord(
        id: 1,
        number: 'FAC-1',
        clientId: 7,
        total: 53500,
        deposit: 20000,
        paidAmount: 0,
        status: InvoiceStatus.open);

    expect(() => BillingService(repository).closeInvoice(receptionist, invoice),
        throwsA(isA<AppException>()));
    await BillingService(repository).closeInvoice(administrator, invoice);
    expect(repository.closed, isTrue);
  });

  test('RG10 prevents payment after invoice closure', () async {
    final invoice = InvoiceRecord(
        id: 1,
        number: 'FAC-1',
        clientId: 7,
        total: 1000,
        deposit: 0,
        paidAmount: 0,
        status: InvoiceStatus.closed);

    expect(
        () => BillingService(_FakeBillingRepository()).addPayment(
            receptionist, invoice,
            amount: 1000, paymentMethodId: 1),
        throwsA(isA<AppException>()));
  });
}

class _FakeBillingRepository implements BillingRepository {
  bool closed = false;

  @override
  Future<InvoiceRecord> createInvoice(InvoiceInput input,
      {required int userId}) async {
    final total = const InvoiceCalculator()
        .total(lines: input.lines, discount: input.discount);
    return InvoiceRecord(
        id: 1,
        number: input.number,
        clientId: input.clientId,
        total: total,
        deposit: input.deposit,
        paidAmount: 0,
        status: InvoiceStatus.open);
  }

  @override
  Future<InvoiceRecord?> findInvoice(int id) async => null;

  @override
  Future<List<InvoiceRecord>> listInvoices() async => [];

  @override
  Future<void> addPayment(int invoiceId, int amount,
      {required int paymentMethodId,
      required int userId,
      String? receipt}) async {}

  @override
  Future<void> closeInvoice(int invoiceId, {required int userId}) async {
    closed = true;
  }
}
