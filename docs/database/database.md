# Paroisse360 — Conception de la base de données

**Version :** 1.0 | **Statut :** Référence MVP | **SGBD :** MySQL | **Backend :** Laravel / Eloquent

## 1. Objectif et principes

Ce document définit le modèle relationnel MVP de Paroisse360 : entités, relations, contraintes, index et règles de cycle de vie. Les migrations Laravel sont la source de vérité et doivent refléter ce modèle.

- MySQL avec migrations versionnées.
- Clés primaires `BIGINT UNSIGNED` par défaut.
- Horodatages conservés en UTC côté serveur; conversion au fuseau configuré à l'affichage.
- Montants `DECIMAL(15,2)`, jamais `FLOAT` ou `DOUBLE`.
- Chaque transaction porte sa devise. Aucun total multi-devise combiné ni conversion automatique.
- Les opérations financières sont annulées avec motif, date et auteur, jamais supprimées physiquement depuis l'application.
- Les membres sont archivés, pas supprimés physiquement.
- Références métier uniques générées par le serveur.
- Permissions et validations côté backend; masquer un bouton dans Flutter n'est pas un contrôle de sécurité.

## 2. Entités MVP

- `users` : comptes d'accès.
- `roles`, `permissions` et pivots : via `spatie/laravel-permission`.
- `members` : registre des fidèles.
- `member_groups`, `member_group_member` : groupes/mouvements si la fonctionnalité est retenue.
- `events` : événements paroissiaux.
- `contribution_categories`, `contributions` : catégories et recettes.
- `expense_categories`, `expenses` : catégories et dépenses.
- `currencies` : devises activées.
- `parish_settings` : paramètres de la paroisse, MVP mono-paroisse.
- `activity_logs` : traçabilité ciblée des actions sensibles.

### ERD simplifié

```mermaid
erDiagram
    USERS ||--o{ CONTRIBUTIONS : records
    USERS ||--o{ EXPENSES : records
    USERS ||--o{ EVENTS : manages
    USERS ||--o{ ACTIVITY_LOGS : performs
    MEMBERS ||--o{ CONTRIBUTIONS : gives
    EVENTS ||--o{ CONTRIBUTIONS : receives
    EVENTS ||--o{ EXPENSES : relates_to
    CONTRIBUTION_CATEGORIES ||--o{ CONTRIBUTIONS : classifies
    EXPENSE_CATEGORIES ||--o{ EXPENSES : classifies
    CURRENCIES ||--o{ CONTRIBUTIONS : currency
    CURRENCIES ||--o{ EXPENSES : currency
    MEMBERS }o--o{ MEMBER_GROUPS : belongs_to
```

Le diagramme est simplifié : les rôles/permissions sont gérés par le package et les journaux peuvent référencer plusieurs types d'entités.

## 3. Tables

Les types ci-dessous sont indicatifs; utiliser les types Laravel/MySQL équivalents. Les champs `created_at` et `updated_at` sont attendus sur les tables métier.

### 3.1 `users`

| Champ | Type | Règle |
|---|---|---|
| `id` | BIGINT PK | |
| `name` | VARCHAR(150) | Requis |
| `username` | VARCHAR(80) nullable | Unique si renseigné |
| `email` | VARCHAR(190) nullable | Unique si renseigné; email ou username requis |
| `phone` | VARCHAR(30) nullable | |
| `password` | VARCHAR(255) | Hash Laravel |
| `is_active` | BOOLEAN | true par défaut |
| `last_login_at` | DATETIME nullable | |
| `created_at`, `updated_at` | TIMESTAMP | |

Un compte désactivé ne peut ni se connecter ni continuer à utiliser une session valide. La méthode d'identification (email, username ou les deux) sera confirmée avec le SFD.

### 3.2 Rôles et permissions

Utiliser `spatie/laravel-permission` plutôt que créer manuellement les tables du package. Seeder les rôles : `admin_paroisse`, `tresorier`, `secretaire`, `responsable_activites`.

Permissions proposées (à aligner avec la matrice du SFD) : `dashboard.view`; `members.view/create/update/archive`; `events.view/create/update/archive`; `contributions.view/create/update/cancel`; `expenses.view/create/update/cancel`; `reports.financial.view/export`; `users.view/create/update/deactivate`; `settings.view/update`.

