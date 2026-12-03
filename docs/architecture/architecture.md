# Paroisse360 — Architecture technique

**Version :** 1.0  
**Statut :** Référence technique pour l'implémentation du MVP  
**Architecture :** Monorepo, API REST, application mobile Flutter

---

## 1. Objectif et principes

Ce document définit l'architecture technique cible de Paroisse360 et les conventions à respecter lors de son implémentation.

L'application doit rester simple à développer, comprendre, tester, présenter et maintenir dans le contexte d'un projet d'examen réalisé en équipe.

### Principes fondamentaux

- Séparation claire du backend, frontend, documentation et scripts.
- Le backend est la source de vérité pour les données, les règles métier et les permissions.
- Flutter ne contient pas de règles métier sensibles ni de calculs financiers faisant autorité.
- Les fonctionnalités communiquent avec le backend via une API REST versionnée.
- Les modules métier sont séparés et leur implémentation doit rester limitée au périmètre demandé.
- Préférer une architecture lisible et pragmatique à une abstraction excessive.
- Chaque fonctionnalité doit être testable.
- Les décisions techniques et règles métier doivent être documentées.
- Le code doit être suffisamment clair pour que chaque membre du groupe puisse expliquer sa contribution à l'examen.

## 2. Architecture générale

```mermaid
flowchart TD
    U[Utilisateur] --> APP[Application mobile Flutter]
    APP --> ROUTER[GoRouter]
    ROUTER --> UI[Pages et Widgets]
    UI --> STATE[Riverpod]
    STATE --> REPO[Repositories]
    REPO --> HTTP[Dio / API Client]
    HTTP --> API[Laravel REST API]
    API --> AUTH[Authentification / Permissions]
    API --> DOMAIN[Services et règles métier]
    DOMAIN --> ORM[Eloquent ORM]
    ORM --> DB[(MySQL)]
    API --> FILES[Stockage privé de fichiers]
```

### Composants techniques

| Composant | Technologie | Responsabilité |
|---|---|---|
| Application mobile | Flutter | Interface utilisateur |
| Langage mobile | Dart | Logique frontend |
| Gestion d'état | Riverpod | État et injection de dépendances |
| Navigation | GoRouter | Navigation et routes protégées |
| Client HTTP | Dio | Communication avec l'API |
| Backend | Laravel | API et logique métier |
| Authentification | Laravel Sanctum | Tokens Bearer |
| Base de données | MySQL | Stockage relationnel |
| ORM | Eloquent | Accès aux données |
| Permissions | Spatie Laravel Permission | Rôles et permissions |

## 3. Organisation du repository

Repository monorepo : backend et frontend dans le même dépôt Git.

```text
paroisse360/
├── AGENTS.md
├── README.md
├── .gitignore
├── .editorconfig
│
├── backend/
│   ├── app/
│   │   ├── Http/
│   │   │   ├── Controllers/Api/V1/
│   │   │   ├── Requests/
│   │   │   └── Resources/
│   │   ├── Models/
│   │   ├── Policies/
│   │   ├── Services/
│   │   └── ...
│   ├── bootstrap/
│   ├── config/
│   ├── database/
│   │   ├── migrations/
│   │   ├── seeders/
│   │   └── factories/
│   ├── routes/
│   ├── tests/
│   │   ├── Feature/
│   │   └── Unit/
│   ├── storage/
│   ├── .env.example
│   └── ...
│
├── frontend/
│   ├── lib/
│   │   ├── app/
│   │   ├── core/
│   │   ├── features/
│   │   ├── shared/
│   │   └── main.dart
│   ├── assets/
│   ├── test/
│   ├── .env.example
│   └── ...
│
├── docs/
│   ├── functional/
│   │   └── SFD.md
│   ├── database/
│   │   └── database.md
│   ├── architecture/
│   │   └── architecture.md
│   ├── api/
│   │   └── api-contract.md
│   ├── project/
│   │   └── development-plan.md
│   └── design/
│       └── design_system.md
│
└── scripts/
    ├── setup.ps1
    ├── dev.ps1
    ├── test.ps1
    ├── build-android.ps1
    └── check.ps1
```

