# IMPLEMENTATION_STATUS.md — Paroisse360

**Dernière mise à jour :** 3 décembre 2026
**Version du suivi :** 2.7
**Branche de travail :** `feature/project-foundation`

---

## 1. État global

| Élément | Statut |
|---|---|
| Phase actuelle | Phase 12B — Intégration Flutter des photos des membres et des cartes PDF (`TESTED`, validation manuelle LDPlayer en attente) |
| État global du MVP | `IN_PROGRESS` |
| Backend Laravel | Socle `TESTED`, fondations de données `TESTED`, authentification `TESTED`, module Fidèles `TESTED`, module Événements `TESTED`, module Contributions backend `TESTED`, module Dépenses backend `TESTED`, module Dashboard/statistiques backend `TESTED`, module Rapports PDF backend `TESTED`, administration des utilisateurs backend `TESTED` (Phase 11A), carte d'identification des membres backend `TESTED` (Phase 12A, bonus, photo privée et QR code de vérification), autres modules métier `NOT_STARTED` |
| Frontend Flutter | Socle `TESTED`, authentification Phase 4B `TESTED`, module Fidèles Phase 5B `TESTED` (+ intégration `ParoisseSuccessScreen`), module Événements Phase 6B `IMPLEMENTED`, module Contributions Phase 7B `TESTED`, module Dépenses Phase 8B `TESTED`, navigation globale Phase 9A `TESTED`, Dashboard frontend Phase 9C `TESTED`, Rapports PDF Phase 10B `TESTED` (validation manuelle à exécuter), administration des utilisateurs Phase 11B `TESTED` (validation manuelle à exécuter), photos des membres et cartes PDF Phase 12B `TESTED` (validation manuelle LDPlayer à exécuter), autres modules métier `NOT_STARTED` |
| Intégration API réelle | `TESTED` (Phase 4A/4B auth ; Phase 5A/6A/7A/8A/9B/10A/11A/12A tests API Laravel ; Phase 5B/6B/7B/8B/9C/10B/11B/12B câblées sur `/api/v1`, validation bout en bout émulateur à exécuter pour Dépenses, Dashboard, Rapports PDF, Utilisateurs et Photos/Cartes PDF) |
| Modules métier | Fidèles backend `TESTED`, Fidèles frontend `TESTED` ; Événements backend `TESTED`, Événements frontend `IMPLEMENTED` (5 tests widget/provider en échec préexistants) ; Contributions backend `TESTED`, Contributions frontend `TESTED` (24 tests unitaires/widgets) ; Dépenses backend `TESTED`, Dépenses frontend `TESTED` (19 tests unitaires/widgets) ; Dashboard/statistiques backend `TESTED`, Dashboard frontend `TESTED` (11 tests unitaires/widgets + 2 tests routeur) ; Rapports PDF backend `TESTED`, Rapports PDF frontend `TESTED` (Phase 10B, 45 tests unitaires/widgets + 19 tests routeur) ; Administration des utilisateurs backend `TESTED` (26 tests API `UserTest`), frontend `TESTED` (Phase 11B, 50 tests unitaires/widgets + 2 tests routeur) ; Carte d'identification et photo des membres backend `TESTED` (Phase 12A), frontend `TESTED` (Phase 12B, 107 tests `members` + `router` + `contributions` réussis, validation manuelle LDPlayer en attente) ; autres modules `NOT_STARTED` |
| Livraison Android | APK debug `TESTED` sur émulateur `SM S9210` (Phase 4B) ; rebuild Phase 8B à vérifier ; parcours rapports PDF Phase 10B, utilisateurs Phase 11B et photos/cartes PDF Phase 12B à valider sur LDPlayer |

Phase 4A a livré le cycle complet d'authentification et d'autorisation backend :
`POST /api/v1/auth/login`, `POST /api/v1/auth/logout` et `GET /api/v1/auth/me` avec
Laravel Sanctum, vérification du compte actif et middleware de permissions. Aucun
module métier CRUD n'a été développé.

Phase 4B a connecté le frontend Flutter (`feature/project-foundation`) au backend
Laravel authentifié via les flux réels :
`POST /auth/login`, `GET /auth/me` et `POST /auth/logout`, avec token stocké dans
`flutter_secure_storage`, redirection auth, splash animé de marque, dashboard
provisoire et écran de vérification de session. Validé sur émulateur Android
(`SM S9210`, Android 9 API 28) avec le backend Laravel local.

Phase 7A a livré le backend complet du module Contributions :
`GET/POST /api/v1/contributions`, `GET/PUT /api/v1/contributions/{id}` et
`POST /api/v1/contributions/{id}/cancel`, avec pagination, recherche, filtres,
génération atomique de références, permissions, validation stricte des montants
et devises, transactions DB, journalisation et annulation tracée sans suppression
physique. Aucun fichier Flutter n'a été modifié.

Phase 8A a livré le backend complet du module Dépenses :
`GET/POST /api/v1/expenses`, `GET/PUT /api/v1/expenses/{id}` et
`POST /api/v1/expenses/{id}/cancel`, avec pagination, recherche (référence,
libellé, description, événement), filtres catégorie/événement/mode/devise/période/
statut, génération atomique de références `EXP-YYYYMM-000001`, permissions
`expenses.*`, validation stricte des montants et devises, transactions DB,
journalisation (`expense.created/updated/cancelled`) et annulation tracée sans
suppression physique. Aucun fichier Flutter n'a été modifié et aucun commit n'a
été effectué.

Phase 9B a livré le backend du tableau de bord et des statistiques :
`GET /api/v1/dashboard/summary`, `GET /api/v1/dashboard/charts`,
`GET /api/v1/dashboard/recent-activities` et
`GET /api/v1/dashboard/upcoming-events`. Les agrégats sont calculés en SQL
(`COUNT`, `SUM`, `GROUP BY`) par devise, les transactions annulées sont exclues
des totaux et des graphiques, et les montants utilisent une arithmétique décimale
exacte (`brick/math`) sans conversion de devise. Les sections sont filtrées selon
les permissions (`members.view`, `events.view`, `contributions.view`,
`expenses.view`) et les périodes sont validées en UTC avec une période de
comparaison équivalente précédente. Aucun fichier Flutter n'a été modifié, aucune
migration n'a été ajoutée et aucun commit n'a été effectué.

Phase 10A a livré le backend du rapport financier PDF : `GET /api/v1/reports/financial/pdf`,
protégé par `reports.financial.export`, avec validation stricte des dates (format
`Y-m-d`, bornes incluses en UTC, 366 jours maximum), filtre de devise optionnel et
option `include_details`. Le PDF A4 est généré en mémoire avec `dompdf/dompdf`
(aucun fichier conservé, aucun chemin exposé) et contient le nom de la paroisse
issu de `parish_settings`, la période, l'utilisateur et la date de génération, les
totaux et répartitions par catégorie par devise, le solde exact calculé avec
`brick/math`, ainsi que le détail des opérations si demandé. Les transactions
annulées et hors période sont exclues, les devises ne sont jamais additionnées ni
converties. Chaque génération est tracée dans `activity_logs`
(`report.financial.generated`). Aucun fichier Flutter n'a été modifié, aucune
migration n'a été ajoutée et aucun commit n'a été effectué.

Phase 10B a intégré le rapport financier PDF dans Flutter sans modifier le
backend : écran `FinancialReportPage` accessible depuis la carte « Rapports PDF »
de `FinancesPage`, protégé par `reports.financial.export`, avec sélection de
période (raccourcis et dates personnalisées bornées à 366 jours), devise
optionnelle (`Toutes`, `USD`, `CDF`) et option `include_details`. Le PDF binaire
est téléchargé via l'unique client Dio, validé (Content-Type, signature `%PDF-`,
corps non vide), enregistré dans le stockage privé de l'application
(`<documents>/reports/`, sans permission de stockage Android), puis ouvert ou
partagé via les applications natives (`open_filex`, `share_plus`). Un seul
rapport est conservé : chaque nouvelle génération supprime les PDF précédents.
Les erreurs JSON renvoyées sur une requête binaire, les 403, 422, erreurs réseau
et échecs d'enregistrement sont gérés, avec réessai et blocage des doubles
soumissions. Les états de chargement, succès, erreur, permission refusée et la
note « période sans données » sont couverts. Aucun commit n'a été effectué.