Le backend applique ces permissions via middleware/policies. Le frontend peut adapter son interface, sans se substituer à l'autorisation serveur.

### 3.3 `members`

| Champ | Type | Règle |
|---|---|---|
| `id` | BIGINT PK | |
| `member_number` | VARCHAR(30) | Unique, généré serveur |
| `last_name` | VARCHAR(100) | Requis |
| `post_name` | VARCHAR(100) nullable | |
| `first_name` | VARCHAR(100) nullable | |
| `phone` | VARCHAR(30) nullable | |
| `email` | VARCHAR(190) nullable | |
| `photo_path` | VARCHAR(255) nullable | Chemin relatif sur disque privé ; jamais de binaire |
| `gender` | VARCHAR(20) nullable | Valeurs documentées |
| `birth_date` | DATE nullable | Ne doit pas être future |
| `address` | VARCHAR(255) nullable | |
| `registration_date` | DATE | Date courante par défaut |
| `notes` | TEXT nullable | Données personnelles, accès limité |
| `status` | VARCHAR(20) | `active` / `archived` |
| `archived_at` | DATETIME nullable | |
| `archived_by` | BIGINT FK users nullable | |
| `created_at`, `updated_at` | TIMESTAMP | |

Règles : numéro membre non modifiable par un utilisateur ordinaire; archiver préserve les contributions; les membres archivés restent consultables selon permissions; email/téléphone non obligatoires.

`photo_path` est ajouté par la migration additive `add_photo_path_to_members_table` (Phase 12A). Il est nullable afin de préserver tous les membres existants. Il contient uniquement un chemin relatif sur le disque privé `local` (`storage/app/private/members/photos/`) ; aucune image binaire n'est stockée dans MySQL. Les fichiers sont nommés aléatoirement, limités à 5 Mo et aux formats JPEG, PNG ou WebP. La suppression de la photo ne supprime jamais le membre.

### 3.4 Groupes/mouvements (option du SFD)

`member_groups`: `id`, `name` (unique), `description` nullable, `is_active` (true par défaut), timestamps.

`member_group_member`: `member_id` FK, `member_group_id` FK, timestamps nullable, unique composite `(member_id, member_group_id)`.

Cette relation many-to-many permet plusieurs groupes par membre. L'administration complète des groupes n'est pas obligatoire au MVP; une liste initiale peut être seedée. Si l'équipe décide qu'un seul groupe par membre suffit, simplifier avec une FK sur `members` et documenter cette décision avant migration.

### 3.5 `events`

| Champ | Type | Règle |
|---|---|---|
| `id` | BIGINT PK | |
| `title` | VARCHAR(180) | Requis |
| `description` | TEXT nullable | |
| `type` | VARCHAR(80) nullable | Catégorie/type |
| `starts_at` | DATETIME | Requis |
| `ends_at` | DATETIME nullable | Après le début si présent |
| `location` | VARCHAR(180) nullable | |
| `manager_id` | BIGINT FK users nullable | Responsable |
| `status` | VARCHAR(30) | `planned`, `in_progress`, `finished`, `cancelled` |
| `collection_target` | DECIMAL(15,2) nullable | Objectif facultatif |
| `target_currency_id` | BIGINT FK currencies nullable | Requis si objectif renseigné |
| `created_at`, `updated_at` | TIMESTAMP | |

Ne pas accepter de date de fin avant le début. Un événement annulé reste conservé. L'objectif de collecte est informatif, sans comptabilité/budget avancé.

### 3.6 `currencies`

| Champ | Type | Règle |
|---|---|---|
| `id` | BIGINT PK | |
| `code` | CHAR(3) | Unique, code ISO si applicable |
| `name` | VARCHAR(80) | |
| `symbol` | VARCHAR(10) nullable | |
| `decimal_places` | TINYINT | Convention MVP : 2 |
| `is_active` | BOOLEAN | true par défaut |
| `created_at`, `updated_at` | TIMESTAMP | |

USD et CDF sont proposés pour les seeders, à confirmer. Pas de conversion automatique; transactions gardent la devise saisie.

### 3.7 `contribution_categories`

Champs : `id`, `name` (unique), `slug` (unique), `description` nullable, `is_active` (true), `sort_order` (0), timestamps.