La structure exacte pourra être ajustée lors du bootstrap, mais l'agent doit préserver les frontières backend/frontend/docs/scripts et éviter de créer des dossiers inutiles.

## 4. Architecture backend — Laravel

### 4.1 Responsabilités

Le backend est responsable de :

- Authentification et gestion des sessions/tokens.
- Vérification des rôles et permissions.
- Validation des données reçues.
- Application des règles métier.
- CRUD et cycle de vie des données.
- Génération des références.
- Agrégats statistiques et rapports.
- Génération et accès sécurisé aux fichiers PDF et justificatifs.
- Journalisation des actions sensibles.
- Réponse API cohérente et documentée.

Le frontend ne doit jamais être considéré comme un environnement de confiance.

### 4.2 Organisation des couches

#### Routes

- Déclarer les endpoints API dans `routes/api.php`.
- Préfixer les endpoints par `/api/v1`.
- Regrouper les endpoints par authentification et domaine fonctionnel.
- Utiliser les middleware pour l'authentification et les permissions.
- Éviter la logique métier dans les fichiers de routes.

#### Controllers

- Controllers REST dédiés, fins et lisibles.
- Recevoir la requête, appeler les services ou opérations métier, puis retourner une Resource.
- Ne pas accumuler calculs métier, SQL complexe ou règles d'accès dans les controllers.
- Ne pas créer un controller générique surchargé pour tous les modules.

#### Form Requests

- Validation des entrées dans des Form Requests.
- Messages de validation utiles.
- Vérification des règles relationnelles et des contraintes métier.
- Ne pas faire confiance aux IDs, statuts, auteurs ou permissions fournis par le client.

#### Services

Utiliser des services applicatifs lorsque l'opération contient une logique métier, plusieurs étapes, des transactions ou des règles réutilisées.

Exemples :

- `ContributionService`
- `ExpenseService`
- `MemberService`
- `FinancialReportService`

Éviter de créer un service pour une simple opération CRUD sans logique particulière. Les services ne doivent pas devenir des classes fourre-tout.

#### Models / Eloquent

- Modèles Eloquent représentant les entités.
- Relations définies clairement.
- Casts pour dates, booléens, statuts et JSON.
- Scopes utiles pour les listes et statuts.
- Éviter les accès DB dispersés et les requêtes N+1.
- Les relations et règles de suppression suivent `database.md`.

#### Policies et permissions

- Utiliser les permissions documentées dans `database.md`.
- Policies ou middleware pour autoriser les opérations.
- Vérifier côté backend à chaque endpoint protégé.
- Le frontend peut masquer les actions interdites, sans remplacer les contrôles API.
- Réponse `403 Forbidden` pour un utilisateur authentifié sans droit.

#### API Resources

- Utiliser Laravel Resources pour contrôler les champs exposés.
- Ne pas exposer les champs internes, mots de passe, secrets, tokens ou données non nécessaires.
- Les relations imbriquées sont explicites et limitées.
- Éviter de renvoyer les modèles bruts partout.

#### Transactions et journalisation

- Utiliser les transactions DB lorsque plusieurs écritures doivent réussir ou échouer ensemble.
- Journaliser les actions financières sensibles selon `database.md`.
- Annulations financières : motif, auteur, date, statut et journal dans une opération cohérente.
- Ne pas supprimer physiquement les transactions depuis les opérations métier.

#### Agrégations et statistiques

