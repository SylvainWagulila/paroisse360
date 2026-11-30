# IMPLEMENTATION_STATUS.md — Paroisse360

**Dernière mise à jour :** 30 novembre 2026
**Version du suivi :** 1.2
**Branche de travail :** `feature/project-foundation`

---

## 1. État global

| Élément | Statut |
|---|---|
| Phase actuelle | Phase 4 — Authentification et autorisation backend (Phase 4A) |
| État global du MVP | `IN_PROGRESS` |
| Backend Laravel | Socle `TESTED`, fondations de données `TESTED`, authentification `TESTED`, modules métier `NOT_STARTED` |
| Frontend Flutter | Socle `TESTED`, modules métier `NOT_STARTED` |
| Intégration API réelle | `NOT_STARTED` (hors route de santé et endpoints auth) |
| Modules métier | `NOT_STARTED` (schéma et modèles préparés) |
| Livraison Android | APK debug généré, exécution appareil `BLOCKED` |

La Phase 4A a livré le cycle complet d'authentification et d'autorisation backend :
`POST /api/v1/auth/login`, `POST /api/v1/auth/logout` et `GET /api/v1/auth/me` avec
Laravel Sanctum, vérification du compte actif et middleware de permissions. Aucun
module métier CRUD n'a été développé.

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
| Tests backend | `TESTED` | 47 tests, 291 assertions, tous réussis (Phase 3 + Phase 4A) |
| Style backend (Pint) | `TESTED` | `vendor\bin\pint --test` réussi |
| Authentification (login/logout/me) | `TESTED` | Phase 4A — Sanctum Bearer, rate limit 5/min, compte actif, tokens révocables |
| Policies / middleware de permissions | `TESTED` | Middleware Spatie `permission` + `EnsureUserIsActive` validés par tests |
| CRUD métier | `NOT_STARTED` | Hors périmètre de la Phase 4A |

### Routes disponibles

```text
GET  /api/v1/health         (public, throttle 60/min)
POST /api/v1/auth/login     (public, throttle 5/min) → 200 / 401 / 403 / 422 / 429
POST /api/v1/auth/logout    (auth:sanctum + compte actif, throttle 60/min) → 200 / 401
GET  /api/v1/auth/me        (auth:sanctum + compte actif, throttle 60/min) → 200 / 401 / 403
```

### Packages backend ajoutés

- `laravel/sanctum` v4.5.0.
- `spatie/laravel-permission` v8.5.1 (Phase 3).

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
| Architecture feature-first | `IMPLEMENTED` | `app/`, `core/`, `shared/` ; modules dans `features/` à venir |
| Design System (thème) | `TESTED` | Couleurs, typographie Plus Jakarta Sans, espacements, rayons, thème Material 3 |
| Navigation GoRouter | `IMPLEMENTED` | Route initiale `/` ; guards auth à venir |
| Configuration Dio | `IMPLEMENTED` | Base URL, timeouts, headers JSON, intercepteur Bearer, logs sûrs |
| Gestion centralisée des erreurs réseau | `TESTED` | `ApiException` + tests 401/422/réseau |
| Riverpod | `IMPLEMENTED` | `ProviderScope`, providers stockage token et Dio |
| Stockage sécurisé du token | `IMPLEMENTED` | `flutter_secure_storage` ; pas encore utilisé par un login |
| Configuration d'environnement | `IMPLEMENTED` | `flutter_dotenv`, `.env.example`, fallback Android Emulator |
| Page d'entrée technique | `TESTED` | `FoundationPage`, test widget |
| `flutter analyze` | `TESTED` | Aucun problème |
| Tests Flutter | `TESTED` | 5 tests réussis |
| Build APK debug | `TESTED` | `build\app\outputs\flutter-apk\app-debug.apk` |
| Exécution sur appareil/émulateur | `BLOCKED` | Aucun appareil connecté, aucun AVD, `cmdline-tools` manquant |
| Écrans métier | `NOT_STARTED` | Aucun écran métier développé |
| Intégration API métier | `NOT_STARTED` | Aucune connexion aux endpoints métier |

### Dépendances frontend installées

- `material_ui` (Material 3 officiel Flutter 3.50)
- `flutter_riverpod`
- `go_router`
- `dio`
- `flutter_dotenv`
- `flutter_secure_storage`
- `google_fonts`
- `fl_chart`

Les packages PDF et partage de fichiers restent reportés à la phase des rapports.

---

## 4. Modules métier

Les fondations de données sont prêtes, mais aucun module métier n'est
fonctionnel de bout en bout.

