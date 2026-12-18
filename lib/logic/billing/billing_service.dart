import '../../core/errors/app_exception.dart';
import '../auth/auth_models.dart';

enum InvoiceStatus {
  open('ouverte'),
  closed('clôturée'),
  cancelled('annulée');

  const InvoiceStatus(this.label);

  final String label;
}

class InvoiceLineInput {
  const InvoiceLineInput(
      {required this.label,
      required this.quantity,
      required this.unitPrice,
      required this.lineType});

  final String label;
  final int quantity;
  final int unitPrice;
  final String lineType;

  int get total => quantity * unitPrice;
}

class InvoiceInput {
  const InvoiceInput(
      {required this.number,
      required this.clientId,
      this.stayId,
      required this.lines,
      this.discount = 0,
      this.deposit = 0});

  final String number;
  final int clientId;
  final int? stayId;
  final List<InvoiceLineInput> lines;
  final int discount;
  final int deposit;
}

class InvoiceRecord {
  const InvoiceRecord(
      {required this.id,
      required this.number,
      required this.clientId,
      required this.total,
      required this.deposit,
      required this.paidAmount,
      required this.status});

  final int id;
  final String number;
  final int clientId;
  final int total;
  final int deposit;
  final int paidAmount;
  final InvoiceStatus status;

  int get balance => total - deposit - paidAmount;
}

abstract interface class BillingRepository {
  Future<InvoiceRecord> createInvoice(InvoiceInput input,
      {required int userId});
  Future<InvoiceRecord?> findInvoice(int id);
  Future<List<InvoiceRecord>> listInvoices();
  Future<void> addPayment(int invoiceId, int amount,
      {required int paymentMethodId, required int userId, String? receipt});
  Future<void> closeInvoice(int invoiceId, {required int userId});
}

class InvoiceCalculator {
  const InvoiceCalculator();

  int subtotal(List<InvoiceLineInput> lines) =>
      lines.fold(0, (sum, line) => sum + line.total);

  int total({required List<InvoiceLineInput> lines, required int discount}) {
    final value = subtotal(lines) - discount;
    if (value < 0) {
      throw const AppException(
          'La réduction ne peut pas dépasser le sous-total.');
    }
    return value;
  }

  int balance(
          {required int total,
          required int deposit,
          required int paidAmount}) =>
      total - deposit - paidAmount;
}

class BillingService {
  BillingService(this._repository,
      {InvoiceCalculator calculator = const InvoiceCalculator()})
      : _calculator = calculator;

  final BillingRepository _repository;
  final InvoiceCalculator _calculator;

  Future<InvoiceRecord> createInvoice(AuthUser user, InvoiceInput input) async {
    _ensureCan(user, 'invoices.write');
    if (input.number.trim().isEmpty) {
      throw const AppException('Le numéro de facture est obligatoire.');
    }
    if (input.lines.isEmpty) {
      throw const AppException('Une facture doit contenir au moins une ligne.');
    }
    if (input.discount < 0 || input.deposit < 0) {
      throw const AppException(
          'Réduction et acompte ne peuvent pas être négatifs.');
    }
    _calculator.total(lines: input.lines, discount: input.discount);
    return _repository.createInvoice(input, userId: user.id);
  }

  Future<List<InvoiceRecord>> listInvoices(AuthUser user) {
    _ensureCan(user, 'invoices.read');
    return _repository.listInvoices();
  }

  Future<void> addPayment(AuthUser user, InvoiceRecord invoice,
      {required int amount,
      required int paymentMethodId,
      String? receipt}) async {
    _ensureCan(user, 'payments.write');
    if (invoice.status != InvoiceStatus.open) {
      throw const AppException(
          'Une facture clôturée ne peut plus recevoir de paiement.');
    }
    if (amount <= 0) {
      throw const AppException('Le paiement doit être supérieur à zéro.');
    }
    if (amount > invoice.balance) {
      throw const AppException('Le paiement dépasse le solde de la facture.');
    }
    await _repository.addPayment(invoice.id, amount,
        paymentMethodId: paymentMethodId, userId: user.id, receipt: receipt);
  }

  Future<void> closeInvoice(AuthUser user, InvoiceRecord invoice) async {
    _ensureCan(user, 'invoices.close');
    if (invoice.status != InvoiceStatus.open) {
      throw const AppException('Cette facture n’est pas ouverte.');
    }
    if (invoice.balance > 0 && !user.can('billing.depart_without_balance')) {
      throw const AppException(
          'Le solde doit être réglé avant la clôture de la facture.');
    }
    await _repository.closeInvoice(invoice.id, userId: user.id);
  }

  void _ensureCan(AuthUser user, String permission) {
    if (!user.can(permission)) {
      throw const AppException(
          'Vous n’avez pas les droits nécessaires pour cette opération.');
    }
  }
}