Phase 11A a livré le backend Laravel de l'administration des utilisateurs :
`GET/POST /api/v1/users`, `GET /api/v1/users/roles`, `GET/PUT /api/v1/users/{id}`,
`PUT /api/v1/users/{id}/roles` et `PATCH /api/v1/users/{id}/status`. La liste est
paginée avec recherche (nom, identifiant, email, téléphone), filtre par rôle et
par état d'activation. Les permissions existantes `users.view`, `users.create`,
`users.update`, `users.deactivate` et `users.manage_roles` sont appliquées par
middleware. Les mots de passe sont hachés et jamais retournés ni journalisés.
L'attribution des rôles exige des rôles existants et limite l'acteur aux rôles
dont les permissions sont incluses dans les siennes ; la modification de ses
propres rôles est interdite. Le dernier administrateur actif ne peut être ni
désactivé ni privé de son rôle (`LAST_ADMIN_PROTECTED`). La désactivation révoque
les tokens Sanctum. Les actions sont tracées dans `activity_logs`. Aucune
migration, aucun fichier Flutter et aucun commit n'ont été ajoutés.

Phase 11B a intégré l'administration des utilisateurs dans Flutter sans modifier
le backend : liste paginée avec recherche debouncée, filtres rôle/activation et
tri, fiche détaillée, création, modification, attribution des rôles via une
feuille dédiée et activation/désactivation avec confirmation. Les écrans
`/admin/users`, `/admin/users/create`, `/admin/users/:id` et
`/admin/users/:id/edit` réutilisent le client Dio, le design system et les
composants partagés existants. L'accès est exposé par une action rapide
« Utilisateurs » du Dashboard, visible avec `users.view`, sans nouvel onglet de
navigation. Le référentiel des rôles n'est chargé que si `users.manage_roles`
est accordée, la modification de ses propres rôles est masquée côté UI
(`SELF_ROLE_CHANGE_FORBIDDEN`) et le backend reste l'autorité pour toutes les
permissions. Aucune donnée fictive, aucun commit.

Phase 12A (bonus) a livré le backend Laravel complet de la carte
d'identification des membres : `GET /api/v1/members/{member}/card/pdf`
(`members.view`), les endpoints photo `GET/POST/DELETE
/api/v1/members/{member}/photo` (`members.view` / `members.update`) et la
vérification publique `GET /api/v1/public/member-verifications/{member}`.
La migration additive `add_photo_path_to_members_table` ajoute
`members.photo_path` (nullable), sans supprimer ni réinitialiser de données.
Les photos sont stockées sur le disque privé `local`, avec un nom aléatoire,
une validation MIME réelle, les formats JPEG/PNG/WebP et une limite de 5 Mo.
Le PDF est généré en mémoire avec `dompdf/dompdf` au format carte bancaire
(85,6 × 54 mm) et affiche le nom complet, le numéro de membre, le statut, la
date d'inscription, l'identité paroissiale, la photo privée lorsqu'elle existe
(monogramme sinon) et un QR code de vérification. Le QR code est généré
localement avec `endroid/qr-code` et encode uniquement une URL publique signée
(HMAC-SHA256, `APP_KEY`), sans données personnelles. L'endpoint public est
limité à 30 requêtes/minute, vérifie la signature avant toute lecture en base et
distingue membre actif, membre archivé, signature invalide et membre introuvable.
Les actions sont tracées dans `activity_logs` (`member.card.generated`,
`member.photo.updated`, `member.photo.deleted`). Aucun fichier Flutter et aucun
commit n'ont été ajoutés.

Phase 12B a intégré dans Flutter les photos des membres et la génération des
cartes PDF sans modifier le backend Laravel : `MemberModel` (`has_photo`,
`photo_url`), `MemberRemoteDataSource` (`GET/POST/DELETE /members/{id}/photo`
et `GET /members/{id}/card/pdf` avec validation `%PDF-` et `Content-Type`),
cache authentifié `memberPhotoProvider` et widget réutilisable `MemberAvatar`
(liste et fiche détaillée avec repli sur initiales), sélection galerie via
`image_picker` (`^1.2.4`) avec prévisualisation avant envoi, annulation,
validation locale (JPEG/PNG/WebP, max 5 Mo), remplacement et suppression
confirmée sous permission `members.update`, ainsi que génération de la carte PDF
(actifs et archivés sous `members.view`), stockage privé unique dans
`<documents>/member_cards/`, ouverture (`open_filex`) et partage/export natif
(`share_plus`). Vérifications exécutées : `flutter analyze --no-pub` (0 erreur)
et 107 tests (`test/features/members`, `test/app/router`,
`test/features/contributions`) tous réussis. Validation manuelle sur LDPlayer en
attente avant toute validation finale de la Phase 12B.

---

## 2. Backend — Laravel

| Élément | Statut | Détails |
|---|---|---|
| Initialisation Laravel | `TESTED` | Laravel 13.44.1, PHP 8.4.0, Composer 2.9.5 |
| Configuration `.env` / `.env.example` | `TESTED` | MySQL `paroisse360_dev`, cache `file`, locale `fr`, timezone UTC |
| Connexion MySQL | `TESTED` | MySQL 9.1.0, connexion `paroisse360_dev` opérationnelle |
| Préfixe API `/api/v1` | `TESTED` | Configuré via `apiPrefix` dans `bootstrap/app.php` |
| Route de santé | `TESTED` | `GET /api/v1/health` → 200, payload conforme, indépendante de MySQL pour le cache |
| Cache et rate limiting | `TESTED` | `CACHE_STORE=file` ; 60 requêtes autorisées/min puis `429` |
| Réponses JSON standardisées | `TESTED` | `App\Support\ApiResponse` |
| Gestion centralisée des erreurs | `TESTED` | `App\Exceptions\ApiExceptionRenderer` (401/403/404/422/429/5xx) |
| CORS | `TESTED` | Origine `localhost:3000` autorisée, origine externe refusée |
| Laravel Sanctum | `TESTED` | v4.5.0, tokens Bearer, `HasApiTokens` sur `User` |
| Spatie Laravel Permission | `TESTED` | v8.5.1, modèles, migrations et seeder de rôles/permissions |
| Migrations métier | `TESTED` | 13 nouvelles migrations, reconstruction et rollback validés sur MySQL |
| Modèles Eloquent | `TESTED` | 10 nouveaux modèles, `User` complété, relations testées |
| Seeders de référence | `TESTED` | Rôles, permissions, devises, catégories, paramètres ; idempotents |
| Seeder de démonstration | `TESTED` | `DemoDataSeeder` séparé, non exécuté par `DatabaseSeeder` |
| Factories | `TESTED` | 10 nouvelles factories + `UserFactory` adaptée |
| Tests backend | `TESTED` | 215 tests, 1854 assertions, tous réussis (Phase 3 + Phase 4A + Phase 5A + Phase 6A + Phase 7A + Phase 8A + Phase 9B + Phase 10A + Phase 11A + Phase 12A, photo et QR inclus) |
| Style backend (Pint) | `TESTED` | `php vendor/bin/pint --test` réussi sur les fichiers Phase 9B, Phase 10A, Phase 11A et Phase 12A ; des écarts de formatage préexistants restent sur certains fichiers des phases Membres/Événements |
| Authentification (login/logout/me) | `TESTED` | Phase 4A — Sanctum Bearer, rate limit 5/min, compte actif, tokens révocables |
| Policies / middleware de permissions | `TESTED` | Middleware Spatie `permission` + `EnsureUserIsActive` validés par tests |
| Module Fidèles (`/api/v1/members`) | `TESTED` | Phase 5A — Liste paginée, recherche, filtres, CRUD, archivage, restauration, journalisation |
| Module Événements (`/api/v1/events`) | `TESTED` | Phase 6A — Liste paginée, recherche, filtres statut/type/responsable/période, CRUD, annulation tracée |
| Module Contributions (`/api/v1/contributions`) | `TESTED` | Phase 7A — Liste paginée, recherche, filtres, création, détails, modification, annulation motivée, traçabilité, intégrité financière |
| Module Dépenses (`/api/v1/expenses`) | `TESTED` | Phase 8A — Liste paginée, recherche, filtres, création, détails, modification, annulation motivée, références `EXP-…`, traçabilité, intégrité financière |
| Module Dashboard (`/api/v1/dashboard/*`) | `TESTED` | Phase 9B — Résumé membres/événements/finances, graphiques par devise, activités récentes, événements à venir, périodes UTC, permissions partielles, montants décimaux exacts |
| Module Rapports PDF (`/api/v1/reports/financial/pdf`) | `TESTED` | Phase 10A — Rapport financier A4 par devise, période validée, répartitions par catégorie, solde exact, détails optionnels, permission `reports.financial.export`, traçabilité, PDF généré en mémoire |
| Module Administration des utilisateurs (`/api/v1/users`) | `TESTED` | Phase 11A — Liste paginée, recherche, filtres rôle/activation, création, détails, modification, attribution de rôles contrôlée, activation/désactivation, protection du dernier administrateur, révocation des tokens, traçabilité |
| Module Carte d'identification et photo (`/api/v1/members/{member}/card/pdf`, `/api/v1/members/{member}/photo`, `/api/v1/public/member-verifications/{member}`) | `TESTED` | Phase 12A (bonus) — Carte PDF 85,6 × 54 mm générée en mémoire, photo privée optionnelle avec monogramme de repli, QR code de vérification signé, nom complet, numéro de membre, statut, date d'inscription, identité paroissiale, permissions `members.view` / `members.update`, traçabilité ; migration additive `photo_path` ; vérification publique limitée à 30 req/min |
| Autres CRUD métier | `NOT_STARTED` | Paramètres et référentiels non exposés |