- Les indicateurs du tableau de bord sont calculés côté backend dans `DashboardService`, en lecture seule.
- Les agrégats financiers utilisent le SQL (`COUNT`, `SUM`, `GROUP BY`) et excluent le statut `cancelled`.
- Les montants sont additionnés avec une arithmétique décimale exacte (`brick/math`) et ne sont jamais convertis entre devises.
- Les réponses financières sont structurées par devise ; aucun total global multi-devises n'est produit.
- Les périodes sont exprimées en UTC, avec des bornes incluses et une période de comparaison équivalente précédente.
- Les sections sont filtrées selon les permissions de consultation (`members.view`, `events.view`, `contributions.view`, `expenses.view`).
- Les listes récentes et les événements à venir réutilisent les API Resources existantes et chargent leurs relations pour éviter les requêtes N+1.

### 4.3 API REST

- Base : `/api/v1`.
- Ressources REST cohérentes.
- JSON pour les requêtes et réponses.
- Pagination serveur pour les collections.
- Filtres, recherche et tri documentés.
- Validation backend.
- Codes HTTP appropriés.
- Réponse d'erreur uniforme.
- Pas d'exposition d'exception ou de stack trace en production.
- Contrat documenté dans `docs/api/api-contract.md`.

Convention indicative :

```text
GET    /api/v1/members
POST   /api/v1/members
GET    /api/v1/members/{id}
PUT    /api/v1/members/{id}
PATCH  /api/v1/members/{id}/archive

GET    /api/v1/events
POST   /api/v1/events
GET    /api/v1/events/{id}
PUT    /api/v1/events/{id}
PATCH  /api/v1/events/{id}/cancel

GET    /api/v1/contributions
POST   /api/v1/contributions
GET    /api/v1/contributions/{id}
PUT    /api/v1/contributions/{id}
POST   /api/v1/contributions/{id}/cancel

GET    /api/v1/expenses
POST   /api/v1/expenses
GET    /api/v1/expenses/{id}
PUT    /api/v1/expenses/{id}
POST   /api/v1/expenses/{id}/cancel

GET    /api/v1/dashboard/summary
GET    /api/v1/dashboard/charts
GET    /api/v1/dashboard/recent-activities
GET    /api/v1/dashboard/upcoming-events
GET    /api/v1/reports/financial
GET    /api/v1/reports/financial/pdf
```

Les routes exactes doivent être définies et validées dans le contrat API. Cet exemple ne constitue pas un contrat exhaustif.

## 5. Authentification et sécurité

### 5.1 Authentification mobile

- Laravel Sanctum avec tokens Bearer.
- Le frontend envoie `Authorization: Bearer <token>` aux endpoints protégés.
- Le token est conservé dans un stockage sécurisé mobile (Flutter Secure Storage ou package équivalent approuvé).
- Ne pas stocker le token dans SharedPreferences ou un stockage non sécurisé.
- Logout : invalider le token côté backend et supprimer la donnée locale.
- Au lancement, vérifier la session via un endpoint de profil/authentification (`/auth/me` ou équivalent) selon le contrat API.
- Les erreurs `401` doivent déclencher une gestion cohérente de la session et ne pas produire de boucle de navigation.
- Les comptes désactivés ne doivent plus accéder à l'API.

### 5.2 Protection

- HTTPS obligatoire pour tout environnement distant.
- Validation côté serveur.
- Permissions sur chaque endpoint.
- Limitation de débit sur les endpoints sensibles si approprié.
- Secrets uniquement dans `.env`, jamais committés.
- `.env.example` contient uniquement des placeholders.
- Tokens, mots de passe et secrets exclus des logs.
- Fichiers justificatifs stockés en privé, servis via endpoint autorisé ou URL temporaire.
- Ne pas exposer les détails internes des erreurs en production.
- Protéger les opérations administratives et financières.
- Appliquer les règles de confidentialité et minimiser les données personnelles.

### 5.3 Gestion des rôles

Les rôles MVP sont définis dans le SFD et les permissions dans `database.md`.

Les comptes de démonstration ne doivent pas utiliser de mots de passe de production. Les identifiants de démonstration sont documentés uniquement pour les environnements de développement.

## 6. Architecture frontend — Flutter

