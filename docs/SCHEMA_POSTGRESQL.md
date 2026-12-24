# Schéma relationnel PostgreSQL cible

## 1. Conventions

- Identifiants métier : `uuid` générés côté serveur.
- Montants : `numeric(14,2)` avec devise au niveau de l'hôtel, CFA par défaut.
- Dates de séjour : `date`; instants d'audit et de paiement : `timestamptz`.
- Suppression : archivage logique lorsque l'historique métier l'exige ; suppression physique interdite sur les documents financiers.
- Toutes les tables métier rattachées à un établissement incluent `hotel_id` et un index commençant par `hotel_id`.
- `created_at`, `updated_at`, `created_by`, `updated_by` sont présents sur les agrégats modifiables.

## 2. Entités et relations

```text
Hotel
 ├─ UserHotel ─ User ─ UserRole ─ Role ─ RolePermission ─ Permission
 ├─ RoomCategory ─ Room ─ RoomStatusHistory
 ├─ Season ─ SeasonalRate ─ RoomCategory
 ├─ Client ─ Reservation ─ ReservationGuest
 │             └─ Stay ─ CheckIn / CheckOut
 ├─ Service ─ ProductCategory ─ Product ─ Consumption
 │                                      └─ RestaurantTable (cible alternative)
 ├─ Invoice ─ InvoiceLine
 │         ├─ Payment ─ PaymentMethod
 │         └─ Receipt
 ├─ HousekeepingTask
 ├─ Maintenance
 ├─ Expense
 └─ AuditLog
```

## 3. Tables principales

### Référentiel et sécurité

- `hotels(id, legal_name, trade_name, address, phone, email, tax_id, currency, timezone, logo_path, is_active)`
- `users(id, username, display_name, password_hash, is_active, must_change_password, failed_login_count, locked_until, last_login_at)`
- `user_hotels(user_id, hotel_id, is_default, is_active)` avec clé primaire composite
- `roles(id, hotel_id nullable, code, name, is_system)`
- `permissions(id, code, description)`
- `role_permissions(role_id, permission_id)`
- `user_roles(user_id, hotel_id, role_id)`
- `sessions(id, user_id, refresh_token_hash, expires_at, revoked_at, last_seen_at)`

Les rôles système peuvent être partagés, mais l'affectation d'un rôle est toujours contextualisée par hôtel.

### Chambres et tarifs

- `room_categories(id, hotel_id, name, capacity, description, base_rate, is_active)`
- `rooms(id, hotel_id, number, category_id, status, notes, is_active)` avec unicité `(hotel_id, number)`
- `room_status_history(id, hotel_id, room_id, from_status, to_status, reason, changed_by, changed_at)`
- `seasons(id, hotel_id, name, starts_on, ends_on)` avec contrôle `ends_on > starts_on`
- `seasonal_rates(id, hotel_id, season_id, category_id, nightly_rate)` avec unicité `(season_id, category_id)`

### Clients, réservations et séjours

- `clients(id, hotel_id, first_name, last_name, phone, email, address, nationality, identity_type, identity_number, identity_expiry, archived_at)`
- `reservations(id, hotel_id, number, client_id, room_id, arrival_date, departure_date, status, adults, children, deposit_amount, notes, cancellation_reason, cancelled_at, cancelled_by)`
- `reservation_guests(id, hotel_id, reservation_id, client_id nullable, first_name, last_name, identity_number, is_primary)`
- `stays(id, hotel_id, reservation_id, client_id, room_id, arrival_date, departure_date, status, checked_in_at, checked_out_at)`
- `check_ins(id, hotel_id, stay_id, checked_in_at, identity_verified, police_form_document_id, performed_by)`
- `check_outs(id, hotel_id, stay_id, checked_out_at, invoice_id, balance_override, override_reason, performed_by)`

Les séjours conservent les dates réellement appliquées. Une prolongation met à jour le séjour et la réservation dans la même transaction, avec le même contrôle de chevauchement.

### Restaurant et bar

