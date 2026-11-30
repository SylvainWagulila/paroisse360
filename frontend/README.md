# Paroisse360 — Frontend Flutter

Application mobile Android du MVP Paroisse360.

## Démarrage

```powershell
flutter pub get
Copy-Item .env.example .env
flutter run
```

Voir le [README principal](../README.md) pour la configuration de l'API, les
adresses de l'émulateur et les commandes de vérification.

## Authentification (Phase 4B)

Le frontend est connecté au backend Laravel réel :

- `POST /api/v1/auth/login` — connexion, token Bearer stocké dans
  `flutter_secure_storage`, écran de login.
- `GET /api/v1/auth/me` — vérification de session au démarrage et affichage
  du dashboard provisoire (profil, rôles, permissions, statut du compte, logout).
- `POST /api/v1/auth/logout` — révocation et purge locale de la session.

Flux :

1. Splash animé de marque (`/splash`).
2. Vérification de session au démarrage (`/auth/me`) ou redirection vers `/login`.
3. Dashboard provisoire après une session valide.

Un `401` sur une requête authentifiée déclenche l'invalidation locale de la
session et la redirection vers le login (`SessionExpiryNotifier`).

## Structure

- `lib/app/` — application, router et providers globaux.
- `lib/core/` — configuration, réseau, stockage, thème, erreurs.
- `lib/features/` — modules métier feature-first.
- `lib/shared/` — widgets et modèles partagés.

Le Design System de référence se trouve dans
[`docs/design/design_system.md`](../docs/design/design_system.md).

## Commandes de vérification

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