### Routes disponibles

```text
GET  /api/v1/health                  (public, throttle 60/min)
POST /api/v1/auth/login              (public, throttle 5/min) → 200 / 401 / 403 / 422 / 429
POST /api/v1/auth/logout             (auth:sanctum + compte actif, throttle 60/min) → 200 / 401
GET  /api/v1/auth/me                 (auth:sanctum + compte actif, throttle 60/min) → 200 / 401 / 403
GET  /api/v1/users                   (auth:sanctum + actif + users.view) → 200 / 401 / 403 / 422
POST /api/v1/users                   (auth:sanctum + actif + users.create) → 201 / 401 / 403 / 422
GET  /api/v1/users/roles             (auth:sanctum + actif + users.manage_roles) → 200 / 401 / 403
GET  /api/v1/users/{user}            (auth:sanctum + actif + users.view) → 200 / 401 / 403 / 404
PUT  /api/v1/users/{user}            (auth:sanctum + actif + users.update) → 200 / 401 / 403 / 404 / 422
PUT  /api/v1/users/{user}/roles      (auth:sanctum + actif + users.manage_roles) → 200 / 401 / 403 / 404 / 409 / 422
PATCH /api/v1/users/{user}/status    (auth:sanctum + actif + users.deactivate) → 200 / 401 / 403 / 404 / 409 / 422
GET  /api/v1/members                 (auth:sanctum + actif + members.view) → 200 / 401 / 403 / 422
POST /api/v1/members                 (auth:sanctum + actif + members.create) → 201 / 401 / 403 / 422
GET  /api/v1/members/{member}        (auth:sanctum + actif + members.view) → 200 / 401 / 403 / 404
PUT  /api/v1/members/{member}        (auth:sanctum + actif + members.update) → 200 / 401 / 403 / 404 / 422
POST /api/v1/members/{member}/archive (auth:sanctum + actif + members.archive) → 200 / 401 / 403 / 404 / 409 / 422
POST /api/v1/members/{member}/restore (auth:sanctum + actif + members.restore) → 200 / 401 / 403 / 404 / 409
GET  /api/v1/members/{member}/card/pdf (auth:sanctum + actif + members.view) → 200 (application/pdf) / 401 / 403 / 404 / 500
GET  /api/v1/events                  (auth:sanctum + actif + events.view) → 200 / 401 / 403 / 422
POST /api/v1/events                  (auth:sanctum + actif + events.create) → 201 / 401 / 403 / 422
GET  /api/v1/events/{event}          (auth:sanctum + actif + events.view) → 200 / 401 / 403 / 404
PUT  /api/v1/events/{event}          (auth:sanctum + actif + events.update) → 200 / 401 / 403 / 404 / 409 / 422
POST /api/v1/events/{event}/cancel   (auth:sanctum + actif + events.cancel) → 200 / 401 / 403 / 404 / 409 / 422
GET  /api/v1/contributions           (auth:sanctum + actif + contributions.view) → 200 / 401 / 403 / 422
POST /api/v1/contributions           (auth:sanctum + actif + contributions.create) → 201 / 401 / 403 / 422
GET  /api/v1/contributions/{contribution}        (auth:sanctum + actif + contributions.view) → 200 / 401 / 403 / 404
PUT  /api/v1/contributions/{contribution}        (auth:sanctum + actif + contributions.update) → 200 / 401 / 403 / 404 / 409 / 422
POST /api/v1/contributions/{contribution}/cancel (auth:sanctum + actif + contributions.cancel) → 200 / 401 / 403 / 404 / 409 / 422
GET  /api/v1/expenses              (auth:sanctum + actif + expenses.view) → 200 / 401 / 403 / 422
POST /api/v1/expenses              (auth:sanctum + actif + expenses.create) → 201 / 401 / 403 / 422
GET  /api/v1/expenses/{expense}    (auth:sanctum + actif + expenses.view) → 200 / 401 / 403 / 404
PUT  /api/v1/expenses/{expense}    (auth:sanctum + actif + expenses.update) → 200 / 401 / 403 / 404 / 409 / 422
POST /api/v1/expenses/{expense}/cancel (auth:sanctum + actif + expenses.cancel) → 200 / 401 / 403 / 404 / 409 / 422
GET  /api/v1/dashboard/summary             (auth:sanctum + actif + dashboard.view) → 200 / 401 / 403 / 422
GET  /api/v1/dashboard/charts              (auth:sanctum + actif + dashboard.view + vue financière) → 200 / 401 / 403 / 422
GET  /api/v1/dashboard/recent-activities   (auth:sanctum + actif + dashboard.view + vue financière) → 200 / 401 / 403 / 422
GET  /api/v1/dashboard/upcoming-events     (auth:sanctum + actif + dashboard.view + events.view) → 200 / 401 / 403 / 422
GET  /api/v1/reports/financial/pdf         (auth:sanctum + actif + reports.financial.export) → 200 (application/pdf) / 401 / 403 / 422 / 500
```

### Packages backend ajoutés

- `laravel/sanctum` v4.5.0.
- `spatie/laravel-permission` v8.5.1 (Phase 3).
- `dompdf/dompdf` v3.1.6 (Phase 10A) — moteur de rendu PDF HTML/CSS, compatible PHP 8.4, sans dépendance système additionnelle ; utilisé directement sans wrapper Laravel.

### Tables créées ou complétées en Phase 3

| Table | Rôle |
|---|---|
| `users` (complétée) | `username`, `phone`, `is_active`, `last_login_at` ; `email` nullable |
| `roles`, `permissions`, pivots Spatie | Rôles et permissions |
| `currencies` | Devises activées |
| `parish_settings` | Paramètres mono-paroisse |
| `members` | Registre des fidèles |
| `member_groups`, `member_group_member` | Groupes et pivot many-to-many |
| `events` | Événements paroissiaux |
| `contribution_categories`, `contributions` | Catégories et recettes |
| `expense_categories`, `expenses` | Catégories et dépenses |
| `activity_logs` | Traçabilité des actions sensibles |

### Données de référence seedées

| Donnée | Contenu |
|---|---|
| Rôles | `admin_paroisse`, `tresorier`, `secretaire`, `responsable_activites` |
| Permissions | 27 permissions (union `database.md` / contrat API) |
| Rôles-permissions | 58 associations initiales, matrice à confirmer |
| Devises | `USD`, `CDF` (proposées, à confirmer) |
| Catégories contributions | Dîme, offrande ordinaire, offrande spéciale, don, contribution événement, autre |
| Catégories dépenses | Fonctionnement, eau/électricité, entretien, activités/événements, transport, matériel, autre |
| Paramètres paroissiaux | Une ligne placeholder, devise par défaut `USD`, timezone non définie |

---

## 3. Frontend — Flutter

Aucun fichier frontend n'a été modifié en Phase 3.

