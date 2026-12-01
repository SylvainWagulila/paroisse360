# Postman — Contributions Paroisse360 (Phase 7A)

Ce dossier contient une collection Postman prête à l'emploi pour tester le module
Contributions du backend Laravel.

## 1. Fichiers

- `Paroisse360-Contributions.postman_collection.json` : collection de requêtes.
- `Paroisse360-Contributions.postman_environment.json` : environnement local.

## 2. Prérequis

1. MySQL de développement démarré.
2. Base `paroisse360_dev` migrée et seedée (référentiels déjà présents).
3. Backend lancé :

```powershell
cd backend
php artisan serve
```

L'API est alors disponible sur `http://127.0.0.1:8000/api/v1`.

## 3. Créer les comptes et données de démonstration

Le projet contient déjà `DemoDataSeeder`, qui crée :

- 4 comptes : admin, trésorier, secrétaire, responsable d'activités ;
- 12 fidèles dont 1 archivé ;
- 1 événement ;
- 10 contributions (dont 1 anonyme et 1 annulée) ;
- des dépenses de démonstration.

Commande recommandée (PowerShell, depuis `backend/`) :

```powershell
$env:DEMO_SEED_PASSWORD="VOTRE_MOT_DE_PASSE_LOCAL"
php artisan db:seed --class=DemoDataSeeder --force
Remove-Item Env:DEMO_SEED_PASSWORD
```

Remplacez `VOTRE_MOT_DE_PASSE_LOCAL` par un mot de passe local de votre choix
(par exemple un mot de passe local robuste), puis reportez la même valeur dans
la variable Postman `password`.

Comptes créés :

| Rôle | Email | Mot de passe |
|---|---|---|
| Admin | `demo.admin@paroisse360.test` | valeur de `DEMO_SEED_PASSWORD` |
| Trésorier | `demo.tresorier@paroisse360.test` | valeur de `DEMO_SEED_PASSWORD` |
| Secrétaire | `demo.secretaire@paroisse360.test` | valeur de `DEMO_SEED_PASSWORD` |
| Responsable activités | `demo.activites@paroisse360.test` | valeur de `DEMO_SEED_PASSWORD` |

> Les comptes de démonstration sont locaux. Ne pas committer de mot de passe réel.
> Le fichier d'environnement Postman contient `password = CHANGE_ME` : remplacez-le
> par le mot de passe utilisé ci-dessus.

Si le seeder a déjà été exécuté auparavant avec un autre mot de passe, les comptes
existants ne sont pas modifiés. Dans ce cas, utiliser le mot de passe d'origine ou
recréer les comptes de démonstration avec un administrateur.

## 4. État actuel de la base avant seeding

Relevé en lecture seule sur `paroisse360_dev` :

| Donnée | Valeur |
|---|---|
| Utilisateur existant | `realcheck@paroisse360.test` (`admin_paroisse`, mot de passe inconnu) |
| Devises | `1` = USD, `2` = CDF |
| Catégories | `1` Dîme, `2` Offrande ordinaire, `3` Offrande spéciale, `4` Don, `5` Contribution événement, `6` Autre |
| Fidèles | `1` = MEM-000001 archivé, `2` = MEM-000002 actif |
| Événements | `1` = annulé, `2` = planifié |
| Contributions | `0` |

La collection découvre automatiquement un fidèle actif et un événement planifié.
Après seeding, les identifiants existants restent valides et de nouvelles données
sont ajoutées.

## 5. Importer dans Postman

1. Ouvrir Postman.
2. `Import` → sélectionner les deux fichiers JSON.
3. Sélectionner l'environnement **Paroisse360 - Contributions local**.
4. Remplacer la valeur de `password` par le mot de passe de démonstration.
5. Lancer la collection avec le **Collection Runner**, dans l'ordre.

Variables principales :

| Variable | Valeur par défaut | Rôle |
|---|---|---|
| `baseUrl` | `http://127.0.0.1:8000/api/v1` | URL de l'API |
| `email` | `demo.tresorier@paroisse360.test` | Compte principal |
| `password` | `CHANGE_ME` | À renseigner |
| `memberId` | `2` | Fidèle actif |
| `eventId` | `2` | Événement planifié |
| `contributionId` | vide | Renseigné par la création standard |
| `contributionId2` | vide | Renseigné par la création anonyme |
| `reference` / `reference2` | vides | Références générées |

