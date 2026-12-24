# Plan de migration SQLite vers PostgreSQL

## 1. Objectif

Migrer les données réelles de la base SQLite actuelle sans perte, tout en introduisant `hotel_id`, des UUID, des contraintes d'intégrité et le backend FastAPI. La migration est additive et réversible jusqu'à la validation finale.

## 2. Règles de sécurité avant migration

1. arrêter les écritures métier pendant la bascule ;
2. produire deux sauvegardes SQLite indépendantes ;
3. calculer et conserver le SHA-256 de chaque fichier ;
4. copier la base dans un espace de travail de migration, jamais modifier l'original ;
5. journaliser la version Git, la version du schéma Drift et la date de l'export ;
6. faire un test de restauration avant de lancer l'import réel.

Exemple de contrôle local :

```text
hotelgest.sqlite
hotelgest.sqlite.pre-migration.backup
hotelgest.sqlite.pre-migration.backup.sha256
```

La copie de fichier actuelle devra être remplacée par une sauvegarde SQLite cohérente (`VACUUM INTO` ou connexion en lecture seule) avant la bascule.

## 3. Étapes de migration

### Étape A — inventaire et normalisation

- compter les lignes de chaque table source ;
- repérer les références orphelines, doublons de numéros et dates invalides ;
- détecter les réservations confirmées qui se chevauchent ;
- vérifier les montants négatifs, paiements supérieurs au solde et factures incohérentes ;
- exporter les anomalies dans un rapport bloquant la migration tant qu'elles ne sont pas arbitrées.

### Étape B — créer l'hôtel cible

Créer un unique hôtel de migration : `hotel_id = UUID`. Toutes les données existantes sont rattachées à cet hôtel. Le nom, les coordonnées, la devise et le logo seront ensuite complétés dans le paramétrage.

### Étape C — charger les référentiels

Ordre recommandé :

1. rôles et permissions ;
2. utilisateurs et affectations hôtel ;
3. catégories de chambres ;
4. chambres ;
5. saisons et tarifs ;
6. services et moyens de paiement ;
7. catégories et produits ;
8. clients.

Les identifiants entiers Drift sont conservés dans une table temporaire de correspondance :

```text
migration_id_map(source_table, source_id, target_table, target_uuid)
```

Cette table permet d'importer les relations sans modifier les identifiants de production ni les données source.

### Étape D — charger les opérations

Importer ensuite :

1. réservations ;
2. invités ;
3. séjours et check-in/check-out ;
4. consommations ;
5. factures et lignes ;
6. paiements et reçus ;
7. historiques d'états ;
8. documents ;
9. dépenses et tâches d'exploitation lorsque leurs sources existent.

Les réservations historiques annulées sont importées comme historiques. Les réservations confirmées sont vérifiées avant activation de la contrainte d'exclusion RG01.

### Étape E — audit et activation

- comparer les compteurs source/cible ;
- comparer les sommes financières par service et par moyen de paiement ;
- comparer le nombre de nuits calculées ;
- contrôler chaque relation avec une requête d'orphelins ;
- recalculer les soldes de factures ;
- vérifier les statuts de chambres ;
- activer les contraintes et index ;
- exécuter les tests d'acceptation RG01–RG16 ;
- faire valider le rapport par le responsable de l'établissement.

## 4. Contrôles de non-perte

Le script de migration doit produire un rapport JSON ou CSV contenant au minimum :

```text
table_source
rows_source
rows_imported
rows_rejected
rows_archived
sum_source
sum_target
checksum_source_export
status
```

La migration est considérée réussie seulement si :

- chaque ligne importable possède une cible ;
- les lignes rejetées sont explicitement listées et justifiées ;
- les sommes de factures et paiements correspondent ;
- aucune référence métier n'est perdue ;
- aucune réservation confirmée ne viole RG01 ;
- une restauration de la sauvegarde source est testée.

## 5. Stratégie de bascule

### Préproduction

Faire plusieurs migrations à blanc sur une copie. Mesurer le temps d'exécution et corriger les anomalies de mapping.

### Bascule courte

1. annoncer une fenêtre de maintenance ;
2. empêcher les nouvelles écritures dans l'application locale ;
3. réaliser la sauvegarde finale et son hash ;
4. exécuter l'import ;
5. lancer les validations et tests ;
6. configurer l'URL API du client Windows ;
7. ouvrir l'accès en lecture contrôlée ;
8. réactiver les écritures après validation.

### Retour arrière

Si un contrôle échoue, conserver la base PostgreSQL pour analyse, rétablir l'application SQLite avec la copie sauvegardée, puis corriger le script. Ne jamais écraser la sauvegarde originale.

## 6. Coexistence pendant le développement

Pendant les premières étapes, deux adaptateurs peuvent exister :

- `Drift...Repository` pour les tests locaux et le mode legacy ;
- `Api...Repository` pour le mode serveur.

Une interface de repository commune permettra de basculer par configuration. Le mode legacy sera explicitement identifié dans l'interface et ne sera pas présenté comme une synchronisation hors ligne. Il n'y aura pas de double écriture implicite avant qu'une stratégie de synchronisation soit conçue et testée.

## 7. Livrables de migration

- script d'export SQLite en lecture seule ;
- script de validation source ;
- migrations Alembic ;
- script d'import idempotent ;
- table de correspondance des identifiants ;
- rapport de migration ;
- tests de non-perte ;
- procédure opérateur avec sauvegarde, bascule et retour arrière.