| Élément | Statut | Détails |
|---|---|---|
| Initialisation Flutter Android | `TESTED` | Flutter 3.50.0, Dart 3.14.0, package `com.paroisse360.paroisse360` |
| Dépendances | `TESTED` | `flutter pub get` réussi |
| Architecture feature-first | `TESTED` | `app/`, `core/`, `shared/`, `features/auth/`, `features/dashboard/`, `features/members/`, `features/splash/`, `features/finances/`, `features/reports/`, `features/users/` |
| Design System (thème) | `TESTED` | Couleurs, typographie Plus Jakarta Sans, espacements, rayons, thème Material 3 |
| Navigation GoRouter | `TESTED` | Route initiale `/splash` ; garde auth étendue à `/members/*`, `/finances`, `/contributions*`, `/expenses*`, `/reports`, `/admin/users*` (`auth_redirect.dart`) |
| Splash animé de marque | `IMPLEMENTED` | `ParoisseSplashScreen`, `SplashPage`, provider `splashCompletedProvider` |
| Écran de vérification de session | `IMPLEMENTED` | `SessionCheckPage`, bootstrap `/auth/me`, retry, logout |
| Écran de connexion | `IMPLEMENTED` | `LoginPage`, validation, gestion erreurs, appel controller |
| Dashboard provisoire | `TESTED` | Profil, rôles, permissions, accès rapide module Fidèles (`members.view`), logout |
| Module Fidèles (Phase 5B) | `TESTED` | Liste paginée, recherche debouncée 400 ms, filtres statut/sexe, fiche détaillée, création, modification, archivage/restauration, contrôle des permissions UI |
| Module Rapports PDF (Phase 10B) | `TESTED` | Écran période/devise/détails, téléchargement binaire, validation PDF, stockage privé, ouverture/partage natifs, états chargement/erreur/403/stockage, blocage des doubles soumissions ; validation manuelle LDPlayer à exécuter |
| Module Administration des utilisateurs (Phase 11B) | `TESTED` | Liste paginée/recherche/filtres, fiche détaillée, création, modification, attribution des rôles, activation/désactivation, états chargement/vide/erreur, contrôle UI des permissions, confirmation des actions sensibles ; validation manuelle émulateur à exécuter |
| Interceptor 401 global | `IMPLEMENTED` | `UnauthorizedInterceptor` + `SessionExpiryNotifier` + purge session |
| Configuration Dio | `IMPLEMENTED` | Base URL, timeouts, headers JSON, intercepteur Bearer, logs sûrs |
| Gestion centralisée des erreurs réseau | `TESTED` | `ApiException` + tests 401/422/réseau |
| Riverpod | `TESTED` | `ProviderScope`, providers stockage token, Dio et module Membres |
| Stockage sécurisé du token | `IMPLEMENTED` | `flutter_secure_storage` v11, `TokenStorage` + `hasToken`, jamais de mot de passe stocké |
| Configuration d'environnement | `IMPLEMENTED` | `flutter_dotenv`, `.env.example`, fallback Android Emulator |
| Page d'entrée technique | `NOT_STARTED` | Remplacée par le splash auth (Phase 4B) |
| `flutter analyze --no-pub` | `TESTED` | Aucun problème (Phase 11B) |
| Tests Flutter | `TESTED` | 304 tests : 299 réussis, 5 échecs préexistants dans `test/features/events/` (hors périmètre Phase 11B). Phase 11B : 50 tests `test/features/users` + 21 tests `test/app/router` réussis |
| Build APK debug | `TESTED` | Phase 10B : `build\app\outputs\flutter-apk\app-debug.apk` reconstruit. `kotlin.incremental=false` est conservé dans `gradle.properties` pour contourner un verrou de cache Kotlin sous Windows (Kotlin 2.4.20 / AGP 9, module `share_plus`). |
| Exécution sur émulateur | `TESTED` | Validé en Phase 4B sur `SM S9210` (Android 9 API 28) ; parcours Phases 10B et 11B à valider sur LDPlayer |
| Autres écrans métier | `NOT_STARTED` | Paramètres et référentiels |

### Dépendances frontend installées

- `material_ui` (Material 3 officiel Flutter 3.50)
- `flutter_riverpod`
- `go_router`
- `dio`
- `flutter_dotenv`
- `flutter_secure_storage`
- `google_fonts`
- `fl_chart`
- `path_provider` (`^2.1.6`, Phase 10B — répertoire privé des PDF)
- `share_plus` (`^13.3.1`, Phase 10B — partage natif du PDF)
- `open_filex` (`^5.0.0`, Phase 10B — ouverture native du PDF)

`open_filex` déclare des permissions de stockage/média transitives qui ont été
retirées du manifeste Android : les rapports restent dans le stockage privé de
l'application et ne nécessitent aucune permission runtime.

---

## 4. Modules métier

Plusieurs modules métier sont désormais fonctionnels côté backend et/ou frontend.
Le tableau ci-dessous reflète l'état réel de chaque module.

| Module | Fondations DB | Backend API | Frontend | Intégration | Tests métier |
|---|---|---|---|---|---|
| Authentification / utilisateurs | `TESTED` | `TESTED` | `TESTED` (Phase 4B) | `TESTED` (Phase 4A/4B) | `TESTED` |
| Administration des utilisateurs | `TESTED` (schéma existant) | `TESTED` (Phase 11A) | `TESTED` (Phase 11B, 50 tests) | `IMPLEMENTED` (câblage `/api/v1/users`, validation émulateur à faire) | `TESTED` (26 tests API `UserTest` + 50 tests Flutter `users` + 2 tests routeur) |
| Fidèles | `TESTED` | `TESTED` (Phase 5A) | `TESTED` (Phase 5B) | `IMPLEMENTED` (câblage API réel, test émulateur à faire) | `TESTED` (20 tests API + tests unitaires/widgets Flutter) |
| Événements | `TESTED` | `TESTED` (Phase 6A) | `NOT_STARTED` | `NOT_STARTED` | `TESTED` (14 tests API `EventTest`) |
| Contributions | `TESTED` | `TESTED` (Phase 7A) | `TESTED` (Phase 7B) | `IMPLEMENTED` (câblage `/api/v1/contributions`, validation bout en bout émulateur à faire) | `TESTED` (18 tests API + 24 tests unitaires/widgets Flutter) |
| Dépenses | `TESTED` | `TESTED` (Phase 8A) | `TESTED` (Phase 8B) | `IMPLEMENTED` (câblage `/api/v1/expenses`, validation bout en bout émulateur à faire) | `TESTED` (18 tests API + 19 tests unitaires/widgets Flutter) |
| Dashboard / statistiques | `TESTED` | `TESTED` (Phase 9B) | `TESTED` (Phase 9C) | `IMPLEMENTED` (câblage `/api/v1/dashboard/*`, validation émulateur à faire) | `TESTED` (14 tests API `DashboardTest` + 11 tests Flutter `dashboard`) |
| Rapports financiers PDF | `NOT_STARTED` (aucune table dédiée) | `TESTED` (Phase 10A) | `TESTED` (Phase 10B) | `IMPLEMENTED` (câblage `/api/v1/reports/financial/pdf`, validation émulateur à faire) | `TESTED` (17 tests API `FinancialReportTest` + 45 tests Flutter `reports` + 19 tests routeur) |
| Carte d'identification des membres (bonus Phase 12A) | `TESTED` (migration additive `photo_path`, membres existants préservés) | `TESTED` (Phase 12A, photo et QR) | `NOT_STARTED` | `NOT_STARTED` | `TESTED` (tests API `MemberCardTest`, `MemberPhotoTest`, `MemberCardVerificationTest` + test de migration) |

`TESTED` sur les fondations DB signifie : migrations, contraintes, relations,
seeders et factories vérifiés par tests. Cela ne vaut pas validation du module
métier complet.

---

## 5. Tests et vérifications exécutés

