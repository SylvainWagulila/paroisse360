# Paroisse360 — Backend Laravel

API REST du MVP Paroisse360 (Laravel 13, PHP 8.4, MySQL, Sanctum).

## Démarrage

```powershell
composer install
Copy-Item .env.example .env
php artisan key:generate
php artisan migrate
php artisan serve --host=127.0.0.1 --port=8000
```

Créer au préalable la base MySQL `paroisse360_dev` (UTF-8 / utf8mb4).

## Vérifications

```powershell
php artisan test
vendor\bin\pint --test
```

La route de santé est disponible sur `GET /api/v1/health`.

Voir le [README principal](../README.md) pour l'installation complète, les
conventions API et les variables d'environnement.
