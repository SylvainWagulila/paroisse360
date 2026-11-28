# IMPLEMENTATION_STATUS.md — Paroisse360

**Dernière mise à jour :** 28 novembre 2026
**Version du suivi :** 1.0
**Branche de travail :** `feature/project-foundation`

---

## 1. État global

| Élément | Statut |
|---|---|
| Phase actuelle | Phase 0/1 — Initialisation du repository et socle technique |
| État global du MVP | `IN_PROGRESS` |
| Backend Laravel | Socle `TESTED`, modules métier `NOT_STARTED` |
| Frontend Flutter | Socle `TESTED`, modules métier `NOT_STARTED` |
| Intégration API réelle | `NOT_STARTED` (hors route de santé) |
| Modules métier | `NOT_STARTED` |
| Livraison Android | APK debug généré, exécution appareil `BLOCKED` |

Le socle technique est opérationnel. Aucun module métier du MVP n'a été
développé à cette étape, conformément au périmètre demandé.

---

## 2. Backend — Laravel

| Élément | Statut | Détails |
|---|---|---|
| Initialisation Laravel | `TESTED` | Laravel 13.44.1, PHP 8.4.0, Composer 2.9.5 |
| Configuration `.env` / `.env.example` | `TESTED` | MySQL `paroisse360_dev`, locale `fr`, timezone UTC |
| Connexion MySQL | `TESTED` | `php artisan migrate:fresh` exécuté avec succès sur MySQL 9.1 |
| Préfixe API `/api/v1` | `TESTED` | Configuré via `apiPrefix` dans `bootstrap/app.php` |
| Route de santé | `TESTED` | `GET /api/v1/health` → 200, payload conforme |
| Réponses JSON standardisées | `TESTED` | `App\Support\ApiResponse` |
| Gestion centralisée des erreurs | `TESTED` | `App\Exceptions\ApiExceptionRenderer` (401/403/404/422/429/5xx) |
| CORS | `TESTED` | Origine `localhost:3000` autorisée, origine externe refusée |
| Laravel Sanctum | `TESTED` | v4.5.0, tokens Bearer, `HasApiTokens` sur `User` |
| Routes protégées (fondations) | `IMPLEMENTED` | Groupe `auth:sanctum` prêt, aucun endpoint métier |
| Authentification (login/logout/me) | `NOT_STARTED` | Phase 3 |
| Rôles et permissions Spatie | `NOT_STARTED` | À installer en Phase 2/3 |
| Migrations métier | `NOT_STARTED` | Phase 2 |
| Seeders / factories de démonstration | `NOT_STARTED` | Phase 2 |
| Tests backend | `TESTED` | 8 tests, 16 assertions |
| Style backend (Pint) | `TESTED` | `vendor\bin\pint --test` |

### Routes disponibles

```text
GET /api/v1/health   (public, throttle 60/min)
```

### Packages backend ajoutés

- `laravel/sanctum` v4.5.0 (via `php artisan install:api`).

---

## 3. Frontend — Flutter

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
| Dépendances PDF / partage | `NOT_STARTED` | Reportées à la Phase 9 |

### Dépendances frontend installées

- `material_ui` (Material 3 officiel Flutter 3.50)
- `flutter_riverpod`
- `go_router`
- `dio`
- `flutter_dotenv`
- `flutter_secure_storage`
- `google_fonts`
- `fl_chart`

Les packages PDF et partage de fichiers ne sont pas installés : leur utilité et
leur compatibilité seront validées lors de la Phase 9.

---

## 4. Modules métier

| Module | Backend | Frontend | Intégration | Tests |
|---|---|---|---|---|
| Authentification / utilisateurs | `NOT_STARTED` | `NOT_STARTED` | `NOT_STARTED` | `NOT_STARTED` |
| Fidèles | `NOT_STARTED` | `NOT_STARTED` | `NOT_STARTED` | `NOT_STARTED` |
| Événements | `NOT_STARTED` | `NOT_STARTED` | `NOT_STARTED` | `NOT_STARTED` |
| Contributions | `NOT_STARTED` | `NOT_STARTED` | `NOT_STARTED` | `NOT_STARTED` |
| Dépenses | `NOT_STARTED` | `NOT_STARTED` | `NOT_STARTED` | `NOT_STARTED` |
| Dashboard / statistiques | `NOT_STARTED` | `NOT_STARTED` | `NOT_STARTED` | `NOT_STARTED` |
| Rapports financiers PDF | `NOT_STARTED` | `NOT_STARTED` | `NOT_STARTED` | `NOT_STARTED` |