| Commande | Résultat |
|---|---|
| `php artisan migrate --force` (`paroisse360_dev`) | 13 migrations exécutées avec succès |
| `php artisan migrate --force` (Phase 12A, `paroisse360_dev`) | 1 migration additive exécutée avec succès : ajout de `members.photo_path`, aucune donnée supprimée |
| `php artisan migrate:status` | 18 migrations au statut `Ran`, aucune migration en attente (après Phase 12A) |
| `php artisan db:seed --force` (deux exécutions) | Succès, aucun doublon |
| Reconstruction + rollback + reconstruction sur base MySQL dédiée | Succès, base de vérification supprimée ensuite |
| `php artisan test` | 81 tests, 557 assertions, tous réussis avant Phase 7A (dont 20 tests `MemberTest` et 14 tests `EventTest`) |
| `php artisan test` (Phase 7A) | 99 tests, 820 assertions, tous réussis (dont 18 tests `ContributionTest`) |
| `php artisan test --filter=ExpenseTest` (Phase 8A) | 18 tests, 271 assertions, tous réussis |
| `php artisan test` (Phase 8A) | 117 tests, 1091 assertions, tous réussis (aucune régression) |
| `php artisan test --filter=DashboardTest` (Phase 9B) | 14 tests, 262 assertions, tous réussis |
| `php artisan test` (Phase 9B) | 131 tests, 1353 assertions, tous réussis (aucune régression) |
| `php artisan test --filter=FinancialReportTest` (Phase 10A) | 17 tests, 93 assertions, tous réussis |
| `php artisan test` (Phase 10A) | 148 tests, 1446 assertions, tous réussis (aucune régression) |
| `php artisan test --filter=UserTest` (Phase 11A) | 26 tests, 135 assertions, tous réussis |
| `php artisan test` (Phase 11A) | 174 tests, 1581 assertions, tous réussis (aucune régression) |
| `php artisan test --filter=MemberCardTest` (Phase 12A initiale) | 11 tests, 60 assertions, tous réussis |
| `php artisan test --filter='MemberPhotoTest\|MemberCardVerificationTest\|MemberCardTest\|MemberPhotoMigrationTest'` (Phase 12A complétée) | 41 tests, 273 assertions, tous réussis après correction du test de flux binaire |
| `php artisan test` (Phase 12A complétée) | 215 tests, 1854 assertions, tous réussis (aucune régression) |
| `php vendor/bin/pint --test` (fichiers Phase 12A complétée) | Réussi sur les 17 fichiers créés/modifiés |
| `composer validate --strict` (Phase 12A complétée) | `composer.json` valide, aucune alerte |
| `php artisan migrate --pretend` (Phase 12A complétée) | SQL généré : `alter table members add photo_path varchar(255) null after email` ; migration ensuite appliquée avec `migrate --force`, sans réinitialisation |
| Génération PDF de contrôle (Phase 12A initiale) | Carte 85,6 × 54 mm générée hors tests (18 216 octets, 1 page), rendu contrôlé visuellement : en-tête, nom, numéro, badge de statut, pied de carte, date d'inscription |
| Génération PDF de contrôle (Phase 12A complétée) | Carte 85,6 × 54 mm avec photo et QR générée hors tests (40 963 octets, 1 page), rendue via HTML et visionneuse PDF : photo privée, QR lisible, mention « Scanner pour vérifier », badge Archivé, pied de carte et date d'inscription contrôlés |
| `php vendor/bin/pint --test` (fichiers Phase 11A) | Réussi sur les 12 fichiers créés/modifiés |
| `php vendor/bin/pint --test` (fichiers Phase 10A) | Réussi sur les 7 fichiers créés/modifiés |
| Génération PDF de contrôle (Phase 10A) | PDF A4 multi-devises généré hors tests (42 322 octets, 3 pages) ; template du rapport contrôlé visuellement via son rendu HTML (en-tête, métadonnées, tableaux, totaux, détails) |
| `php vendor/bin/pint --test` (fichiers Phase 9B) | Réussi sur les 10 fichiers créés/modifiés ; des alertes de formatage préexistantes restent sur certains fichiers des phases Membres/Événements |
| Collection Postman Contributions (`docs/postman/`) | 32 requêtes réparties en 6 dossiers ; fichiers JSON validés ; exécution bout en bout non lancée (seeder de démonstration non exécuté) |
| `GET /api/v1/health` | 200, payload conforme |
| Rate limiting (`/api/v1/health`) | 60 requêtes autorisées puis `429` ; cache fichier vérifié |
| Rate limiting login (`/api/v1/auth/login`) | 5 tentatives par minute puis `429` (vérifié par tests) |
| `GET /api/v1/auth/me` (token valide) | 200, payload utilisateur conforme |
| `GET /api/v1/auth/me` (token absent/invalide) | 401, code `UNAUTHENTICATED` |
| Logout token revocation | Token courant révoqué, token secondaire conservé |
| Tests authentification/auth (Phase 4A) | Login valide/récupération token, identifiants invalides, compte inactif, validation, rate limit, logout/révocation, me, autorisation, compte inactif protégé |
| Phase 4B — Frontend Flutter auth | `TESTED` | Token sécurisé, bootstrap `/auth/me`, splash de marque, login, session-check, dashboard, 401 global, logout ; 68 tests Flutter réussis |
| `flutter analyze --no-pub` (frontend) | `TESTED` | Aucun problème (Phase 11B) |
| `flutter test --no-pub test/features/users` (Phase 11B) | `TESTED` | 50 tests, 100 % réussis (modèle, repository, providers, pages liste/détails/création/modification, rôles, statut) |
| `flutter test --no-pub test/features/users test/app/router` (Phase 11B) | `TESTED` | 71 tests, 100 % réussis (dont garde auth `/admin/users*` et action rapide Dashboard) |
| `flutter test --no-pub test/features/reports` (Phase 10B) | `TESTED` | 45 tests, 100 % réussis (modèles, datasource/repository binaire, stockage privé, providers/contrôleur, page/états UI) |
| `flutter test --no-pub test/app/router` (Phase 10B) | `TESTED` | 19 tests, 100 % réussis (navigation Finances → Rapports → retour, accès limité aux rapports, garde auth `/reports`) |
| `flutter test --no-pub test/app/router test/features/dashboard test/features/members test/features/contributions test/features/expenses` | `TESTED` | 121 tests, 100 % réussis (Phase 9C : routeur/tabs, Dashboard modèles/widgets, Membres, Contributions, Dépenses) |
| `flutter test --no-pub test/features/expenses` | `TESTED` | 19 tests, 100 % réussis (Phase 8B : modèles, formatage financier, repository, providers, UI, Success Screen) |
| `flutter test --no-pub test/features/contributions` | `TESTED` | 24 tests, 100 % réussis (Phase 7B : modèles, formatage financier, repository, providers, UI, Success Screen) |
| `flutter test --no-pub` (frontend complet) | `IN_PROGRESS` | 299 tests réussis, 5 échecs préexistants dans `test/features/events/` (hors périmètre Phase 11B) |
| `flutter build apk --debug --no-pub` (Phase 10B) | `TESTED` | APK debug reconstruit ; le verrou de cache Kotlin incrémental Windows (`share_plus`) est contourné durablement par `kotlin.incremental=false` dans `frontend/android/gradle.properties` |
| Build APK debug (frontend) | `TESTED` | `build\app\outputs\flutter-apk\app-debug.apk` |
| Validation émulateur Android (login / restauration session / logout) | `TESTED` | Backend Laravel local, émulateur `SM S9210` |
| `CACHE_STORE` effectif | `file` |
| Tests de schéma | Tables, colonnes, index uniques et clés étrangères vérifiés |
| Tests de relations | Relations Eloquent principales et pivot des groupes vérifiés |
| Tests de seeders | Données attendues et idempotence vérifiées |
| Tests de factories | Relations, montants et états cohérents vérifiés |
| Tests financiers | Montants décimaux, unicité des références, devises séparées, annulations exclues, anonymat, protection des devises référencées |

Remarque : PHP affiche toujours un avertissement Xdebug non bloquant lié à un
chemin `E:/wamp64` inexistant. Les commandes Artisan et PHPUnit se terminent
correctement.

---

## 6. Blocages

1. **Service MySQL Windows** : `wampmysqld64` ne peut pas être démarré sans
   élévation (`Access is denied`). Le serveur a été lancé manuellement avec
   `mysqld.exe` sur le port 3306 pour les vérifications. Aucun impact sur le code.
2. **Execution Android (resolu)** : un emulateur etait disponible.
3. **Xdebug** : le `php.ini` charge un DLL Xdebug vers un chemin `E:/wamp64`
   inexistant (PHP réel : `C:\wamp64`). Avertissement non bloquant, mais bruyant.
4. **Décisions métier ouvertes** : matrice exacte des permissions, groupes de
   fidèles, format des références et champs définitifs des fidèles restent à
   valider. Les fondations sont prévues pour être ajustées sans refonte.
5. **Génération des références** : `member_number` (`MEM-000001`), les références
   de contributions (`CON-YYYYMM-000001`) et de dépenses (`EXP-YYYYMM-000001`)
   sont générées de façon atomique ; validation officielle des formats restante.

---

## 7. Décisions en attente

Conformément aux documents de référence, les décisions suivantes ne doivent pas
être inventées :

- Nom officiel de la paroisse et identité visuelle définitive.
- Mode de connexion : email, nom d'utilisateur ou les deux (Phase 4A :
  login par `email` implémenté selon le contrat API ; validation du mode
  définitif restante ouverte).
- Devises réellement activées (USD/CDF proposées).
- Devise par défaut officielle des paramètres paroissiaux.
- Fuseau horaire officiel de la paroisse.
- Champs définitifs du fidèle, notamment le caractère obligatoire du prénom
  (le SFD le dit obligatoire, `database.md` le déclare nullable).
- Groupes/mouvements : retenus ou non, un ou plusieurs par membre.
- Matrice exacte des permissions par rôle.
- Formats définitifs des références (`MEM-…`, `CON-…`, `EXP-…`) : `MEM-000001`,
  `CON-YYYYMM-000001` et `EXP-YYYYMM-000001` implémentés, validation officielle
  des formats restante.
- Catégories définitives de contributions et dépenses.
- Tableau de bord : période par défaut (`current_month`), période de comparaison
  (période équivalente précédente), limites de période personnalisée (366 jours),
  définition de « prochains événements » (`starts_at >= now`, statuts non annulés)
  et exposition de toutes les devises actives dans les agrégats. Ces choix sont
  implémentés mais restent à valider par le propriétaire.
- Niveau de détail du rapport PDF : `include_details` optionnel (défaut `false`), volume non plafonné, aucun logo paroissial rendu tant qu'aucune identité officielle n'est configurée.
- Devise du rapport : `currency_code` optionnel produisant une section par devise, ou devise unique obligatoire à trancher.
- Limite de 366 jours appliquée aux périodes de rapport, par cohérence avec le Dashboard.
- Conservation des PDF sur l'appareil : un seul rapport est conservé dans le stockage privé (implémenté en Phase 10B), à valider comme politique définitive.
- Ouverture et partage natifs : le comportement dépend des applications PDF installées sur l'appareil ; parcours à valider sur LDPlayer.
- Rapport financier limité aux événements du `responsable_activites` : non implémenté, ce rôle n'a aucune permission de rapport.
- Justificatif de dépense : simple champ ou upload au MVP. Phase 8A : `receipt_path`
  existe en base et est exposé en lecture seule, mais aucun upload ni écriture
  n'est autorisé via l'API.