### 6.1 Responsabilités

Le frontend mobile est responsable de :

- Présenter les interfaces.
- Navigation et accès aux écrans.
- Validation UX initiale des formulaires (la validation serveur reste obligatoire).
- Collecte des entrées utilisateur.
- Appels API et interprétation des réponses.
- Gestion d'état, chargement, erreurs et données.
- Affichage des permissions et états accessibles.
- Prévisualisation et partage des rapports/fichiers.
- Gestion des interactions adaptées au mobile.

Le frontend ne doit pas inventer de données de production ni remplacer l'API par des mocks dans les fonctionnalités intégrées.

### 6.2 Architecture de dossiers

Organisation par fonctionnalité (feature-first), avec séparation des responsabilités au sein de chaque module.

```text
frontend/lib/
├── app/
│   ├── app.dart
│   ├── router/
│   │   ├── app_router.dart
│   │   └── route_guards.dart
│   └── providers/
│
├── core/
│   ├── config/
│   ├── constants/
│   ├── errors/
│   ├── network/
│   │   ├── dio_client.dart
│   │   ├── interceptors/
│   │   └── api_exception.dart
│   ├── storage/
│   ├── utils/
│   └── theme/
│
├── shared/
│   ├── widgets/
│   ├── models/
│   └── ...
│
├── features/
│   ├── auth/
│   │   ├── data/
│   │   │   ├── datasources/
│   │   │   ├── models/
│   │   │   └── repositories/
│   │   ├── presentation/
│   │   │   ├── pages/
│   │   │   ├── widgets/
│   │   │   └── providers/
│   │   └── ...
│   ├── dashboard/
│   ├── members/
│   ├── events/
│   ├── contributions/
│   ├── expenses/
│   └── reports/
│
└── main.dart
```

L'agent peut ajuster la structure selon la taille des fonctionnalités. Ne pas imposer une couche `domain` ou un pattern complexe à chaque feature si elle n'apporte pas de valeur. L'architecture doit rester cohérente entre les modules.

### 6.3 Pattern frontend par feature

Pour les fonctionnalités connectées, privilégier une séparation :

1. **Presentation** : pages/widgets, formulaires et état visuel.
2. **Providers / State** : Riverpod, états de chargement/erreur/données et orchestration.
3. **Repository** : accès aux données et coordination.
4. **Data source / API** : appels Dio, sérialisation et endpoints.
5. **Models** : DTO/domain models simples, parsing et validation de forme.

Les widgets ne doivent pas appeler directement Dio ni effectuer des requêtes HTTP dans leur méthode `build`. Les repositories/services ne doivent pas contenir du code UI.

### 6.4 Riverpod

Utiliser Riverpod pour :

- Injection de dépendances.
- État de session/authentification.
- État de listes, détails et formulaires lorsqu'approprié.
- Appels API et état async.
- Filtres et pagination d'écran.
- Réutilisation d'état entre widgets.

Conventions :

- Providers explicites et nommés clairement.
- Éviter de centraliser tout l'état dans un seul provider global.
- Éviter l'état local duplicatif si l'état Riverpod existe déjà.
- Utiliser les patterns async de Riverpod de manière cohérente.
- Ne pas introduire plusieurs gestionnaires d'état.

### 6.5 Navigation — GoRouter

- Routes déclarées dans un router central ou une structure modulaire cohérente.
- Navigation nommée ou path-based cohérente.
- Routes protégées selon l'état de session.
- Redirection login si utilisateur non authentifié.
- Navigation vers une destination autorisée après login.
- Éviter les décisions de navigation dispersées dans les widgets.
- Les permissions backend restent l'autorité; les guards UI améliorent uniquement l'expérience.

### 6.6 Dio et réseau

Configurer un client Dio central :

