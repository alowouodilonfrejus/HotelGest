import 'package:drift/drift.dart';

abstract class AuditedTable extends Table {
  IntColumn get id => integer().autoIncrement()();
  DateTimeColumn get createdAt => dateTime().withDefault(currentDateAndTime)();
  DateTimeColumn get updatedAt => dateTime().withDefault(currentDateAndTime)();
  IntColumn get updatedByUserId => integer().nullable()();
  BoolColumn get isDeleted => boolean().withDefault(const Constant(false))();
}

class Roles extends AuditedTable {
  TextColumn get name => text().unique()();
  TextColumn get permissionsJson => text()();
}

class Users extends AuditedTable {
  TextColumn get username => text().unique()();
  TextColumn get displayName => text()();
  TextColumn get passwordHash => text()();
  IntColumn get roleId => integer()();
  BoolColumn get mustChangePassword =>
      boolean().withDefault(const Constant(true))();
  IntColumn get failedLoginCount => integer().withDefault(const Constant(0))();
  DateTimeColumn get lockedUntil => dateTime().nullable()();
  DateTimeColumn get lastLoginAt => dateTime().nullable()();
}

class RoomCategories extends AuditedTable {
  TextColumn get name => text().unique()();
  IntColumn get capacity => integer()();
  TextColumn get description => text().nullable()();
}

class Rooms extends AuditedTable {
  TextColumn get number => text().unique()();
  IntColumn get categoryId => integer()();
  TextColumn get status => text()();
  TextColumn get notes => text().nullable()();
}

class Seasons extends AuditedTable {
  TextColumn get name => text()();
  DateTimeColumn get startsOn => dateTime()();
  DateTimeColumn get endsOn => dateTime()();
}

class SeasonRates extends AuditedTable {
  IntColumn get seasonId => integer()();
  IntColumn get categoryId => integer()();
  IntColumn get nightlyRate => integer()();
}

class Services extends AuditedTable {
  TextColumn get name => text().unique()();
  TextColumn get description => text().nullable()();
}

class PaymentMethods extends AuditedTable {
  TextColumn get name => text().unique()();
  BoolColumn get isActive => boolean().withDefault(const Constant(true))();
}

class Clients extends AuditedTable {
  TextColumn get firstName => text()();
  TextColumn get lastName => text()();
  TextColumn get phone => text()();
  TextColumn get address => text().nullable()();
  TextColumn get nationality => text().nullable()();
  TextColumn get identityDocument => text().nullable()();
  TextColumn get email => text().nullable()();
}

class Reservations extends AuditedTable {
  TextColumn get number => text().unique()();
  IntColumn get clientId => integer()();
  IntColumn get roomId => integer()();
  DateTimeColumn get arrivalDate => dateTime()();
  DateTimeColumn get departureDate => dateTime()();
  TextColumn get status => text()();
  IntColumn get depositAmount => integer().withDefault(const Constant(0))();
  IntColumn get depositPaymentMethodId => integer().nullable()();
  TextColumn get depositReceipt => text().nullable()();
  TextColumn get cancellationReason => text().nullable()();
  DateTimeColumn get cancelledAt => dateTime().nullable()();
  IntColumn get cancelledByUserId => integer().nullable()();
  TextColumn get notes => text().nullable()();
}

class Stays extends AuditedTable {
  IntColumn get reservationId => integer()();
  IntColumn get clientId => integer()();
  IntColumn get roomId => integer()();
  DateTimeColumn get arrivalDate => dateTime()();
  DateTimeColumn get departureDate => dateTime()();
  DateTimeColumn get checkedInAt => dateTime()();
  DateTimeColumn get checkedOutAt => dateTime().nullable()();
  TextColumn get status => text()();
}

class Articles extends AuditedTable {
  TextColumn get name => text()();
  TextColumn get category => text()();
  IntColumn get unitPrice => integer()();
  BoolColumn get isActive => boolean().withDefault(const Constant(true))();
}

class Consumptions extends AuditedTable {
  IntColumn get articleId => integer()();
  IntColumn get stayId => integer().nullable()();
  TextColumn get tableReference => text().nullable()();
  IntColumn get quantity => integer()();
  IntColumn get unitPrice => integer()();
  DateTimeColumn get consumedAt => dateTime()();
  TextColumn get status => text()();
}

class Invoices extends AuditedTable {
  TextColumn get number => text().unique()();
  IntColumn get clientId => integer()();
  IntColumn get stayId => integer().nullable()();
  IntColumn get subtotal => integer()();
  IntColumn get discount => integer().withDefault(const Constant(0))();
  IntColumn get deposit => integer().withDefault(const Constant(0))();
  IntColumn get total => integer()();
  IntColumn get paidAmount => integer().withDefault(const Constant(0))();
  TextColumn get status => text()();
  DateTimeColumn get closedAt => dateTime().nullable()();
}

class InvoiceLines extends AuditedTable {
  IntColumn get invoiceId => integer()();
  TextColumn get label => text()();
  IntColumn get quantity => integer()();
  IntColumn get unitPrice => integer()();
  IntColumn get total => integer()();
  TextColumn get lineType => text()();
}

class Payments extends AuditedTable {
  IntColumn get invoiceId => integer()();
  IntColumn get paymentMethodId => integer()();
  IntColumn get amount => integer()();
  DateTimeColumn get paidAt => dateTime()();
  TextColumn get receipt => text().nullable()();
}

class RoomStatusHistory extends AuditedTable {
  IntColumn get roomId => integer()();
  TextColumn get fromStatus => text().nullable()();
  TextColumn get toStatus => text()();
  TextColumn get reason => text().nullable()();
}

class AuditLog extends Table {
  IntColumn get id => integer().autoIncrement()();
  IntColumn get userId => integer().nullable()();
  TextColumn get action => text()();
  TextColumn get entityType => text()();
  IntColumn get entityId => integer().nullable()();
  DateTimeColumn get createdAt => dateTime().withDefault(currentDateAndTime)();
}

class Documents extends AuditedTable {
  TextColumn get documentType => text()();
  TextColumn get reference => text()();
  TextColumn get filePath => text()();
  DateTimeColumn get generatedAt => dateTime()();
}

class Settings extends Table {
  TextColumn get key => text().unique()();
  TextColumn get value => text()();
  DateTimeColumn get updatedAt => dateTime().withDefault(currentDateAndTime)();
}