---

## 5. Tests et vérifications exécutés

| Commande | Résultat |
|---|---|
| `php artisan migrate:fresh --force` | Réussi sur MySQL `paroisse360_dev` |
| `php artisan test` | 8 tests, 16 assertions, tous réussis |
| `vendor\bin\pint --test` | Réussi |
| `GET /api/v1/health` (HTTP réel) | 200, payload conforme |
| `GET /api/v1/missing` (HTTP réel) | 404, payload d'erreur normalisé |
| CORS `Origin: http://localhost:3000` | Header `Access-Control-Allow-Origin` présent |
| CORS `Origin: https://evil.example` | Aucun header CORS |
| `flutter pub get` | Réussi |
| `flutter analyze` | Aucun problème |
| `flutter test` | 5 tests réussis |
| `flutter build apk --debug` | APK généré (environ 172 Mo) |
| `powershell -File scripts/check.ps1` | Toutes les vérifications réussies |

---

## 6. Blocages

1. **Service MySQL Windows** : `wampmysqld64` ne peut pas être démarré sans
   élévation (`Access is denied`). Pour la vérification, le serveur a été lancé
   manuellement avec `mysqld.exe` sur le port 3306. Aucun impact sur le code.
2. **Exécution Android** : aucun appareil connecté ni émulateur AVD. Les
   `cmdline-tools` Android et l'acceptation des licences sont manquants.
   Le build APK debug réussit néanmoins.
3. **Xdebug** : le `php.ini` charge un DLL Xdebug vers un chemin `E:/wamp64`
   inexistant (PHP réel : `C:\wamp64`). Avertissement non bloquant, mais bruyant
   dans les commandes PHP.
4. **Spatie Laravel Permission** : non installé à cette étape pour rester dans
   le périmètre du socle. À intégrer avec les rôles/permissions en Phase 2/3.
5. **Dépendance MySQL au démarrage** : `CACHE_STORE=database` et le middleware
   `throttle:60,1` de `/api/v1/health` déclenchent une requête sur la table
   `cache`. Si MySQL est arrêté, la route renvoie `500`
   (`SQLSTATE[HY000] [2002] Connection refused`). Démarrer MySQL avant
   `php artisan serve`, ou basculer `CACHE_STORE=file` (décision à valider).

---

## 7. Décisions en attente

Conformément aux documents de référence, les décisions suivantes ne doivent pas
être inventées :

- Nom officiel de la paroisse et identité visuelle définitive.
- Mode de connexion : email, nom d'utilisateur ou les deux.
- Devises réellement activées (USD/CDF proposées).
- Fuseau horaire officiel de la paroisse.
- Champs définitifs du fidèle.
- Groupes/mouvements : retenus ou non, un ou plusieurs par membre.
- Matrice exacte des permissions par rôle.
- Formats définitifs des références (`MEM-…`, `CON-…`, `EXP-…`).
- Catégories définitives de contributions et dépenses.
- Niveau de détail du rapport PDF.
- Justificatif de dépense : simple champ ou upload au MVP.
- URL d'hébergement de l'API de démonstration.

---

## 8. Prochaine étape recommandée

**Phase 2 — Modèle de données et sécurité**, puis **Phase 3 — Authentification** :

1. Installer `spatie/laravel-permission`.
2. Créer les migrations dans l'ordre documenté (`currencies`,
   `parish_settings`, `members`, `events`, catégories, `contributions`,
   `expenses`, `activity_logs`).
3. Créer les modèles Eloquent, relations, casts et index.
4. Créer les rôles, permissions, catégories et devises via seeders idempotents.
5. Créer les factories et données de démonstration.
6. Implémenter ensuite les endpoints d'authentification (`/auth/login`,
   `/auth/logout`, `/auth/me`) avec Sanctum et les tests associés.

Aucun module métier ne doit être déclaré terminé avant ses tests, son
intégration réelle et sa validation fonctionnelle.