- Base URL configurable par environnement.
- Timeout raisonnables.
- Headers JSON.
- Interceptor pour Bearer token.
- Interceptor de gestion des erreurs si utile.
- Logging réseau uniquement en développement et sans secrets.
- Gestion des erreurs réseau, timeout, `401`, `403`, `422`, `404`, `5xx`.
- Parsing de réponse centralisé et cohérent.
- Pas de client HTTP ad hoc par widget.

La base URL ne doit pas être codée en dur dans les modules. Utiliser une configuration d'environnement et fournir un `.env.example` sans secrets.

## 7. Design System — référence obligatoire

Un document `design_system.md` existe déjà et constitue la source de référence UI/UX.

L'agent frontend doit :

1. Lire intégralement `design_system.md` avant de commencer l'UI.
2. Respecter palette, typographie, espacements, composants, formes, iconographie, règles responsive et patterns UX documentés.
3. Réutiliser les composants communs du design system.
4. Centraliser les tokens/styles au lieu de multiplier les valeurs arbitraires.
5. Ne pas redéfinir une identité visuelle concurrente.
6. Ne pas inventer un style différent pour chaque feature.
7. Si le document ne définit pas une règle nécessaire, proposer une extension cohérente et la signaler au rapport de tâche.
8. Construire les écrans avec des états loading, empty, error et success.
9. Favoriser l'accessibilité, les contrastes, les tailles tactiles et les retours d'action.

Emplacement recommandé dans le repository :

`docs/design/design_system.md`

Si le fichier est conservé ailleurs, l'emplacement exact devra être renseigné dans `AGENTS.md` et `README.md`.

## 8. Modules et frontières

Les modules fonctionnels MVP :

- Authentification et utilisateurs.
- Fidèles.
- Événements.
- Contributions.
- Dépenses.
- Dashboard.
- Rapports PDF.

Chaque module doit posséder ses propres éléments de présentation, providers, repositories, datasources et modèles si nécessaire.

### Règle d'isolation des tâches agent

Lorsqu'une tâche concerne un module :

- L'agent peut modifier le module demandé et les éléments transversaux strictement nécessaires.
- Il ne doit pas refactorer ou modifier les autres modules sans demande.
- Il doit annoncer les fichiers transversaux modifiés et expliquer pourquoi.
- Les migrations partagées doivent être réfléchies, documentées et vérifiées.
- Ne pas modifier les données/mockups d'un module hors périmètre.
- Ne pas créer de mocks de production lorsque le module doit être connecté à l'API.
- Un module ne doit pas contourner l'API pour accéder directement à la base de données.

## 9. Communication API et conventions de réponse

Le contrat exact est défini dans `docs/api/api-contract.md`, mais les conventions à appliquer sont :

- JSON.
- UTF-8.
- Noms de champs stables et cohérents.
- Pagination serveur pour les listes.
- Filtres explicitement documentés.
- Réponses de validation `422` structurées.
- `401` : non authentifié/session invalide.
- `403` : permission insuffisante.
- `404` : ressource introuvable.
- `409` : conflit métier si nécessaire.
- `5xx` : erreur serveur générique côté client.
- Le frontend doit afficher des messages compréhensibles et ne pas afficher de stack trace ou de détails techniques internes.

Éviter de modifier le format de réponse de l'API sans mettre à jour le contrat et les clients.

## 10. Gestion des états UX

Les écrans connectés doivent prévoir les états pertinents :

- Loading / chargement.
- Success / données disponibles.
- Empty / aucune donnée.
- Error / erreur réseau ou serveur.
- Validation / champs invalides.
- Permission denied / accès refusé.
- Action en cours / empêcher la double soumission.
- Confirmation pour opérations sensibles.
- Refresh / actualisation lorsque pertinent.

Les formulaires doivent préserver les entrées si une erreur réseau ou de validation survient lorsque cela est raisonnable. Les listes doivent utiliser pagination et filtres serveur pour éviter de charger des volumes inutiles.

## 11. Gestion des fichiers et PDF