Catégories initiales : dîme (`tithe`), offrande ordinaire (`ordinary_offering`), offrande spéciale (`special_offering`), don (`donation`), contribution événement (`event_contribution`), autre (`other`). Les catégories sont seedées; UI de gestion des catégories non nécessaire sauf décision ultérieure.

### 3.8 `contributions`

| Champ | Type | Règle |
|---|---|---|
| `id` | BIGINT PK | |
| `reference` | VARCHAR(40) | Unique, générée serveur |
| `member_id` | BIGINT FK members nullable | NULL pour anonyme |
| `category_id` | BIGINT FK contribution_categories | Requis |
| `event_id` | BIGINT FK events nullable | |
| `currency_id` | BIGINT FK currencies | Requis |
| `amount` | DECIMAL(15,2) | Strictement positif |
| `contributed_at` | DATETIME | Date/heure contribution |
| `payment_method` | VARCHAR(30) | `cash`, `mobile_money`, `bank_transfer`, `other` |
| `notes` | TEXT nullable | |
| `recorded_by` | BIGINT FK users | Requis, issu de l'utilisateur authentifié |
| `status` | VARCHAR(20) | `active` / `cancelled` |
| `cancelled_at` | DATETIME nullable | |
| `cancelled_by` | BIGINT FK users nullable | |
| `cancellation_reason` | TEXT nullable | Requis si annulée |
| `created_at`, `updated_at` | TIMESTAMP | |

Règles : montant positif; contribution anonyme via `member_id = NULL`; catégories/devise actives à la saisie; annulation permissionnée et motivée; transactions annulées exclues des totaux courants; modification permissionnée et journalisée. Une correction importante peut passer par annulation puis nouvelle saisie. L'auteur est fixé côté serveur, jamais fourni librement par le client.

### 3.9 `expense_categories`

Champs : `id`, `name` (unique), `slug` (unique), `description` nullable, `is_active` (true), `sort_order` (0), timestamps.

Catégories initiales proposées : fonctionnement (`operations`), eau/électricité (`utilities`), entretien (`maintenance`), activités/événements (`events`), transport (`transport`), matériel (`equipment`), autre (`other`).

### 3.10 `expenses`

| Champ | Type | Règle |
|---|---|---|
| `id` | BIGINT PK | |
| `reference` | VARCHAR(40) | Unique, générée serveur |
| `label` | VARCHAR(180) | Requis |
| `category_id` | BIGINT FK expense_categories | Requis |
| `event_id` | BIGINT FK events nullable | |
| `currency_id` | BIGINT FK currencies | Requis |
| `amount` | DECIMAL(15,2) | Strictement positif |
| `spent_at` | DATETIME | Requis |
| `payment_method` | VARCHAR(30) | `cash`, `mobile_money`, `bank_transfer`, `other` |
| `description` | TEXT nullable | |
| `receipt_path` | VARCHAR(255) nullable | Justificatif optionnel, stockage privé |
| `recorded_by` | BIGINT FK users | Requis, issu de l'utilisateur authentifié |
| `status` | VARCHAR(20) | `active` / `cancelled` |
| `cancelled_at` | DATETIME nullable | |
| `cancelled_by` | BIGINT FK users nullable | |
| `cancellation_reason` | TEXT nullable | Requis si annulée |
| `created_at`, `updated_at` | TIMESTAMP | |

Justificatif facultatif; si upload, valider taille/type et utiliser un stockage privé. Annulation traçable. Les dépenses annulées sont exclues des totaux.

### 3.11 `parish_settings`

Table de configuration de la paroisse (une ligne principale au MVP mono-paroisse) : `id`, `parish_name` (requis), `logo_path` nullable, `address` nullable, `phone` nullable, `email` nullable, `timezone` (à confirmer), `default_currency_id` FK currencies nullable, timestamps.

Pas de multi-paroisse/tenant au MVP. Modification réservée au rôle autorisé.

### 3.12 `activity_logs`

