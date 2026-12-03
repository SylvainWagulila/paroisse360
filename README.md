# Paroisse360

Application mobile de gestion paroissiale (MVP) : registre des fidèles, événements,
contributions, dépenses, tableau de bord et rapports financiers PDF.

Le repository est un **monorepo** :

```text
paroisse360/
├── AGENTS.md                  # Règles permanentes de développement
├── IMPLEMENTATION_STATUS.md   # Registre officiel de progression
├── backend/                   # Laravel REST API
├── frontend/                  # Application Flutter Android
├── docs/                      # SFD, base de données, architecture, API, design
└── scripts/                   # Scripts de vérification
```

## Stack technique

| Composant | Version / choix |
|---|---|
| Backend | Laravel 13.44, PHP 8.4 |
| Base de données | MySQL 9.1 |
| Authentification | Laravel Sanctum (tokens Bearer) |
| Frontend | Flutter 3.50, Dart 3.14 |
| État | Riverpod 3 |
| Navigation | GoRouter 18 |
| HTTP | Dio 5 |
| Configuration | flutter_dotenv |
| Stockage du token | flutter_secure_storage |
| Graphiques | fl_chart |
| Design System | `docs/design/design_system.md` |

## Prérequis

- PHP 8.4 avec les extensions `pdo_mysql`, `mbstring`, `openssl`, `intl`, `zip`, `gd` (QR code et images) et `fileinfo` (validation MIME des photos).
- Composer 2.
- MySQL 8+ (WAMP/MAMP ou serveur local).
- Flutter 3.50+ et Android SDK.
- Git.

## Démarrage du backend

```powershell
cd backend
composer install
Copy-Item .env.example .env
php artisan key:generate
```

Créer la base MySQL de développement :

```sql
CREATE DATABASE paroisse360_dev
  CHARACTER SET utf8mb4
  COLLATE utf8mb4_unicode_ci;
```

Adapter `DB_*` dans `backend/.env` si nécessaire, puis :

```powershell
php artisan migrate
php artisan serve --host=127.0.0.1 --port=8000
```

Pour générer les cartes de membre, définir
`PAROISSE360_CARD_VERIFICATION_URL` avec une URL publique réellement accessible
depuis un téléphone (par exemple `https://api.paroisse360.cd`). Si la variable est
vide, `APP_URL` est utilisée ; la génération échoue explicitement si l'URL
configurée est `localhost` ou une adresse IP locale. Le serveur PHP doit aussi
autoriser les fichiers de 5 Mo (`upload_max_filesize`, `post_max_size`) et
disposer des extensions `gd` et `fileinfo`.

Vérification :

```text
GET http://127.0.0.1:8000/api/v1/health
```

```json
{
  "success": true,
  "message": "Paroisse360 API is running",
  "data": { "status": "ok" }
}
```

Tests backend :

```powershell
cd backend
php artisan test
vendor\bin\pint --test
```

> Les tests utilisent SQLite en mémoire (`phpunit.xml`) pour rester rapides et
> indépendants d'un serveur MySQL. Les migrations sont vérifiées avec
> `php artisan migrate --pretend`, les tests de migration, et une base MySQL
> dédiée si nécessaire, sans réinitialiser la base de développement.

## Démarrage du frontend

```powershell
cd frontend
flutter pub get
Copy-Item .env.example .env
flutter run
```

Le fichier `frontend/.env` n'est **jamais** versionné. Il contient uniquement la
configuration locale (URL API, timeouts) :

```dotenv
API_BASE_URL=http://10.0.2.2:8000/api/v1
APP_ENV=local
```

- **Émulateur Android** : `10.0.2.2` correspond au localhost de la machine hôte.
- **Appareil physique** : utiliser l'adresse IP LAN du serveur Laravel
  (par exemple `http://192.168.1.20:8000/api/v1`) et démarrer Laravel avec
  `php artisan serve --host=0.0.0.0`.
- En release, l'API doit être servie en **HTTPS**. Le trafic HTTP en clair est
  autorisé uniquement dans le manifest Android de debug.

Vérifications frontend :

```powershell
cd frontend
flutter analyze
flutter test
flutter build apk --debug
```

Vérification globale (backend + frontend) :

```powershell
powershell -ExecutionPolicy Bypass -File scripts\check.ps1
```

## Phase 4B — Authentification Flutter connectée au backend

Le frontend Flutter (`frontend/`) est connecté au backend Laravel authentifié
Phase 4A via les endpoints réels :

- `POST /api/v1/auth/login`
- `GET /api/v1/auth/me`
- `POST /api/v1/auth/logout`

Le token Bearer est stocké dans `flutter_secure_storage`, la navigation est
protégée par GoRouter (splash → vérification → login ou dashboard), le 401 global
invalide la session locale et redirige vers le login. Le splash animé de marque et
la transition vers login sont intégrés.

Vérifications : `flutter analyze`, `flutter test`, `flutter build apk --debug`,
puis validation sur émulateur Android avec backend Laravel local
(`flutter.check@paroisse360.test`).

Voir [IMPLEMENTATION_STATUS.md](IMPLEMENTATION_STATUS.md) pour le suivi détaillé.

## Configuration et secrets

- `backend/.env` et `frontend/.env` sont ignorés par Git.
- `frontend/.env` est embarqué dans l'APK : il ne doit contenir **aucun
  secret**, uniquement de la configuration publique (URL API, timeouts).
- Les fichiers `.env.example` ne contiennent aucun secret réel.
- Le token d'authentification sera stocké dans `flutter_secure_storage`,
  jamais dans `SharedPreferences`.
- CORS : `CORS_ALLOWED_ORIGINS` est configurable dans `backend/.env`. En local,
  les origines `localhost` / `127.0.0.1` (tous ports) sont acceptées. En
  production, renseigner uniquement les domaines réels.

## Réponses API

Toutes les routes sont préfixées par `/api/v1`.

Succès :

```json
{ "success": true, "message": "...", "data": {} }
```

Erreur :

```json
{
  "success": false,
  "message": "...",
  "code": "VALIDATION_ERROR",
  "errors": { "champ": ["..."] }
}
```

Les erreurs `401`, `403`, `404`, `422`, `429` et `500` sont normalisées par
`backend/app/Exceptions/ApiExceptionRenderer.php`.

## Documentation de référence

- `docs/functional/SFD.md` — spécifications fonctionnelles.
- `docs/database/database.md` — modèle de données.
- `docs/architecture/architecture.md` — architecture technique.
- `docs/api/api-contract.md` — contrat API REST.
- `docs/project/development-plan.md` — plan de développement.
- `docs/design/design_system.md` — Design System Flutter.
- `IMPLEMENTATION_STATUS.md` — état réel d'avancement.

## Périmètre actuel

Le socle technique est en place (API de santé, Sanctum préparé, thème, router,
Dio, Riverpod, stockage sécurisé). **Aucun module métier n'est encore
implémenté** : authentification, fidèles, événements, contributions, dépenses,
dashboard et rapports seront développés lors des étapes suivantes.