- Les fichiers privés sont stockés dans le backend, pas dans des dossiers publics accessibles sans contrôle.
- Les téléchargements nécessitent une autorisation ou un lien temporaire.
- Le rapport financier est généré à partir des données serveur et des paramètres autorisés.
- Le frontend peut ouvrir, prévisualiser et partager le PDF via les mécanismes mobiles.
- Les permissions de génération/téléchargement doivent être vérifiées par le backend.
- Les PDF doivent afficher les devises séparément et respecter la période demandée.
- Ne pas intégrer de génération PDF côté client si cela nécessite de reproduire des calculs financiers sensibles ou si le backend fournit déjà le document.
- Les photos des fidèles sont stockées sur le disque privé Laravel `local` (`storage/app/private/members/photos/`), avec un nom aléatoire et un chemin relatif en base (`members.photo_path`). Elles ne sont jamais servies comme fichiers publics : l'accès passe par un endpoint authentifié protégé par `members.view`.
- Les uploads de photos sont validés côté serveur (MIME réel, contenu image, formats JPEG/PNG/WebP, taille maximale 5 Mo). Le remplacement et la suppression nettoient les anciens fichiers après succès de la mise à jour en base.
- Le serveur PHP doit autoriser au moins 5 Mo par fichier (`upload_max_filesize`) et une taille POST suffisante (`post_max_size`, par exemple 8 Mo). L'environnement local WAMP actuel est limité à 2 Mo : cette limite doit être relevée pour tester de vrais fichiers supérieurs à 2 Mo. La validation applicative reste fixée à 5 Mo.
- La carte de membre est rendue en mémoire avec Dompdf. Le QR code de vérification est généré localement avec `endroid/qr-code` et incorporé en PNG ; aucun service externe n'est appelé. Le QR code encode uniquement une URL publique signée, sans données personnelles. L'extension PHP `gd` est requise pour produire le QR code et manipuler les images.
- L'URL de vérification publique est construite à partir de `PAROISSE360_CARD_VERIFICATION_URL` (repli `APP_URL`) et signée avec `APP_KEY`. Elle doit être publique et ne jamais contenir `localhost` ou une adresse IP locale. La rotation de `APP_KEY` invalide les anciennes cartes ; `APP_PREVIOUS_KEYS` permet une transition contrôlée.

## 12. Environnements

Prévoir au minimum :

### Développement local

- Laravel local (WAMP ou environnement PHP/MySQL compatible).
- Flutter sur Windows.
- Émulateur Android ou appareil Android disponible.
- Base MySQL de développement.
- Données de démonstration seedées.
- URL API adaptée au mode de test; ne pas utiliser `localhost` depuis un émulateur sans vérifier la configuration réseau.

### Démonstration / staging

- Backend hébergé sur un environnement accessible en HTTPS.
- Base dédiée, secrets non committés.
- Données de démonstration, pas de données personnelles réelles.
- Flutter configuré vers l'URL staging via configuration de build.

### Production (si envisagée)

- HTTPS.
- Secrets sécurisés.
- Backups et politique de restauration.
- Monitoring et logging minimal.
- Comptes et données réels protégés.
- Configuration de production distincte de staging.

Les URLs et secrets ne doivent pas être inscrits en dur dans le code.

## 13. Tests et qualité

### Backend

- Tests feature API : authentification, permissions, CRUD, validation, pagination, annulation.
- Tests unitaires pour logique métier lorsque pertinent.
- Tests de rapports et agrégats par devise.
- Vérifier migrations et seeders sur une base propre.
- Vérifier que les transactions annulées ne comptent pas dans les totaux.

### Frontend

- Tests de widgets pour composants/formulaires importants.
- Tests unitaires de parsing, validation ou logique non-UI.
- Tests des providers/repositories lorsque raisonnable.
- Vérifier `flutter analyze`.
- Vérifier compilation/build Android.
- Tester états loading/error/empty et permissions UI.

### Compte rendu obligatoire de l'agent