| Champ | Type | Règle |
|---|---|---|
| `id` | BIGINT PK | |
| `user_id` | BIGINT FK users nullable | Acteur |
| `action` | VARCHAR(80) | Ex. `contribution.created`, `expense.cancelled` |
| `subject_type` | VARCHAR(120) nullable | Type d'entité |
| `subject_id` | BIGINT nullable | ID de l'entité, référence polymorphe sans FK |
| `before` | JSON nullable | Données pertinentes avant |
| `after` | JSON nullable | Données pertinentes après |
| `metadata` | JSON nullable | Motif/autres informations |
| `ip_address` | VARCHAR(45) nullable | Si utile et conforme |
| `created_at` | TIMESTAMP | |

Journaliser au minimum création/modification/annulation de contributions et dépenses, archivage/restauration de membre, actions importantes sur événements si retenues, activation/désactivation compte et changement de rôle. Ne jamais journaliser password, token, secrets ni données personnelles non nécessaires. Ce n'est pas un module d'audit avancé.

## 4. Relations et règles de suppression

- Membres → contributions : empêcher la suppression physique d'un membre référencé; archiver.
- Événements → contributions/dépenses : conserver les événements référencés; annulation/archivage plutôt que suppression.
- Users → transactions : conserver les auteurs; désactiver les comptes.
- Catégories/devise référencées : empêcher suppression physique; désactiver.
- Pivot groupes : suppression en cascade possible uniquement sur le pivot si suppression physique exceptionnelle; en pratique archivage/désactivation.
- Journaux : pas de cascade de suppression depuis les entités métier.

## 5. Index recommandés

- `users`: unique username/email (nullable selon moteur et règles), index `is_active`.
- `members`: unique `member_number`; index `status`, `last_name`, `phone`, `registration_date`.
- `events`: index `starts_at`, `status`, `type`, `manager_id`.
- `contributions`: unique `reference`; index composés `(status, contributed_at)`, `(currency_id, contributed_at)`, `(category_id, contributed_at)`; index `member_id`, `event_id`, `recorded_by`.
- `expenses`: unique `reference`; index composés `(status, spent_at)`, `(currency_id, spent_at)`, `(category_id, spent_at)`; index `event_id`, `recorded_by`.
- Catégories : unique `slug`, index `is_active`/`sort_order`.
- `activity_logs`: index `(subject_type, subject_id)`, `(user_id, created_at)`, `(action, created_at)`.
- Pivot groupes : unique `(member_id, member_group_id)`, index `member_group_id`.

Ne pas créer d'index redondants; vérifier les limites MySQL et la stratégie de recherche.

## 6. Références métier

Formats proposés (à valider) : `MEM-000001`, `CON-YYYYMM-000001`, `EXP-YYYYMM-000001`. Le serveur génère les références. Ne pas utiliser naïvement `MAX(id)+1` sans verrou/transaction. Une table de séquence verrouillée, séquence basée sur ID interne ou identifiant unique sont des options; conserver contrainte UNIQUE et gérer les collisions.

## 7. Intégrité et transactions

- Validation via Laravel Form Requests (ou approche cohérente documentée).
- Création d'une transaction financière, référence et journalisation atomiques dans une transaction DB.
- Annulation : vérifier permission et motif, mise à jour statut/metadata et log atomiques.
- Ne jamais faire confiance aux valeurs frontend `recorded_by`, `cancelled_by`, rôle, permission ou statut d'activation.
- Dashboard et rapports calculés côté backend avec période, statut et devise.
- Agrégats excluent les transactions annulées et séparent les devises.
- Opérations sensibles : permissions serveur et verrouillage si nécessaire contre les modifications concurrentes.

## 8. Seeders et factories