| Module | Fondations DB | Backend API | Frontend | Intégration | Tests métier |
|---|---|---|---|---|---|
| Authentification / utilisateurs | `TESTED` | `TESTED` | `NOT_STARTED` | `NOT_STARTED` | `TESTED` |
| Fidèles | `TESTED` | `NOT_STARTED` | `NOT_STARTED` | `NOT_STARTED` | `NOT_STARTED` |
| Événements | `TESTED` | `NOT_STARTED` | `NOT_STARTED` | `NOT_STARTED` | `NOT_STARTED` |
| Contributions | `TESTED` | `NOT_STARTED` | `NOT_STARTED` | `NOT_STARTED` | `NOT_STARTED` |
| Dépenses | `TESTED` | `NOT_STARTED` | `NOT_STARTED` | `NOT_STARTED` | `NOT_STARTED` |
| Dashboard / statistiques | `NOT_STARTED` | `NOT_STARTED` | `NOT_STARTED` | `NOT_STARTED` | `NOT_STARTED` |
| Rapports financiers PDF | `NOT_STARTED` | `NOT_STARTED` | `NOT_STARTED` | `NOT_STARTED` | `NOT_STARTED` |

`TESTED` sur les fondations DB signifie : migrations, contraintes, relations,
seeders et factories vérifiés par tests. Cela ne vaut pas validation du module
métier complet.

---

## 5. Tests et vérifications exécutés

| Commande | Résultat |
|---|---|
| `php artisan migrate --force` (`paroisse360_dev`) | 13 migrations exécutées avec succès |
| `php artisan migrate:status` | 17 migrations au statut `Ran` |
| `php artisan db:seed --force` (deux exécutions) | Succès, aucun doublon |
| Reconstruction + rollback + reconstruction sur base MySQL dédiée | Succès, base de vérification supprimée ensuite |
| `php artisan test` | 47 tests, 291 assertions, tous réussis |
| `vendor\bin\pint --test` | Réussi |
| `GET /api/v1/health` | 200, payload conforme |
| Rate limiting (`/api/v1/health`) | 60 requêtes autorisées puis `429` ; cache fichier vérifié |
| Rate limiting login (`/api/v1/auth/login`) | 5 tentatives par minute puis `429` (vérifié par tests) |
| `GET /api/v1/auth/me` (token valide) | 200, payload utilisateur conforme |
| `GET /api/v1/auth/me` (token absent/invalide) | 401, code `UNAUTHENTICATED` |
| Logout token revocation | Token courant révoqué, token secondaire conservé |
| Tests authentification/auth (Phase 4A) | Login valide/récupération token, identifiants invalides, compte inactif, validation, rate limit, logout/révocation, me, autorisation, compte inactif protégé |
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
2. **Exécution Android** : aucun appareil connecté ni émulateur AVD. Les
   `cmdline-tools` Android et l'acceptation des licences sont manquants.
   Le build APK debug réussit néanmoins.
3. **Xdebug** : le `php.ini` charge un DLL Xdebug vers un chemin `E:/wamp64`
   inexistant (PHP réel : `C:\wamp64`). Avertissement non bloquant, mais bruyant.
4. **Décisions métier ouvertes** : matrice exacte des permissions, groupes de
   fidèles, format des références et champs définitifs des fidèles restent à
   valider. Les fondations sont prévues pour être ajustées sans refonte.
5. **Génération des références** : les colonnes sont uniques, mais la génération
   atomique de `member_number`, `CON-…` et `EXP-…` sera implémentée avec les
   services métier des phases suivantes.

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
- Formats définitifs des références (`MEM-…`, `CON-…`, `EXP-…`).
- Catégories définitives de contributions et dépenses.
- Niveau de détail du rapport PDF.
- Justificatif de dépense : simple champ ou upload au MVP.
- URL d'hébergement de l'API de démonstration.
- Politique de mot de passe des comptes de démonstration.

---

## 8. Prochaine étape recommandée

**Phase 4A — Authentification et autorisation backend : TERMINÉE.**

Les étapes 1 à 3 ci-dessous sont en grande partie réalisées ; les étapes 4 et 5
concernent la gestion des utilisateurs prévue par le contrat API et sont reportées
à une phase ultérieure.

1. ~~Implémenter `POST /api/v1/auth/login`, `POST /api/v1/auth/logout` et `GET /api/v1/auth/me` avec Sanctum.~~ ✅
2. ~~Vérifier l'état `is_active` du compte à chaque requête protégée.~~ ✅
3. ~~Appliquer les permissions serveur via middleware et policies.~~ ✅ (middleware de base livré)
4. Implémenter la gestion des utilisateurs et des rôles prévue par le contrat API.
5. Ajouter les Form Requests et API Resources correspondants. ✅ (login / me)

6. Écrire les tests d'authentification, de permissions et de comptes désactivés. ✅

Ensuite viendra le module suivant dans l'ordre du plan : fidèles, événements,
contributions, dépenses, dashboard, rapports PDF, puis intégration Flutter.

Aucun module métier ne doit être déclaré terminé avant ses tests, son intégration
réelle et sa validation fonctionnelle.