Avant de déclarer un module terminé, l'agent doit rapporter :

- Fichiers modifiés/créés.
- Fonctionnalités implémentées.
- Tests exécutés et résultats.
- Commandes de validation.
- Limites, problèmes ou décisions à confirmer.
- Confirmation que le périmètre non demandé n'a pas été modifié.

Ne pas déclarer un test réussi s'il n'a pas réellement été exécuté.

## 14. Git et travail d'équipe

- Travail sur branches de feature.
- Commits descriptifs et ciblés.
- Ne pas committer `.env`, secrets, clés ou données personnelles.
- Ne pas committer de fichiers générés lourds sans justification.
- Les migrations et documents évoluent avec les fonctionnalités.
- Éviter les commits mélangeant plusieurs modules indépendants.
- Avant modification, vérifier `git status` et préserver le travail local existant.
- Ne pas écraser ou réinitialiser les changements de l'équipe sans accord.

Conventions de branche proposées :

```text
feat/authentication
feat/members
feat/events
feat/contributions
feat/expenses
feat/dashboard
feat/financial-report
fix/<short-description>
docs/<short-description>
```

Convention de commit proposée : `feat:`, `fix:`, `docs:`, `refactor:`, `test:`, `chore:`.

## 15. Règles de travail pour l'agent de développement

L'agent doit :

1. Lire `AGENTS.md` et les documents de référence pertinents avant de coder.
2. Lire le SFD et database design pour toute fonctionnalité métier.
3. Lire architecture et API contract pour toute intégration.
4. Lire `design_system.md` avant tout travail frontend/UI.
5. Vérifier l'état Git avant de modifier des fichiers.
6. Identifier le périmètre demandé et les critères de réussite.
7. Poser une question uniquement si une ambiguïté bloque ou risque de produire un choix important incorrect; sinon suivre la documentation et signaler les hypothèses.
8. Implémenter le changement le plus ciblé possible.
9. Ajouter ou modifier les tests pertinents.
10. Exécuter les validations disponibles.
11. Vérifier le diff et les fichiers touchés.
12. Fournir un compte rendu concis, factuel et reproductible.

L'agent ne doit pas :

- Inventer des règles métier non documentées.
- Élargir le périmètre.
- Refactorer massivement sans demande.
- Supprimer des fichiers ou données existantes sans autorisation.
- Déclarer la tâche terminée sans validation.
- Introduire des dépendances inutiles.
- Remplacer des choix de stack approuvés.
- Ignorer le design system.
- Créer des mocks dans une fonctionnalité intégrée, sauf demande explicite.

## 16. Décisions à maintenir documentées

Les décisions ouvertes (nom officiel, devise, login, groupes, permissions détaillées, références, timezone, etc.) restent dans SFD/database/API contract ou un journal de décisions.

Si une décision technique importante change :

- Mettre à jour le document concerné.
- Expliquer la raison.
- Vérifier l'impact sur frontend/backend et modules existants.
- Ne pas laisser la documentation contredire l'implémentation.

## 17. Critères de validation de l'architecture

- Backend Laravel et frontend Flutter clairement séparés.
- Flutter consomme exclusivement l'API pour les données métier.
- API versionnée et documentée.
- Authentification mobile par Sanctum/Bearer et stockage sécurisé du token.
- Permissions vérifiées côté backend.
- Architecture frontend feature-first avec responsabilités séparées.
- Riverpod, GoRouter et Dio utilisés de façon cohérente.
- Design system existant référencé et respecté.
- Gestion uniforme des erreurs, loading, empty et success.
- Transactions financières et rapports calculés côté serveur.
- Tests et validation requis pour chaque module.
- Monorepo simple et compréhensible pour les membres du groupe.
- Agent respectant les limites de tâche et rapportant ses changements.

---

**Document suivant :** `docs/api/api-contract.md` — endpoints, formats JSON, pagination, filtres, erreurs, authentification et payloads des modules MVP.