Seeders idempotents (sans doublons lors d'une réexécution) pour : rôles/permissions; devises proposées USD/CDF; catégories contributions/dépenses; paramètres paroissiaux placeholder; comptes de démonstration par rôle; données démo membres, événements, contributions et dépenses. Ne pas committer des secrets de comptes. Les factories couvrent plusieurs devises, transactions annulées, événements futurs/passés, membres archivés. Les données de démo doivent être clairement distinctes des données réelles.

## 9. Ordre de migrations recommandé

1. `users` et tables nécessaires à Sanctum si requises.
2. tables package rôles/permissions.
3. `currencies`.
4. `parish_settings`.
5. `members`.
6. groupes et pivot si validés.
7. `events`.
8. `contribution_categories`.
9. `expense_categories`.
10. `contributions`.
11. `expenses`.
12. `activity_logs`.

Respecter les FK; migrations doivent être exécutables sur une base MySQL vierge et leurs rollbacks testés.

## 10. Hors stockage / hors MVP

Pas de token en clair, mot de passe en clair, intégration réelle de paiement Mobile Money, taux de change/conversion, comptabilité double, budgets avancés, caisse multiple, rapprochement bancaire, multi-paroisse, ni données personnelles inutiles. Les moyens de paiement sont uniquement enregistrés comme libellés d'information.

## 11. Décisions à confirmer

- Nom officiel, coordonnées et paramètres de paroisse.
- Devises réellement utilisées (USD/CDF proposées).
- Login email, username ou les deux.
- Groupes/mouvements : retenus ou non; un ou plusieurs groupes par membre.
- Champs définitifs du fidèle.
- Matrice exacte de permissions par rôle.
- Formats de références.
- Catégories définitives.
- Fuseau horaire.
- Justificatif de dépense : simple champ optionnel ou upload inclus au MVP.

## 12. Critères de validation

- Migrations complètes sur MySQL vierge, FK et uniques valides.
- Transactions financières non supprimables physiquement via l'app; annulation avec motif/auteur/date.
- Contribution anonyme possible.
- Transactions avec devise; rapports et agrégats séparés par devise, annulations exclues.
- Archivage fidèle préservant historique.
- Seeders/factories permettent démonstration du MVP.
- Tests des validations, permissions, annulations, relations et principaux agrégats.

## 13. Notes d'implémentation — Phase 3

**Date :** 30 novembre 2026.

Les migrations Laravel implémentent les tables du présent document. Les précisions suivantes documentent les écarts assumés et les points encore ouverts :

- **`users`** : les colonnes Laravel `email_verified_at` et `remember_token` sont conservées. `email` et `username` sont nullables et uniques séparément ; `phone`, `is_active` et `last_login_at` ont été ajoutés par migration complémentaire. La règle « email ou username requis » sera appliquée par la validation applicative.
- **Rôles et permissions** : `spatie/laravel-permission` 8.5.1 est installé et ses migrations officielles sont utilisées. Le jeu de permissions seedé reprend l'union des permissions documentées ici et dans le contrat API : `events.cancel` remplace `events.archive`, et `members.restore`, `users.deactivate` / `users.manage_roles`, `settings.view` / `settings.update` sont inclus. La matrice exacte par rôle reste à valider.
- **Groupes de fidèles** : les tables `member_groups` et `member_group_member` sont créées car documentées comme option. La relation many-to-many est conservée. Aucun groupe initial n'est seedé et aucune administration n'est développée tant que la décision « groupes retenus ou non » n'est pas confirmée.
- **`members.first_name`** : la colonne reste nullable conformément au présent document, alors que le SFD décrit le prénom comme obligatoire. La validation API devra trancher. `registration_date` n'a pas de valeur par défaut au niveau SQL : elle sera définie par l'application.
- **`members.photo_path`** : ajouté en Phase 12A par migration additive. Le champ est nullable, n'accepte pas de données binaires et n'est pas exposé directement par l'API. Les photos sont stockées sur le disque privé `local` ; le chemin relatif est résolu côté serveur. Aucune migration destructive ni réinitialisation n'est nécessaire.
- **Montants financiers** : `DECIMAL(15,2)` est utilisé pour `amount` et `collection_target`. La stricte positivité et les statuts autorisés seront vérifiés par les Form Requests et services métier, sans contrainte `CHECK` SQL, conformément à la section 7.
- **Références métier** : `member_number`, `reference` (contributions) et `reference` (dépenses) sont uniques en base. Leur génération atomique sera implémentée avec les services métier des phases suivantes.
- **`parish_settings`** : une seule ligne est créée par le seeder. `timezone` reste nullable et `default_currency_id` est renseigné avec `USD` (devise proposée) en attendant la validation des paramètres officiels.
- **Données de démonstration** : `DatabaseSeeder` ne seede que les données de référence. `DemoDataSeeder` est séparé et doit être lancé explicitement ; il génère un mot de passe aléatoire si `DEMO_SEED_PASSWORD` n'est pas fourni.

---

**Document suivant :** `docs/architecture/architecture.md` — architecture backend Laravel, frontend Flutter, flux de données, sécurité, structure de dossiers et conventions.
