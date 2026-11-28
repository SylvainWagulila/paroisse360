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

## Structure

- `lib/app/` — application, router et providers globaux.
- `lib/core/` — configuration, réseau, stockage, thème, erreurs.
- `lib/features/` — modules métier feature-first.
- `lib/shared/` — widgets et modèles partagés.

Le Design System de référence se trouve dans
[`docs/design/design_system.md`](../docs/design/design_system.md).