- `services(id, hotel_id, code, name, is_active)` ; exemples : `accommodation`, `restaurant`, `bar`
- `product_categories(id, hotel_id, service_id, name, is_active)`
- `products(id, hotel_id, category_id, name, sku, unit_price, is_available, stock_tracking_enabled)`
- `restaurant_tables(id, hotel_id, number, label, status)` avec unicité `(hotel_id, number)`
- `consumptions(id, hotel_id, product_id, stay_id nullable, restaurant_table_id nullable, quantity, unit_price, consumed_at, status, cancelled_at, cancelled_by)`

Une consommation doit cibler un séjour ou une table, jamais les deux et jamais aucune cible. `unit_price` est une copie immuable du prix au moment de la saisie.

### Facturation et paiements

- `invoices(id, hotel_id, number, client_id, stay_id nullable, status, subtotal, discount, deposit, total, paid_amount, issued_at, closed_at)` avec unicité `(hotel_id, number)`
- `invoice_lines(id, hotel_id, invoice_id, service_id, source_type, source_id, label, quantity, unit_price, total, tax_amount)`
- `payment_methods(id, hotel_id, code, name, is_active)`
- `payments(id, hotel_id, invoice_id, payment_method_id, amount, paid_at, reference, receipt_number, recorded_by)`
- `receipts(id, hotel_id, payment_id, document_id, issued_at)`
- `credit_notes(id, hotel_id, invoice_id, number, reason, amount, issued_at, issued_by)`

Les montants sont recalculés et contrôlés dans une transaction verrouillant la facture. Une facture clôturée refuse toute mutation directe.

### Exploitation et traçabilité

- `housekeeping_tasks(id, hotel_id, room_id, task_type, status, assigned_to, started_at, completed_at, notes)`
- `maintenance(id, hotel_id, room_id, status, priority, description, opened_at, resolved_at, opened_by, resolved_by)`
- `expenses(id, hotel_id, service_id nullable, category, amount, occurred_on, supplier, reference, notes, recorded_by)`
- `documents(id, hotel_id, document_type, reference, storage_key, checksum, generated_at, generated_by)`
- `audit_logs(id, hotel_id, user_id nullable, action, entity_type, entity_id, before_data jsonb, after_data jsonb, request_id, created_at)`

## 4. Contraintes critiques

Extension requise : `btree_gist`.

```sql
CREATE EXTENSION IF NOT EXISTS btree_gist;

ALTER TABLE reservations
  ADD CONSTRAINT reservations_valid_period
  CHECK (departure_date > arrival_date);

ALTER TABLE reservations
  ADD CONSTRAINT reservations_confirmed_no_overlap
  EXCLUDE USING gist (
    hotel_id WITH =,
    room_id WITH =,
    daterange(arrival_date, departure_date, '[)') WITH &&
  )
  WHERE (status = 'confirmed');
```

Cette contrainte est la garantie finale de RG01. Elle doit être créée dans une migration après nettoyage des éventuels chevauchements historiques.

Autres contraintes à prévoir :

- `amount >= 0`, `quantity > 0`, `unit_price >= 0` ;
- `discount <= subtotal` ;
- `paid_amount <= total` sauf cas de surpaiement explicitement modélisé ;
- unicité par `hotel_id` des numéros de chambre, réservation, facture et table ;
- clés étrangères `ON DELETE RESTRICT` pour les entités financières ;
- index composés sur `(hotel_id, status)`, `(hotel_id, arrival_date)`, `(hotel_id, departure_date)`, `(hotel_id, phone)`, `(hotel_id, paid_at)` ;
- contrôle qu'une consommation possède exactement une cible (`stay_id` xor `restaurant_table_id`).

## 5. Isolation des données

Les repositories ajoutent systématiquement `WHERE hotel_id = :current_hotel_id`. En production, PostgreSQL pourra renforcer cette règle avec :

```sql
ALTER TABLE reservations ENABLE ROW LEVEL SECURITY;

CREATE POLICY reservations_by_hotel ON reservations
  USING (hotel_id = current_setting('hotelgest.hotel_id')::uuid);
```

La valeur de session PostgreSQL est définie par le backend dans la transaction après validation de la session applicative. Une connexion de base ne doit pas être exposée au client Flutter.