- URL d'hébergement de l'API de démonstration.
- Politique de mot de passe des comptes de démonstration.
- Règles d'administration des utilisateurs (Phase 11A) : email obligatoire à la
  création tant que la connexion utilise l'email, mot de passe de 8 caractères
  minimum, attribution d'un rôle limitée aux rôles dont les permissions sont
  déjà détenues par l'acteur, blocage de la modification de ses propres rôles et
  protection du dernier administrateur actif. Ces règles sont implémentées et
  restent à valider par le propriétaire.
- Administration des utilisateurs (Phase 11B) : accès à la liste depuis une
  action rapide du Dashboard (`users.view`) sans nouvel onglet ; référentiel des
  rôles chargé uniquement avec `users.manage_roles` ; création soumise à
  `users.create` et à la disponibilité du référentiel ; modification de ses
  propres rôles masquée ; activation/désactivation soumise à
  `users.deactivate`. Ces choix d'interface restent à valider par le
  propriétaire.
- Carte d'identification des membres (Phase 12A, bonus) : `members.view` est
  réutilisée pour la carte et la consultation de photo ; `members.update` est
  requise pour l'upload et la suppression de photo ; aucune nouvelle permission
  n'a été créée. La photo est privée (disque `local`, chemin relatif, UUID,
  JPEG/PNG/WebP, 5 Mo), le QR code encode uniquement une URL publique signée et
  l'archivage reste visible sans jamais présenter un membre archivé comme actif.
  L'URL publique est configurée par `PAROISSE360_CARD_VERIFICATION_URL` (repli
  `APP_URL`) et doit être un domaine public sans localhost ni IP locale. Restent
  à valider par le propriétaire : permission dédiée éventuelle
  (`members.card.export`), URL publique réelle, politique de conservation des
  photos, durée/rotation des signatures et stratégie de révocation.

---

## 8. Prochaine étape recommandée

**Phase 12A — Backend Laravel de la carte d'identification des membres, photo et QR code (bonus) : IMPLÉMENTÉ ET TESTÉ (`TESTED`, 215 tests backend / 1854 assertions, 41 tests ciblés / 273 assertions, Pint réussi, migration vérifiée puis appliquée, rendu PDF photo + QR contrôlé visuellement). Revue du rapport, tests manuels Postman et validation explicite du propriétaire requis avant de déclarer la phase `COMPLETED` et avant de commencer la Phase 12B.**

Notes Phase 12A complétée :
- Endpoints ajoutés : `GET /api/v1/members/{member}/card/pdf` (`members.view`), `GET /api/v1/members/{member}/photo` (`members.view`), `POST` et `DELETE /api/v1/members/{member}/photo` (`members.update`), et `GET /api/v1/public/member-verifications/{member}` (public, signature obligatoire, `throttle:30,1`).
- Migration additive `2026_12_03_000000_add_photo_path_to_members_table` : colonne `members.photo_path` `VARCHAR(255)` nullable, sans suppression ni réinitialisation. Les membres existants restent inchangés avec `photo_path = NULL`. Elle a été vérifiée en `--pretend`, puis appliquée sur `paroisse360_dev` ; `migrate:status` affiche 18 migrations `Ran` et aucune en attente.
- Service `MemberPhotoService` : stockage sur le disque privé `local` sous `members/photos/`, nom UUID, validation MIME réelle et contenu image, formats JPEG/PNG/WebP, limite 5 Mo, remplacement avec nettoyage de l'ancien fichier après succès, suppression sans supprimer le fidèle, chemins relatifs uniquement.
- `MemberResource` expose `has_photo` et `photo_url` (relative) sans exposer `photo_path` ni chemin absolu. L'endpoint photo renvoie un flux binaire avec `Content-Type`, `Content-Disposition: inline`, cache privé et `X-Content-Type-Options: nosniff`.
- Service `MemberVerificationUrlService` : URL publique validée strictement (schéma HTTP/HTTPS, hôte public, pas de localhost/IP locale, pas de chemin), signature HMAC-SHA256 avec `APP_KEY`. Le QR code est généré localement par `App\Reporting\MemberCardQrCode` avec `endroid/qr-code` (PNG, niveau de correction moyen) et incorporé en data URI.
- Vérification publique : signature contrôlée avant lecture en base, réponse minimale `card_valid`, nom complet, numéro de membre, nom de paroisse, statut et résultat (`valid_active` / `valid_archived`). Aucune donnée personnelle sensible (téléphone, email, adresse, date de naissance, notes) et aucune donnée membre pour une signature invalide.
- Carte PDF conservée au format 85,6 × 54 mm, une page, avec photo privée ou monogramme, QR code et mention « Scanner pour vérifier », badge `Actif`/`Archivé`, identité paroissiale, date d'inscription. Renderer Dompdf existant réutilisé, ressources distantes/PHP/JavaScript toujours désactivés.
- Traçabilité : `member.card.generated`, `member.photo.updated`, `member.photo.deleted`. Aucun chemin absolu ni contenu binaire dans les journaux.
- Tests : `MemberCardTest`, `MemberPhotoTest`, `MemberCardVerificationTest` et `MemberPhotoMigrationTest` couvrent upload/view/delete, permissions, formats, taille, remplacement, 404 contrôlés, URL locale rejetée, signature valide/invalide/absente, membre actif/archivé/introuvable, rate limiting, absence de données personnelles et présence du QR dans le PDF.
- Configuration : `PAROISSE360_CARD_VERIFICATION_URL` documentée dans `.env.example` ; la génération échoue explicitement (`CARD_VERIFICATION_URL_INVALID`) si l'URL est absente ou locale. En développement, une URL publique réelle (tunnel, environnement de recette ou domaine) est donc nécessaire pour générer une carte.
- Dépendances : `endroid/qr-code` 6.1.0, `bacon/bacon-qr-code` 3.1.1 et `dasprid/enum` 1.0.7 ajoutés. La contrainte `php` de `backend/composer.json` est passée de `^8.3` à `^8.4`, conformément au README et aux instructions du projet (PHP 8.4), car `endroid/qr-code` 6.1.0 exige PHP `^8.4`.
- Environnement : le PHP local a `upload_max_filesize=2M` ; la limite applicative de 5 Mo nécessite de relever cette valeur (et `post_max_size`) sur le serveur pour les tests manuels de fichiers réels supérieurs à 2 Mo.
- Aucun fichier Flutter, aucun autre module métier, aucune Phase 12B, aucun commit/push/merge. Aucune migration destructive, aucun `migrate:fresh` ni `db:wipe`.
- Vérifications manuelles Postman restant à exécuter : carte avec compte `members.view`, membre actif/archivé/inexistant, photo (upload JPEG/PNG/WebP, remplacement, suppression, view, 403/422/404), URL de vérification valide, signature altérée, absence de signature, membre introuvable avec signature valide, rate limiting 429, scan du QR imprimé et contrôle du journal d'activité.

**Phase 11B — Frontend Flutter de l'administration des utilisateurs : IMPLÉMENTÉ ET TESTÉ (`TESTED`, 50 tests `test/features/users`, 21 tests `test/app/router`, `flutter analyze --no-pub` sans erreur, suite complète 299 tests réussis pour 5 échecs préexistants dans `test/features/events/`). Validation manuelle sur émulateur et validation explicite du propriétaire requises avant de déclarer la phase `COMPLETED`.**

Notes Phase 11B :
- Module `frontend/lib/features/users/` organisé en couches : modèle (`UserModel`, `UserPage`, `UserListParams`, `UserRoleOption`), source de données distante, repository, état (`UserListState`, `UserActionState`) et providers Riverpod.
- Endpoints réellement consommés : `GET /api/v1/users`, `POST /api/v1/users`, `GET /api/v1/users/roles`, `GET/PUT /api/v1/users/{id}`, `PUT /api/v1/users/{id}/roles` et `PATCH /api/v1/users/{id}/status`. Aucun mock, aucune donnée fictive.
- Routes ajoutées hors shell : `/admin/users`, `/admin/users/create`, `/admin/users/:id` et `/admin/users/:id/edit`. `/admin/users/create` est déclarée avant `/admin/users/:id`. La garde d'authentification GoRouter couvre désormais `/admin/users*`.
- Point d'entrée : action rapide « Utilisateurs » du Dashboard, affichée avec `users.view`, sans nouvel onglet dans la barre inférieure.
- Liste : recherche debouncée (400 ms), filtres rôle et état d'activation, tri, pagination serveur (`per_page` borné à 100 côté backend), pull-to-refresh, états chargement/vide/erreur et blocage des doubles chargements.
- Création : nom, identifiant, email, téléphone, mot de passe et rôles ; validation locale + erreurs 422 par champ ; le référentiel des rôles n'est chargé qu'avec `users.manage_roles` et la soumission reste désactivée sans rôles disponibles.
- Modification : nom, identifiant, email, téléphone, mot de passe facultatif et état actif ; les rôles passent exclusivement par `PUT /users/{id}/roles` via `UserRoleEditSheet`, avec confirmation.
- Détails : rôles, permissions, dernier accès, création et modification ; activation/désactivation avec confirmation. Les codes `LAST_ADMIN_PROTECTED` (409), `SELF_ROLE_CHANGE_FORBIDDEN` (403) et `ROLE_NOT_ASSIGNABLE` (403) sont affichés explicitement.
- Actions sensibles protégées côté UI (permissions) et côté serveur (middleware) ; les providers de liste/détails sont rafraîchis après chaque mutation réussie ; les 401/403 et erreurs réseau sont gérées.
- Tests : 50 tests `test/features/users` (modèle/sérialisation, repository, providers, pages liste/détails/création/modification, rôles, statut) et 2 tests routeur Phase 11B (action rapide Dashboard, garde auth). Aucun test existant n'a été supprimé ou désactivé.
- Vérifications manuelles restant à exécuter sur émulateur : connexion avec un compte `users.view`, recherche/filtres/pagination, création avec rôles, modification, changement de rôles, activation/désactivation, refus 403 et protection du dernier administrateur.
- Aucun fichier backend, migration, seeder, module Fidèles/Événements/Contributions/Dépenses/Dashboard/PDF ni aucun commit n'a été modifié.