## 6. Scénarios couverts

### Authentification
- Login trésorier, secrétaire, responsable d'activités.
- Récupération de `/auth/me`.

### Préparation
- Recherche d'un fidèle actif et d'un événement planifié.

### Parcours nominal
- Création d'une contribution standard en USD avec fidèle et événement.
- Création d'une contribution anonyme en CDF.
- Liste paginée.
- Liste filtrée : recherche par référence, catégorie, fidèle, événement, mode,
  période, devise, statut et tri.
- Détails.
- Modification (montant, catégorie, mode, note).
- Annulation motivée d'une contribution.

### Validation
- Champs obligatoires manquants.
- Montant nul, négatif, à 3 décimales.
- Catégorie, devise, fidèle ou événement inexistant.
- Champs système interdits (`reference`, `status`, `recorded_by`).
- Devises incohérentes.
- Événement annulé.

### Conflits et introuvables
- Détail `404`.
- Modification d'une contribution annulée `409`.
- Double annulation `409`.

### Sécurité
- Requête sans token `401`.
- Secrétaire `403` sur la liste et la création.
- Responsable d'activités `200` en lecture, `403` en création.

## 7. Exemples de requêtes manuelles

### Login

```http
POST http://127.0.0.1:8000/api/v1/auth/login
Content-Type: application/json

{
  "email": "demo.tresorier@paroisse360.test",
  "password": "VOTRE_MOT_DE_PASSE_LOCAL"
}
```

Récupérer `data.token` et l'envoyer ensuite :

```http
Authorization: Bearer {token}
```

### Création standard

```http
POST /api/v1/contributions
Content-Type: application/json

{
  "member_id": 2,
  "category_id": 1,
  "event_id": 2,
  "amount": "50.00",
  "currency_code": "USD",
  "contribution_date": "2026-12-01",
  "payment_method": "cash",
  "notes": "Contribution créée depuis Postman"
}
```

### Création anonyme

```http
POST /api/v1/contributions
Content-Type: application/json

{
  "category_id": 2,
  "amount": "250000.00",
  "currency_code": "CDF",
  "contribution_date": "2026-12-02",
  "payment_method": "mobile_money",
  "notes": "Contribution anonyme Postman"
}
```

### Liste filtrable

```http
GET /api/v1/contributions?search=CON-&category_id=1&member_id=2&event_id=2&payment_method=cash&start_date=2026-12-01&end_date=2026-12-31&currency_code=USD&status=active&sort_by=contributed_at&sort_order=desc&per_page=15
```

### Modification

```http
PUT /api/v1/contributions/{id}
Content-Type: application/json

{
  "amount": "75.50",
  "category_id": 4,
  "payment_method": "bank_transfer",
  "notes": "Contribution corrigée depuis Postman"
}
```

### Annulation

```http
POST /api/v1/contributions/{id}/cancel
Content-Type: application/json

{
  "reason": "Test d'annulation depuis Postman"
}
```

## 8. Résultats attendus

| Cas | Code HTTP |
|---|---|
| Création valide | `201` |
| Liste / détails / modification / annulation | `200` |
| Données invalides | `422` |
| Token absent ou invalide | `401` |
| Permission insuffisante | `403` |
| Ressource inexistante | `404` |
| Contribution déjà annulée | `409` |

## 9. Remarques

- Les contributions annulées restent consultables et sont incluses par défaut dans
  la liste ; `status=cancelled` permet de les isoler.
- Le champ exposé est `contributed_at` ; `contribution_date` est accepté en entrée
  comme alias.
- Aucun endpoint `DELETE` n'existe : l'annulation est le seul mécanisme prévu.
- Les montants ne sont jamais convertis entre devises.
- Le login est limité à 5 tentatives par minute. La collection effectue 3 logins
  (trésorier, secrétaire, responsable) : espacer deux exécutions rapprochées ou
  réutiliser les tokens déjà stockés.
- Le test « événement annulé » suppose que l'événement `id=1` est annulé, ce qui
  correspond à l'état actuel de `paroisse360_dev`. À adapter si votre base diffère.
