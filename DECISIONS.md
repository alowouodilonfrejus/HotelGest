# Décisions HotelGest

## Phase 1

- Le dépôt existant `flutter_windows_app` est réutilisé pour conserver son historique Git.
- La base SQLite est stockée dans le répertoire de données applicatives sous `hotelgest.sqlite`.
- La phase 1 utilise une migration Drift (`schemaVersion = 1`) ; les évolutions futures augmenteront ce numéro et seront ajoutées dans `onUpgrade`.
- Les relations sont représentées par des identifiants entiers dans cette fondation ; les contraintes métier seront appliquées dans les services de `lib/logic`.
- La navigation initiale utilise une `NavigationRail`, adaptée à un poste de réception Windows et aux nombreux modules prévus.
- L’identité visuelle associe bleu encre, lagon, sable et corail pour évoquer un établissement chaleureux sans utiliser un kit SaaS générique.
- Les écrans des phases suivantes sont représentés par des pages temporaires afin de garder une application compilable à chaque phase.

## Phase 2

- Les mots de passe sont hachés avec bcrypt via le package Dart `bcrypt` ; aucun mot de passe n'est conservé en clair.
- Le premier compte est toujours `admin`, créé au premier lancement, avec changement de mot de passe obligatoire après la première connexion.
- Après cinq échecs consécutifs, le compte est bloqué pendant quinze minutes.
- Les permissions sont stockées en JSON dans le rôle ; `AuthorizationService` refuse l'opération dans le service métier lorsqu'un droit manque.
- Le journal d'audit conserve uniquement l'action, le type et l'identifiant technique de l'entité ; les données personnelles sont exclues.
- Toute interaction dans le shell réinitialise l'activité ; une session inactive quinze minutes est déconnectée automatiquement.

## Phase 3

- Les états de chambre utilisent les libellés français persistés en base et une machine d’états explicite dans `lib/logic/rooms`.
- Une chambre sale ou en maintenance ne peut jamais passer directement à occupée ; une chambre occupée passe d’abord par sale lors du départ dans la phase séjour.
- La recherche client est locale, insensible à la casse pour le nom et directe pour le téléphone.
- Les fiches clients sont supprimées logiquement et chaque écriture conserve l’utilisateur et la date de modification.
- La page Paramétrage expose les cinq référentiels de l’hôtel ; leurs écrans d’édition détaillés seront livrés avec les flux métier qui les utilisent.

## Phase 4

- Une réservation créée depuis le planning reçoit un numéro `RES-<timestamp>` ; l’unicité finale reste imposée par l’index unique SQLite.
- Le planning propose jour, semaine et période de 30 jours, avec une liste colorée par état en attendant la grille détaillée par chambre.
- Le chevauchement est testé sur l’intervalle semi-ouvert `[arrivée, départ)`, ce qui permet une arrivée le jour du départ d’une réservation précédente.
- Le tarif saisonnier est recherché nuit par nuit ; une nuit sans tarif est une erreur métier explicite.
- Dans le premier écran de saisie, le réceptionniste saisit les identifiants client et chambre ; les sélecteurs enrichis seront reliés aux référentiels dans la finition du paramétrage.

## Phase 5

- Le check-in est une transaction SQLite : séjour actif, chambre occupée et historique d’état sont écrits ensemble.
- Une arrivée exige une réservation confirmée et refuse explicitement les chambres sales ou en maintenance.
- La prolongation ou réduction met à jour le séjour et la réservation dans la même transaction, après contrôle de chevauchement.
- La clôture et le départ physique restent dans la facturation afin d’appliquer RG07 sur le solde avant de libérer la chambre.

## Phase 6

- Une consommation copie le prix de l’article dans `consumptions.unit_price` au moment de la saisie ; aucune lecture ultérieure du catalogue ne réécrit l’historique.
- Une consommation cible soit un séjour, soit une table ; le service refuse une saisie sans cible.
- La modification porte uniquement sur la quantité ; le prix unitaire reste immuable.
- L’annulation est une transition d’état tracée, séparée du droit de saisie.

## Phase 7

- Les factures sont immuables après clôture ; le service refuse tout paiement supplémentaire sur une facture clôturée.
- L’acompte est conservé séparément du paiement final et déduit dans le calcul du solde.
- L’autorisation `billing.depart_without_balance` est distincte de `invoices.close` et réservée à l’administrateur.
- Les documents PDF sont générés localement avec `pdf` et envoyés à l’impression via `printing`; aucun service en ligne n’est requis.
- La première interface de facture saisit séparément hébergement et consommations, en attendant le raccordement automatique aux lignes détaillées des séjours.

## Phase 8

- Les rapports sont calculés localement à partir de SQLite et couvrent occupation, recettes par service, recettes par moyen de paiement et état des chambres.
- Les exports CSV et XLSX passent par un service dédié ; le chemin de sortie est choisi par l’utilisateur pour rester compatible avec Windows hors ligne.
- La sauvegarde est une copie SQLite contrôlée par permission ; la restauration demande également le droit administrateur et recommande un redémarrage de l’application.
- Les sauvegardes ne sont pas compressées ni chiffrées dans cette version locale mono-poste.

## Phase 9

- Le seeder est lancé après la création du premier administrateur et est idempotent : relancer HotelGest ne duplique aucun référentiel.
- Les données de démonstration comprennent 25 chambres, 3 catégories, 3 saisons avec 9 tarifs, 8 articles, 2 services, 2 moyens de paiement et 3 comptes utilisateurs.
- Les comptes `reception` et `serveur` réutilisent temporairement le mot de passe choisi au premier lancement ; `mustChangePassword` les force à le remplacer.
- La démo ne crée pas automatiquement de réservations ou de factures afin de conserver une base opérationnelle vide pour la saisie réelle.