**Phase 11A — Backend Laravel de l'administration des utilisateurs : IMPLÉMENTÉ ET TESTÉ (`TESTED`, 26 tests `UserTest`, suite complète 174 tests réussis, Pint réussi). Phase 11B engagée à la demande du propriétaire.**

Notes Phase 11A :
- Endpoints ajoutés : `GET/POST /api/v1/users`, `GET /api/v1/users/roles`,
  `GET/PUT /api/v1/users/{user}`, `PUT /api/v1/users/{user}/roles` et
  `PATCH /api/v1/users/{user}/status`.
- Permissions existantes réutilisées sans nouveau système : `users.view`,
  `users.create`, `users.update`, `users.deactivate`, `users.manage_roles`.
  Aucun seeder ni migration n'a été modifié.
- Liste paginée avec recherche sur `name`, `username`, `email`, `phone`, filtres
  `role` et `is_active`, tri contrôlé et `per_page` limité à 100.
- Création : email obligatoire (le login actuel est par email), `username`
  facultatif unique, mot de passe haché, rôles existants obligatoires.
- Modification : nom, identifiant, email, téléphone et mot de passe ; les rôles
  et le statut passent par leurs endpoints dédiés.
- Attribution des rôles : rôles existants obligatoires, modification de ses
  propres rôles interdite (`SELF_ROLE_CHANGE_FORBIDDEN`), attribution limitée aux
  rôles dont toutes les permissions sont détenues par l'acteur
  (`ROLE_NOT_ASSIGNABLE`), dernier administrateur actif protégé
  (`LAST_ADMIN_PROTECTED`).
- Désactivation logique via `is_active`, révocation de tous les tokens Sanctum du
  compte, historique conservé.
- Aucun mot de passe ni hash dans les réponses ou les journaux d'activité.
  Actions tracées : `user.created`, `user.updated`, `user.roles_updated`,
  `user.activated`, `user.deactivated`.
- Tests : 26 tests `UserTest` (liste, refus de permission, détails, création,
  validations, rôles inexistants, élévation de privilèges, auto-attribution,
  modification, rôles, activation/désactivation, dernier administrateur,
  absence de mot de passe).
- Aucun fichier Flutter, aucune migration et aucun commit.

**Phase 10B — Frontend Flutter des rapports financiers PDF : IMPLÉMENTÉ ET TESTÉ (`TESTED`, 45 tests `test/features/reports`, 19 tests routeur, `flutter analyze --no-pub` sans erreur, 247 tests complets réussis pour 5 échecs préexistants dans `test/features/events/`). Validation manuelle sur LDPlayer et validation explicite du propriétaire requises avant de déclarer la phase `COMPLETED`.**

Notes Phase 10B :
- Intégration du seul endpoint réel de la Phase 10A, `GET /api/v1/reports/financial/pdf`, protégé par `reports.financial.export`. Aucun endpoint, règle financière ou fichier backend n'a été modifié.
- Accès depuis la carte « Rapports PDF » de `FinancesPage` (`/reports`), sans nouvel onglet principal. L’onglet Finances et la carte sont visibles dès que l’utilisateur possède `reports.financial.export`.
- Paramètres envoyés : `start_date` et `end_date` (`Y-m-d`), `currency_code` optionnel (`Toutes` = paramètre omis), `include_details` (`true`/`false`). Période limitée à 366 jours côté Flutter, le backend restant la source de vérité.
- Le client Dio existant est réutilisé avec `ResponseType.bytes` et `Accept: application/pdf`. Les erreurs JSON renvoyées sur une réponse binaire (401/403/422/500) sont décodées et affichées ; les corps vides, Content-Type non PDF et signatures invalides sont rejetés.
- Le PDF est enregistré dans `<documents privés>/reports/`, sans permission de stockage Android. Un seul rapport est conservé : les PDF précédents sont supprimés à chaque nouvelle génération, et les noms sont assainis pour empêcher toute traversée de chemin.
- Les actions « Ouvrir » et « Partager » utilisent le vrai fichier via `open_filex` et `share_plus` ; aucun faux URL ni téléchargement simulé. Les échecs d’enregistrement, d’ouverture et de partage sont signalés avec réessai.
- La garde d’authentification GoRouter couvre désormais `/reports` (`auth_redirect.dart`) ; sans cette correction, la route était redirigée vers le Dashboard.
- Vérifications manuelles LDPlayer restant à exécuter : génération avec et sans devise, avec/sans détails, ouverture réelle du PDF, feuille de partage Android, période sans données, refus 403 et comportement hors ligne.
- Aucun commit, push, merge ou modification backend n'a été effectué.

**Phase 10A — Backend des rapports financiers PDF : VALIDÉE ET TESTÉE (`TESTED`, 17 tests `FinancialReportTest`, suite complète 148 tests réussis, Pint réussi, template PDF A4 multi-devises contrôlé visuellement).**

Notes Phase 10A :
- Un seul rapport implémenté, conformément au SFD : le rapport financier de période (`GET /api/v1/reports/financial/pdf`).
- La permission utilisée est `reports.financial.export` ; `reports.financial.view` seule ne suffit pas. `admin_paroisse` et `tresorier` ont accès, `secretaire` et `responsable_activites` sont refusés.
- `currency_code` est optionnel : sans filtre, le PDF contient une section indépendante par devise active (ou utilisée sur la période) et commence chaque section sur une nouvelle page. Aucun total inter-devises.
- `include_details` accepte `true`/`false`/`1`/`0` et vaut `false` par défaut. Les détails sont triés par date métier puis identifiant.
- Le PDF est produit en mémoire (`dompdf/dompdf` v3.1.6), renvoyé en pièce jointe avec un nom `rapport-financier_{start}_{end}[_{CODE}].pdf` ; aucun fichier n'est écrit sur le disque.
- La génération est journalisée dans `activity_logs` avec période, devise, option de détail, nom de fichier et IP.
- Aucune migration, aucun changement Flutter, aucun commit.

**Phase 9C — Flutter Dashboard, intégration API & cohérence de navigation : IMPLÉMENTÉ ET TESTÉ (`TESTED`, `flutter analyze --no-pub` sans erreur, 121 tests Flutter réussis sur routeur, Dashboard, Membres, Contributions et Dépenses). Validation manuelle sur émulateur/LDPlayer et validation explicite du propriétaire requises avant de déclarer la phase `COMPLETED`.**

Notes Phase 9C :
- Dashboard réel connecté aux 4 endpoints Phase 9B (`GET /api/v1/dashboard/summary`, `charts`, `recent-activities`, `upcoming-events`) via `DashboardRemoteDataSource`, `DashboardRepositoryImpl` et `DashboardNotifier` (`dashboardProvider`).
- Ségrégation stricte des devises (`USD` et `CDF`) via un sélecteur dédié sans aucune addition ni conversion inter-devises, avec formatage décimal exact (`DashboardAmountFormatter`).
- Graphique d'évolution `fl_chart` (`_ParoisseSplineChart`) avec regroupement adaptatif (`day` / `month`), infobulle tactile et état vide explicite.
- Filtres de période (`current_month`, `previous_month`, `current_year`, `custom` borné à 366 jours), pull-to-refresh, actions rapides permissionnées (`context.push(...)`), prochains événements et opérations récentes.
- Ajustement visuel de `ParoisseBottomNav` (navigation purement typographique sans icônes, hauteur `68dp`, fond dégradé bleu pétrole continu, point blanc `4.5dp` sous l'onglet actif `14sp w600`) et feuilles claires arrondies en bas (`Radius.circular(28)`) sur les 4 onglets.
- Suppression des boutons retour vers le Dashboard sur les pages racines `MemberListPage` et `EventListPage`, et retour contextuel (`context.canPop() ? context.pop() : context.go(...)`) sur les pages secondaires Membres et Événements.

**Phase 9B — Backend Dashboard et statistiques : IMPLÉMENTÉ ET TESTÉ (`TESTED`, 14 tests `DashboardTest`, suite complète 131 tests réussis, Pint réussi). Validation explicite du propriétaire requise avant de déclarer la phase `COMPLETED` et avant de démarrer la Phase 9C (Frontend Dashboard).**

Notes Phase 9B :
- Les quatre endpoints (`summary`, `charts`, `recent-activities`, `upcoming-events`) sont protégés par `dashboard.view`; les données financières et les sections membres/événements sont filtrées par permissions supplémentaires.
- Périodes disponibles : `current_month` (défaut), `previous_month`, `current_year` et `custom`; bornes incluses en UTC, période personnalisée limitée à 366 jours, comparaison avec la période équivalente précédente.
- Les agrégats financiers sont calculés par devise, sans conversion ni total multi-devises; les transactions `cancelled` sont exclues des totaux et graphiques, mais restent visibles dans `recent-activities` avec leur statut.
- Les montants sont des chaînes à 2 décimales produites avec `brick/math` (arithmétique exacte).
- `charts` remplit les périodes sans données à `0.00` et expose `has_data` par devise et au niveau global.
- `upcoming-events` retourne les événements `planned`, `in_progress` ou `finished` dont `starts_at >= now`, triés par date, sans les annulés.
- Contrat API section 10 et notes d'architecture mis à jour. Aucune migration, aucun changement Flutter, aucun commit.

**Phase 9A — Navigation globale Flutter : IMPLÉMENTÉE ET TESTÉE (`TESTED`, 69 tests `test/app/router`, `test/features/members`, `test/features/dashboard` + 43 tests `test/features/contributions`, `test/features/expenses` réussis, `flutter analyze --no-pub` sans erreur).**

Notes Phase 9A :
- Navigation principale implémentée avec `StatefulShellRoute.indexedStack` dans `lib/app/router/app_router.dart` et `MainShellScaffold` / `ParoisseBottomNav` (`lib/app/widgets/main_shell_scaffold.dart`) autour des 4 destinations : Accueil (`/dashboard`), Membres (`/members`), Activités (`/events`) et Finances (`/finances`).
- La page centrale `FinancesPage` (`lib/features/finances/presentation/pages/finances_page.dart`) donne accès aux modules existants Contributions (`/contributions`) et Dépenses (`/expenses`) selon les permissions (`contributions.view`, `expenses.view`), sans dupliquer de logique métier.
- Les pages secondaires (création, édition, détails, listes Contributions/Dépenses, `ParoisseSuccessScreen`) restent hors shell afin de masquer la barre inférieure et préserver leurs flux dédiés.
- Le module Fidèles (`MemberCreatePage`, `MemberEditPage`, `MemberDetailPage` archivage/restauration) utilise désormais `ParoisseSuccessScreen` (`AppRoutes.success`) à la place des `SnackBar` de succès.

Historique Phase 8B : frontend Dépenses `TESTED` (19 tests).

Vérifications manuelles recommandées sur émulateur (`emulator-5554` / LDPlayer) connecté au backend Laravel local avant validation :
- Parcourir la liste des dépenses (recherche debouncée, filtres statut/catégorie/devise/mode de paiement/période, tri, pagination, pull-to-refresh).
- Créer une dépense (avec et sans événement lié, en `USD` puis en `CDF`), vérifier le `ParoisseSuccessScreen` et les détails.
- Modifier une dépense active, puis annuler une dépense avec motif obligatoire et vérifier son blocage en édition.

Notes Phase 8B :
- Le backend n'exposant pas encore `GET /api/v1/expense-categories` ni `GET /api/v1/currencies`, le frontend s'appuie sur les référentiels seedés officiels (`ExpenseCategory.seededDefaults` IDs 1..7, `ExpenseCurrency.seededDefaults` `USD`/`CDF`) enrichis dynamiquement par les catégories et devises retournées dans les réponses `/api/v1/expenses`.
- Les montants sont conservés et validés sous forme de chaînes décimales exactes (`ExpenseAmountFormatter`), sans calcul flottant ni mélange de devises.
- `ParoisseSuccessScreen` (`AppRoutes.success`) est réutilisé sans duplication pour la création, la modification et l'annulation.

**Phase 8A — Backend Laravel de gestion des dépenses : VALIDÉE (`TESTED`, 18 tests `ExpenseTest` réussis, suite complète 117 tests réussis, Pint réussi).**

Vérifications manuelles recommandées avant validation :
- Tester les endpoints `/api/v1/expenses` avec Postman une fois un compte de démonstration disponible (liste, filtres, pagination, création, détails, modification, annulation motivée, contrôle des permissions).
- Valider le format définitif des références `EXP-YYYYMM-000001`.
- Valider le comportement retenu pour `notes` (alias de `description`) et `receipt_path` (lecture seule, aucun upload).

Notes Phase 8A :
- Les dépenses annulées restent consultables et sont incluses par défaut dans la liste ; le filtre `status` permet de les isoler. Aucun total multi-devises n'est calculé par l'API.
- Le champ `spent_at` est la référence canonique ; `expense_date` est accepté en entrée comme alias documentaire. Le champ `description` est le seul texte libre persisté ; `notes` est accepté comme alias d'entrée.
- Aucun endpoint `DELETE` n'est exposé : l'annulation motivée et tracée est le seul mécanisme prévu.
- `receipt_path` existe en base mais reste en lecture seule tant que la décision « simple champ ou upload » n'est pas tranchée.
- Aucun endpoint `GET /api/v1/expense-categories` ou `GET /api/v1/currencies` n'est encore exposé ; les validations utilisent les données réelles de la base, et la Phase 8B devra soit utiliser des référentiels embarqués, soit attendre l'ouverture de ces endpoints.
- La permission `expenses.view` du rôle `responsable_activites` donne actuellement accès à toutes les dépenses, alors que le SFD prévoit une portée limitée à ses événements. Le filtrage par périmètre d'événement reste une décision ouverte.

Historique Phase 7B : frontend Contributions `TESTED` (24 tests), vérifications émulateur listées ci-dessous restant à exécuter lors d'une passe dédiée :
- Parcours Phase 7B sur émulateur Android (`emulator-5554` / LDPlayer) connecté au backend Laravel local (liste, filtres, pagination, création, sélection fidèle/événement, modification, annulation motivée, `ParoisseSuccessScreen`).
- Corriger lors d'une passe dédiée les 5 tests préexistants en échec dans `test/features/events/`.

Notes Phase 7B :
- Le backend n'exposant pas encore `GET /api/v1/contribution-categories` ni `GET /api/v1/currencies`, le frontend utilise les valeurs seedées officielles (`ContributionCategory.seededDefaults` IDs 1..6, `ContributionCurrency.seededDefaults` `USD`/`CDF`) tout en préservant toute catégorie/devise retournée par l'API.
- Les montants sont conservés et validés sous forme de chaînes décimales exactes (`ContributionAmountFormatter`), sans calcul flottant ni mélange de devises.
- `ParoisseSuccessScreen` (`AppRoutes.success`) est réutilisé sans duplication pour la création, la modification et l'annulation.

Limitation connue Phase 5B : le backend supporte un filtre `group_id`, non exposé dans le panneau de filtres mobile car aucun endpoint de liste des groupes n'est encore disponible dans l'API.

Note Phase 6A : la création/modification d'un événement avec `collection_target` accepte `currency_code` ou `target_currency_id` ; aucun endpoint `GET /api/v1/currencies` ou `GET /api/v1/users` n'est encore exposé avant les phases correspondantes.

Notes Phase 7A :
- Les contributions annulées restent consultables et sont incluses par défaut dans la liste ; le filtre `status` permet de les isoler. Aucun total multi-devises n'est calculé par l'API.
- Le champ `contributed_at` est la référence canonique ; `contribution_date` est accepté en entrée comme alias documentaire.
- Aucun endpoint `DELETE` n'est exposé : l'annulation motivée et tracée est le seul mécanisme prévu.
- La permission `contributions.view` du rôle `responsable_activites` donne actuellement accès à toutes les contributions, alors que le SFD prévoit une portée limitée à ses événements. Le filtrage par périmètre d'événement reste une décision ouverte.
- Aucun endpoint `GET /api/v1/contribution-categories` ou `GET /api/v1/currencies` n'est encore exposé ; la Phase 7B devra soit utiliser des référentiels embarqués, soit attendre l'ouverture de ces endpoints.
