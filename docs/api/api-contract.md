# Paroisse360 — Contrat API REST

**Fichier :** `docs/api/api-contract.md`  
**Version :** 1.0  
**Statut :** Référence technique pour l’implémentation  
**Backend :** Laravel REST API  
**Frontend :** Flutter

---

## 1. Objectif

Ce document définit le contrat de communication entre l’application Flutter Paroisse360 et son backend Laravel.

Il précise :
- Les conventions générales de l’API.
- Les formats des requêtes et réponses JSON.
- Les mécanismes d’authentification.
- Les endpoints disponibles.
- Les paramètres de recherche, filtrage et pagination.
- Les règles de validation.
- Les permissions nécessaires.
- Les formats des rapports financiers PDF.

Le backend et le frontend doivent respecter ce contrat afin de garantir une intégration cohérente.

## 2. Conventions générales

### 2.1 URL de base

Toutes les routes doivent utiliser le préfixe :

```text
/api/v1
```

Exemple :

```text
http://localhost:8000/api/v1/members
```

En production, l’URL de base sera configurée dans l’environnement Flutter.

### 2.2 Format des échanges

L'API utilise exclusivement JSON pour les échanges de données, sauf pour les fichiers PDF.

Headers standards :

```http
Accept: application/json
Content-Type: application/json
```

Pour les routes protégées :

```http
Authorization: Bearer {token}
```

Les réponses JSON doivent utiliser UTF-8.

### 2.3 Convention de nommage

- Routes : pluriel, en anglais et en minuscules.
- Champs JSON : `snake_case`.
- Identifiants : numériques.
- Dates : format ISO 8601.
- Montants : valeurs décimales représentées sous forme de chaînes.
- Codes de devise : ISO 4217, par exemple `USD` et `CDF`.

Exemple :

```json
{
  "id": 12,
  "first_name": "Jean",
  "last_name": "Mugabo",
  "created_at": "2026-11-28T10:30:00Z"
}
```

### 2.4 Gestion des dates

Les dates envoyées et reçues par l'API doivent être au format ISO 8601.

Exemple :

```text
2026-11-28T10:30:00Z
```

Pour les champs représentant uniquement une date :

```text
2026-11-28
```

Le backend doit gérer les dates de manière cohérente en UTC pour les timestamps. L'affichage dans Flutter doit tenir compte du fuseau horaire local.

Le fuseau horaire officiel de la paroisse reste à confirmer.

---

## 3. Structure standard des réponses

Toutes les réponses doivent respecter une structure cohérente.

### 3.1 Réponse de succès

```json
{
  "success": true,
  "message": "Opération effectuée avec succès.",
  "data": {
    "id": 1
  }
}
```

Le champ `data` contient la ressource ou le résultat de l'opération.

### 3.2 Réponse avec collection paginée

```json
{
  "success": true,
  "message": "Liste récupérée avec succès.",
  "data": [
    {
      "id": 1,
      "first_name": "Jean",
      "last_name": "Mugabo"
    }
  ],
  "meta": {
    "current_page": 1,
    "per_page": 15,
    "total": 120,
    "last_page": 8
  }
}
```

Les collections doivent être paginées côté backend.

### 3.3 Réponse d'erreur

```json
{
  "success": false,
  "message": "Les données fournies sont invalides.",
  "code": "VALIDATION_ERROR",
  "errors": {
    "email": [
      "L'adresse email est invalide."
    ]
  }
}
```

Le champ `errors` peut être absent lorsqu'il n'y a pas d'erreurs de validation détaillées.

### 3.4 Codes HTTP

| Code | Utilisation |
|---|---|
| 200 | Requête réussie |
| 201 | Ressource créée |
| 204 | Opération réussie sans contenu |
| 400 | Requête incorrecte |
| 401 | Utilisateur non authentifié |
| 403 | Permission insuffisante |
| 404 | Ressource introuvable |
| 409 | Conflit de données |
| 422 | Erreur de validation |
| 429 | Trop de requêtes |
| 500 | Erreur interne du serveur |

Le backend ne doit jamais exposer les traces d'erreurs, informations sensibles ou détails internes en production.

---

## 4. Authentification et gestion des utilisateurs

### 4.1 Mécanisme d'authentification

L'application utilise Laravel Sanctum avec des tokens Bearer pour l'authentification mobile.

Après une connexion réussie, le backend retourne un token. Flutter doit le conserver dans un stockage sécurisé, par exemple `flutter_secure_storage`.

Toutes les routes protégées doivent vérifier le token et l'état actif du compte.

### 4.2 Connexion

**POST** `/auth/login`

Requête :

```json
{
  "email": "admin@paroisse.com",
  "password": "password"
}
```

Réponse :

```json
{
  "success": true,
  "message": "Connexion réussie.",
  "data": {
    "token": "1|example_token",
    "token_type": "Bearer",
    "user": {
      "id": 1,
      "name": "Administrateur",
      "email": "admin@paroisse.com",
      "is_active": true,
      "roles": [
        "admin"
      ],
      "permissions": [
        "members.view",
        "members.create",
        "members.update",
        "members.archive"
      ]
    }
  }
}
```

Règles :
- Les identifiants doivent être vérifiés côté backend.
- Un compte désactivé ne peut pas se connecter.
- Les mots de passe ne doivent jamais être retournés.
- Le token doit être généré après authentification réussie.

Le mode de connexion définitif (email ou nom d'utilisateur) reste à confirmer.

Codes de retour :

| Situation | HTTP | Code |
|---|---|---|
| Connexion réussie | 200 | - |
| Identifiants incorrects | 401 | `INVALID_CREDENTIALS` |
| Compte désactivé | 403 | `ACCOUNT_INACTIVE` |
| Validation échouée | 422 | `VALIDATION_ERROR` |
| Trop de tentatives | 429 | `TOO_MANY_REQUESTS` |

Limitation de tentatives : maximum de 5 tentatives de connexion par minute par adresse IP.

### 4.3 Déconnexion

**POST** `/auth/logout`

Header :

```http
Authorization: Bearer {token}
```

Réponse :

```json
{
  "success": true,
  "message": "Déconnexion réussie."
}
```

Le backend doit révoquer le token courant.

Codes de retour :

| Situation | HTTP | Code |
|---|---|---|
| Déconnexion réussie | 200 | - |
| Token manquant ou invalide | 401 | `UNAUTHENTICATED` |

### 4.4 Utilisateur connecté

**GET** `/auth/me`

Réponse :

```json
{
  "success": true,
  "data": {
    "id": 1,
    "name": "Administrateur",
    "email": "admin@paroisse.com",
    "is_active": true,
    "roles": [
      "admin"
    ],
    "permissions": [
      "members.view",
      "members.create",
      "members.update",
      "members.archive"
    ]
  }
}
```

Codes de retour :

| Situation | HTTP | Code |
|---|---|---|
| Utilisateur authentifié | 200 | - |
| Token manquant, invalide ou révoqué | 401 | `UNAUTHENTICATED` |
| Compte désactivé | 403 | `ACCOUNT_INACTIVE` |

Les rôles et permissions retournés sont ceux effectivement attribués au compte via Spatie Laravel Permission.

### 4.5 Modification du profil

**PUT** `/auth/profile`

Requête :

```json
{
  "name": "Jean Administrateur",
  "email": "admin@paroisse.com"
}
```

La réponse retourne les informations actualisées de l'utilisateur.

### 4.6 Modification du mot de passe

**PUT** `/auth/password`

Requête :

```json
{
  "current_password": "old_password",
  "password": "new_password",
  "password_confirmation": "new_password"
}
```

Le backend vérifie le mot de passe actuel avant toute modification.

### 4.7 Gestion des utilisateurs

Ces routes sont réservées aux comptes autorisés et nécessitent, en plus d'un
token Sanctum valide, un compte actif et la permission indiquée.

| Méthode | Endpoint | Permission | Description |
|---|---|---|---|
| GET | `/users` | `users.view` | Liste paginée des utilisateurs |
| POST | `/users` | `users.create` | Créer un utilisateur |
| GET | `/users/roles` | `users.manage_roles` | Catalogue des rôles et affectations autorisées |
| GET | `/users/{id}` | `users.view` | Détails d'un utilisateur |
| PUT | `/users/{id}` | `users.update` | Modifier les informations d'un utilisateur |
| PUT | `/users/{id}/roles` | `users.manage_roles` | Remplacer les rôles d'un utilisateur |
| PATCH | `/users/{id}/status` | `users.deactivate` | Activer ou désactiver un compte |

Toutes les réponses utilisateur utilisent le format suivant. Le mot de passe et
son hash ne sont jamais exposés :

```json
{
  "id": 12,
  "name": "Trésorier Paroissial",
  "username": "tresorier",
  "email": "tresorier@paroisse.com",
  "phone": "+243990000000",
  "is_active": true,
  "last_login_at": "2026-12-02T08:15:00+00:00",
  "roles": ["tresorier"],
  "permissions": ["contributions.view", "expenses.view"],
  "created_at": "2026-12-01T10:00:00+00:00",
  "updated_at": "2026-12-02T08:15:00+00:00"
}
```

#### 4.7.1 Liste des utilisateurs

**GET** `/users` (Permission : `users.view`)

Paramètres disponibles :

| Paramètre | Description |
|---|---|
| `search` | Recherche sur `name`, `username`, `email` ou `phone` |
| `role` | Filtrer par nom de rôle existant |
| `is_active` | `true` / `false` pour filtrer sur l'état d'activation |
| `page` | Numéro de page |
| `per_page` | Nombre de résultats par page (max 100, défaut 15) |
| `sort_by` | `name`, `username`, `email`, `is_active`, `last_login_at`, `created_at` |
| `sort_order` | `asc` ou `desc` |

La réponse utilise la structure paginée standard (`data` + `meta`).
Codes : `200`, `401`, `403`, `422`.

#### 4.7.2 Détails d'un utilisateur

**GET** `/users/{id}` (Permission : `users.view`)

Codes : `200`, `401`, `403`, `404`.

#### 4.7.3 Création d'un utilisateur

**POST** `/users` (Permission : `users.create`)

```json
{
  "name": "Nouveau Trésorier",
  "username": "nouveau.tresorier",
  "email": "nouveau.tresorier@paroisse.com",
  "phone": "+243990000000",
  "password": "temporary_password",
  "is_active": true,
  "roles": ["tresorier"]
}
```

Règles :

- `name` requis, 150 caractères maximum.
- `email` requis, valide et unique. Le mode de connexion actuellement implémenté
  est l'email ; un compte sans email ne pourrait pas se connecter.
- `username` facultatif, unique s'il est fourni.
- `phone` facultatif.
- `password` requis, 8 caractères minimum, haché avec les mécanismes Laravel.
- `roles` requis, au moins un rôle existant.
- L'acteur ne peut attribuer que des rôles dont toutes les permissions sont
  déjà comprises dans les siennes.

Codes : `201`, `401`, `403` (`ROLE_NOT_ASSIGNABLE`), `422`.
L'action est journalisée dans `activity_logs` (`user.created`).

#### 4.7.4 Modification d'un utilisateur

**PUT** `/users/{id}` (Permission : `users.update`)

Champs acceptés : `name`, `username`, `email`, `phone`, `password`. Tous sont
facultatifs ; l'unicité de `username` et `email` exclut le compte courant.
Les rôles et le statut d'activation ne sont pas modifiables par cet endpoint.

Codes : `200`, `401`, `403`, `404`, `422`.
Les modifications sont journalisées (`user.updated`). Le mot de passe n'est
jamais journalisé ; seul un indicateur `password_changed` est conservé.

#### 4.7.5 Attribution des rôles

**PUT** `/users/{id}/roles` (Permission : `users.manage_roles`)

```json
{
  "roles": ["tresorier", "responsable_activites"]
}
```

Règles :

- Les rôles fournis remplacent intégralement les rôles existants.
- Chaque rôle doit exister (`422` sinon).
- Un acteur ne peut pas modifier ses propres rôles (`403`,
  `SELF_ROLE_CHANGE_FORBIDDEN`).
- Un acteur ne peut attribuer qu'un rôle dont les permissions sont incluses
  dans les siennes (`403`, `ROLE_NOT_ASSIGNABLE`). Cette règle empêche toute
  élévation de privilèges.
- Le dernier administrateur actif ne peut pas perdre le rôle
  `admin_paroisse` (`409`, `LAST_ADMIN_PROTECTED`).

Codes : `200`, `401`, `403`, `404`, `409`, `422`.
L'action est journalisée (`user.roles_updated`).

#### 4.7.6 Activation et désactivation

**PATCH** `/users/{id}/status` (Permission : `users.deactivate`)

```json
{
  "is_active": false
}
```

La désactivation conserve le compte et son historique, mais révoque tous ses
tokens Sanctum. Le dernier administrateur actif ne peut pas être désactivé
(`409`, `LAST_ADMIN_PROTECTED`).

Codes : `200`, `401`, `403`, `404`, `409`, `422`.
L'action est journalisée (`user.activated` ou `user.deactivated`).

#### 4.7.7 Catalogue des rôles

**GET** `/users/roles` (Permission : `users.manage_roles`)

Retourne les rôles existants avec leurs permissions et un indicateur
`assignable` indiquant si l'acteur peut les attribuer :

```json
{
  "success": true,
  "message": "Rôles disponibles récupérés avec succès.",
  "data": [
    {
      "name": "tresorier",
      "permissions": ["contributions.view", "expenses.view"],
      "assignable": true
    }
  ]
}
```

Aucune création ou modification de rôle ou de permission n'est exposée par
cette phase.

---

## 5. Gestion des fidèles

### 5.1 Liste des fidèles

**GET** `/members` (Permission : `members.view`)

Paramètres disponibles :

| Paramètre | Description |
|---|---|
| `search` | Recherche par numéro de membre, nom, postnom, prénom, téléphone ou email |
| `status` | `active` (par défaut) ou `archived` |
| `gender` | Filtrer par sexe (`male` ou `female`) |
| `group_id` | Filtrer par groupe, si cette relation est retenue |
| `page` | Numéro de page |
| `per_page` | Nombre de résultats par page (max 100, défaut 15) |
| `sort_by` | Champ de tri autorisé (`last_name`, `first_name`, `member_number`, `registration_date`, `created_at`) |
| `sort_order` | `asc` ou `desc` |

Exemple :

```text
GET /members?search=Jean&status=active&page=1&per_page=15
```

### 5.2 Création d'un fidèle

**POST** `/members` (Permission : `members.create`)

Requête :

```json
{
  "first_name": "Jean",
  "last_name": "Mugabo",
  "post_name": "Kambale",
  "phone": "+243900000000",
  "email": "jean@example.com",
  "gender": "male",
  "birth_date": "2000-05-12",
  "address": "Goma",
  "registration_date": "2026-11-28",
  "notes": "Nouveau membre"
}
```

Les champs optionnels peuvent être omis ou envoyés à `null`. `last_name` et `first_name` sont obligatoires.

Le backend génère automatiquement le numéro de membre (`member_number`, format proposé `MEM-000001`).

### 5.3 Détails d'un fidèle

**GET** `/members/{id}` (Permission : `members.view`)

Retourne les informations détaillées du fidèle.

### 5.4 Modification d'un fidèle

**PUT** `/members/{id}` (Permission : `members.update`)

Requête :

```json
{
  "first_name": "Jean",
  "last_name": "Mugabo",
  "phone": "+243900000001",
  "address": "Goma, RDC",
  "notes": "Informations actualisées"
}
```

`member_number`, `status`, `archived_at` et `archived_by` ne sont pas modifiables via cet endpoint.

### 5.5 Archivage d'un fidèle

**POST** `/members/{id}/archive` (Permission : `members.archive`)

Requête :

```json
{
  "reason": "Départ de la paroisse"
}
```

L'archivage ne supprime pas physiquement le fidèle. Retourne `409 Conflict` si le fidèle est déjà archivé.

### 5.6 Réactivation d'un fidèle

**POST** `/members/{id}/restore` (Permission : `members.restore`)

Permet de réactiver un fidèle précédemment archivé, sous réserve des permissions. Retourne `409 Conflict` si le fidèle n'est pas archivé.

### 5.7 Carte d'identification PDF d'un membre (fonctionnalité bonus)

> Fonctionnalité bonus demandée explicitement par le propriétaire du projet. Elle ne
> fait pas partie du MVP initial du SFD, qui classait la carte de membre hors
> périmètre. Les autres modules métier ne sont pas modifiés.

**GET** `/members/{id}/card/pdf` (Permission : `members.view`)

Authentification : `Authorization: Bearer {token}`. Compte actif requis.

Génère la carte d'identification PDF d'un membre existant. Aucun paramètre
n'est attendu. Le membre est identifié par son identifiant technique (`id`) ;
un identifiant inexistant retourne `404`.

Réponse en cas de succès : flux binaire PDF au format carte bancaire
(85,6 × 54 mm, une seule page).

```http
Content-Type: application/pdf
Content-Disposition: attachment; filename="carte-membre_MEM-000123.pdf"
Content-Length: 18216
Cache-Control: no-store, no-cache, must-revalidate, private
X-Content-Type-Options: nosniff
```

Le nom du fichier suit le format :

```text
carte-membre_{member_number}.pdf
```

Le numéro de membre est assaini avant d'être placé dans le nom du fichier ; si
le membre n'a pas de numéro exploitable, l'identifiant technique est utilisé.

#### 5.7.1 Contenu de la carte

La carte n'affiche que les informations réellement disponibles :

- Nom de la paroisse issu de `parish_settings`, avec le logo paroissial
  uniquement si `logo_path` pointe vers un fichier local lisible et autorisé.
- Nom complet du membre (`last_name`, `post_name`, `first_name`).
- Numéro de membre (`member_number`, format `MEM-000001`).
- Statut du membre (`Actif` ou `Archivé`) sous forme de badge explicite.
- Date d'inscription (`registration_date`) si elle est renseignée.
- Adresse, téléphone et email de la paroisse lorsqu'ils sont renseignés.
- Photo privée du membre lorsque `members.photo_path` pointe vers un fichier
  local autorisé. En l'absence de photo, le monogramme calculé à partir des
  initiales est conservé.
- QR code de vérification et mention « Scanner pour vérifier ».

La photo et le QR code sont incorporés directement au PDF. Le format carte
bancaire (85,6 × 54 mm, une seule page) et le contenu minimal sont conservés.
Aucune donnée personnelle supplémentaire (téléphone, adresse, date de naissance,
email, notes) n'est ajoutée à la carte.

#### 5.7.2 Photo du membre

La migration additive `add_photo_path_to_members_table` ajoute
`members.photo_path` (`VARCHAR(255)`, nullable). Cette colonne contient
uniquement un chemin relatif sur le disque privé `local`
(`storage/app/private`), sous `members/photos/`. Aucune donnée binaire n'est
stockée en base et les membres existants conservent `photo_path = NULL`.

Caractéristiques de l'upload :

- Champ multipart `photo`, formats JPEG, PNG et WebP uniquement.
- Type MIME et contenu réel vérifiés (`image`, `mimes`, `mimetypes`).
- Taille maximale : 5 Mo.
- Nom de fichier aléatoire (UUID) et extension déduite du MIME vérifié ; le nom
  fourni par le client n'est jamais utilisé.
- Disque privé `local` ; aucun accès public direct par simple connaissance du
  chemin.
- En cas d'échec de la mise à jour en base, le nouveau fichier est supprimé.
  Lors d'un remplacement, l'ancien fichier n'est supprimé qu'après succès du
  stockage et de la mise à jour en base.

Le serveur PHP doit être configuré avec `upload_max_filesize` et `post_max_size`
suffisants pour accepter 5 Mo (par exemple 6 Mo et 8 Mo). La limite applicative
reste 5 Mo ; une limite PHP inférieure produirait un rejet avant la validation
Laravel.

**POST** `/members/{id}/photo` (Permission : `members.update`)

Authentification : `Authorization: Bearer {token}`. Compte actif requis.
Requête `multipart/form-data` avec le champ `photo`. Retourne `200` avec le
`MemberResource` mis à jour.

```json
{
  "success": true,
  "message": "Photo du fidèle mise à jour avec succès.",
  "data": {
    "id": 12,
    "member_number": "MEM-000012",
    "has_photo": true,
    "photo_url": "/api/v1/members/12/photo"
  }
}
```

**GET** `/members/{id}/photo` (Permission : `members.view`)

Retourne le flux binaire de la photo privée. La réponse n'expose jamais le
chemin absolu du serveur.

```http
Content-Type: image/jpeg
Content-Disposition: inline; filename="photo-membre_12.jpg"
Cache-Control: private, max-age=300, must-revalidate
X-Content-Type-Options: nosniff
```

**DELETE** `/members/{id}/photo` (Permission : `members.update`)

Supprime la photo et le fichier privé associé sans supprimer le fidèle. Retourne
`200` avec le `MemberResource` mis à jour. Retourne `404` (`PHOTO_NOT_FOUND`) si
le fidèle n'a pas de photo.

Le `MemberResource` expose `has_photo` (booléen) et `photo_url` (URL relative ou
`null`). Il n'expose jamais `photo_path`. Flutter peut utiliser `photo_url` avec
le même client Dio authentifié.

#### 5.7.3 QR code et vérification publique

Chaque carte contient un QR code généré localement (aucun service externe),
sous forme de PNG en data URI, avec un niveau de correction d'erreur moyen. Le
QR code encode uniquement une URL de vérification signée.

L'URL est signée en HMAC-SHA256 avec la clé applicative (`APP_KEY`) et ne
contient que l'identifiant technique du membre. Elle ne contient ni nom, ni
téléphone, ni email, ni adresse, ni date de naissance, ni numéro de membre, ni
notes.

**GET** `/public/member-verifications/{member}?signature={signature}`

Endpoint public, sans token Sanctum, protégé par une limitation de fréquence de
30 requêtes par minute et par IP. La signature est vérifiée avant toute lecture
en base afin de ne pas révéler l'existence d'un membre avec une signature
invalide.

Réponse `200` pour une carte authentique :

```json
{
  "success": true,
  "message": "Vérification de la carte effectuée.",
  "data": {
    "card_valid": true,
    "member": {
      "full_name": "Kabasele Jean",
      "member_number": "MEM-000123",
      "parish_name": "Paroisse360",
      "status": "active",
      "status_label": "Actif"
    },
    "verification": {
      "result": "valid_active",
      "message": "Carte authentique. Membre actif."
    }
  }
}
```

Un membre archivé retourne `status: "archived"`, `status_label: "Archivé"`,
`verification.result: "valid_archived"` et le message
« Carte authentique. Membre archivé. ». Il n'est jamais présenté comme actif.

Distinction des résultats :

- Carte authentique et membre actif : `200`, `valid_active`.
- Carte authentique et membre archivé : `200`, `valid_archived`.
- Signature absente, altérée ou invalide : `403`,
  `INVALID_VERIFICATION_SIGNATURE`, sans données membre.
- Signature valide mais membre introuvable : `404`,
  `VERIFICATION_MEMBER_NOT_FOUND`, sans données membre.

La signature est permanente pour permettre l'utilisation durable d'une carte
physique. Une rotation de `APP_KEY` invalide toutes les cartes déjà imprimées ;
les anciennes clés peuvent être conservées temporairement dans
`APP_PREVIOUS_KEYS` pour valider les cartes existantes pendant une transition.
Une révocation individuelle de carte n'est pas prévue dans ce MVP ; l'archivage
du membre est reflété par la vérification publique, et une suppression directe
en base produit une réponse `404`.

L'URL publique est construite à partir de
`PAROISSE360_CARD_VERIFICATION_URL`, avec `APP_URL` comme valeur de repli. Elle
doit être une URL publique accessible depuis un téléphone, sans `localhost`, sans
adresse IP locale et sans chemin applicatif. La génération de la carte échoue
avec `500 CARD_VERIFICATION_URL_INVALID` si cette configuration est absente ou
locale. HTTPS est recommandé ; en production derrière un proxy, la configuration
des proxies de confiance doit permettre à Laravel de reconstruire le même
schéma et le même hôte que l'URL signée.

#### 5.7.4 Permissions et traçabilité

La génération de la carte réutilise `members.view`, car la carte n'expose que
des données déjà consultables avec cette permission. L'upload et la suppression
de photo nécessitent `members.update` ; la consultation de photo nécessite
`members.view`. Aucun nouveau rôle, seeder ou permission n'a été ajouté.

Les actions sont tracées dans `activity_logs` :

- `member.card.generated` : génération de la carte PDF.
- `member.photo.updated` : upload ou remplacement de photo.
- `member.photo.deleted` : suppression de photo.

Les journaux ne contiennent ni contenu binaire ni chemin absolu. Les données
personnelles ne sont pas dupliquées inutilement.

Le PDF est produit en mémoire (`dompdf/dompdf`, même moteur que le rapport
financier de la Phase 10A). Aucun fichier PDF n'est écrit sur le disque et aucun
chemin de stockage interne n'est exposé. Les ressources distantes, le PHP et le
JavaScript sont désactivés dans le moteur de rendu. Le QR code est généré
localement via `endroid/qr-code` (qui s'appuie sur `bacon/bacon-qr-code`) et
nécessite l'extension PHP GD.

#### 5.7.5 Codes d'erreur

| Cas | Statut | Code |
|---|---|---|
| Token absent ou invalide | `401` | `UNAUTHENTICATED` |
| Compte inactif | `403` | `ACCOUNT_INACTIVE` |
| Permission absente | `403` | `FORBIDDEN` |
| Membre inexistant | `404` | `NOT_FOUND` |
| Photo absente | `404` | `PHOTO_NOT_FOUND` |
| Fichier photo invalide ou trop volumineux | `422` | `VALIDATION_ERROR` |
| Type de photo non autorisé (défense en profondeur) | `422` | `UNSUPPORTED_PHOTO_TYPE` |
| Échec de stockage de la photo | `500` | `PHOTO_STORAGE_ERROR` |
| URL publique de vérification absente ou locale | `500` | `CARD_VERIFICATION_URL_INVALID` |
| Clé applicative absente | `500` | `CARD_SIGNING_KEY_MISSING` |
| Signature de vérification invalide | `403` | `INVALID_VERIFICATION_SIGNATURE` |
| Membre introuvable avec une signature valide | `404` | `VERIFICATION_MEMBER_NOT_FOUND` |
| Limitation de fréquence publique dépassée | `429` | `TOO_MANY_REQUESTS` |
| Erreur interne de génération | `500` | `SERVER_ERROR` |

Les erreurs respectent l'enveloppe JSON standard (`success: false`, `message`,
`code`, `errors`).

---

## 6. Gestion des événements

### 6.1 Liste des événements

**GET** `/events` (Permission : `events.view`)

Paramètres :

| Paramètre | Description |
|---|---|
| `search` | Recherche par titre ou lieu |
| `status` | Filtrer par statut (`planned`, `in_progress`, `finished`, `cancelled`) |
| `type` | Filtrer par type d'événement |
| `manager_id` | Filtrer par responsable (`users.id`) |
| `start_date` | Date/heure minimale sur `starts_at` (borne incluse, début de journée UTC si date seule) |
| `end_date` | Date/heure maximale sur `starts_at` (borne incluse, fin de journée UTC si date seule) |
| `page` | Numéro de page |
| `per_page` | Nombre de résultats par page (max 100, défaut 15) |
| `sort_by` | Champ de tri autorisé (`starts_at`, `ends_at`, `title`, `status`, `type`, `created_at` — défaut `starts_at`) |
| `sort_order` | `asc` ou `desc` (défaut `desc`) |

### 6.2 Création d'un événement

**POST** `/events` (Permission : `events.create`)

Requête :

```json
{
  "title": "Culte dominical",
  "description": "Culte principal de la paroisse.",
  "type": "worship",
  "starts_at": "2026-12-06T08:00:00Z",
  "ends_at": "2026-12-06T11:00:00Z",
  "location": "Église principale",
  "manager_id": 3,
  "status": "planned",
  "collection_target": "100.00",
  "currency_code": "USD"
}
```

Règles :
- `title` et `starts_at` sont obligatoires.
- `ends_at`, lorsqu'il est renseigné, doit être strictement postérieur à `starts_at`.
- `status` par défaut est `planned` ; les valeurs acceptées à la création et à la modification sont `planned`, `in_progress` et `finished`.
- `collection_target` est facultatif (montant décimal strictement positif). Lorsqu'il est renseigné, une devise active doit être fournie via `target_currency_id` ou `currency_code`.
- `manager_id`, lorsqu'il est renseigné, doit référencer un utilisateur actif.

### 6.3 Détails d'un événement

**GET** `/events/{id}` (Permission : `events.view`)

Retourne les informations détaillées de l'événement, incluant les données publiques du responsable (`manager`) et de la devise cible (`target_currency`).

### 6.4 Modification d'un événement

**PUT** `/events/{id}` (Permission : `events.update`)

Permet de modifier partiellement les champs d'un événement non annulé (`planned`, `in_progress`, `finished`). Retourne `409 Conflict` si l'événement est annulé. Le passage à `cancelled` doit utiliser `POST /events/{id}/cancel`.

### 6.5 Annulation d'un événement

**POST** `/events/{id}/cancel` (Permission : `events.cancel`)

Requête :

```json
{
  "reason": "Événement reporté."
}
```

Le champ `reason` est facultatif. L'annulation conserve l'événement et les opérations liées, et journalise l'action. Retourne `409 Conflict` si l'événement est déjà annulé.

---

## 7. Gestion des contributions

Les contributions comprennent notamment :
- Dîmes.
- Offrandes ordinaires.
- Offrandes spéciales.
- Dons.
- Contributions liées aux événements.
- Autres contributions.

Aucun paiement Mobile Money n'est exécuté par l'application. Le moyen de paiement est uniquement enregistré.

Un montant est toujours associé à une seule devise. Aucune conversion monétaire n'est effectuée par l'API, et aucun total multi-devises n'est calculé par les endpoints de contributions.

### 7.1 Liste des contributions

**GET** `/contributions` (Permission : `contributions.view`)

Paramètres :

| Paramètre | Description |
|---|---|
| `search` | Référence, numéro de membre, nom, postnom ou prénom du fidèle |
| `category_id` | Identifiant de la catégorie |
| `member_id` | Identifiant du fidèle concerné |
| `event_id` | Identifiant de l'événement associé |
| `payment_method` | `cash`, `mobile_money`, `bank_transfer` ou `other` |
| `start_date` | Date de début (incluse), comparée à `contributed_at` |
| `end_date` | Date de fin (incluse), comparée à `contributed_at` |
| `currency_code` | Code ISO de la devise, par exemple `USD` ou `CDF` |
| `status` | `active` ou `cancelled` |
| `page` | Numéro de page |
| `per_page` | Résultats par page (max 100, défaut 15) |
| `sort_by` | `contributed_at` (défaut), `amount`, `reference`, `status` ou `created_at` |
| `sort_order` | `asc` ou `desc` (défaut `desc`) |

Les contributions annulées sont incluses par défaut afin de conserver la visibilité de l'historique. Utiliser `status=cancelled` pour les isoler ou `status=active` pour ne retourner que les contributions courantes.

Réponse paginée standard : `data` contient la collection et `meta` contient `current_page`, `per_page`, `total` et `last_page`.

### 7.2 Création d'une contribution

**POST** `/contributions` (Permission : `contributions.create`)

Requête :

```json
{
  "member_id": 12,
  "category_id": 1,
  "event_id": null,
  "amount": "50.00",
  "currency_code": "USD",
  "contribution_date": "2026-11-28",
  "payment_method": "cash",
  "notes": "Contribution dominicale"
}
```

Règles de validation :

| Champ | Règle |
|---|---|
| `member_id` | Facultatif ; identifiant d'un fidèle existant ; `null` pour une contribution anonyme |
| `category_id` | Obligatoire ; catégorie existante et active |
| `event_id` | Facultatif ; événement existant et non annulé |
| `amount` | Obligatoire ; strictement positif ; au maximum 2 décimales ; valeur maximale `9999999999999.99` (`DECIMAL(15,2)`) |
| `currency_code` | Devise active, code de 3 caractères ; ou `currency_id` |
| `currency_id` | Variante acceptée à la place de `currency_code` ; si les deux sont fournis, ils doivent désigner la même devise |
| `contribution_date` | Facultatif ; date ISO 8601 ; valeur par défaut : date et heure courantes |
| `contributed_at` | Alias canonique de `contribution_date` ; si les deux sont fournis, ils doivent désigner la même date |
| `payment_method` | Obligatoire ; `cash`, `mobile_money`, `bank_transfer` ou `other` |
| `notes` | Facultatif ; 5000 caractères maximum |

Les champs `reference`, `status`, `recorded_by`, `cancelled_at`, `cancelled_by` et `cancellation_reason` sont gérés exclusivement par le backend. Toute tentative de les fournir retourne `422`.

Le backend :
- Génère une référence unique au format `CON-YYYYMM-000001`.
- Fixe `recorded_by` à partir de l'utilisateur authentifié.
- Définit le statut initial `active`.
- Vérifie l'existence et l'activité de la catégorie et de la devise.
- Enregistre la contribution dans une transaction et journalise l'action `contribution.created`.

Réponse : `201 Created` avec la contribution créée.

### 7.3 Détails d'une contribution

**GET** `/contributions/{id}` (Permission : `contributions.view`)

Retourne la contribution avec les données publiques du fidèle (`member`), de la catégorie (`category`), de l'événement (`event`), de la devise (`currency`), de l'enregistreur (`recorded_by_user`) et de l'auteur de l'annulation (`cancelled_by_user`). Aucune donnée sensible du compte utilisateur (mot de passe, email, téléphone) n'est exposée.

Exemple de ressource :

```json
{
  "id": 42,
  "reference": "CON-202611-000042",
  "member_id": 12,
  "member": {
    "id": 12,
    "member_number": "MEM-000012",
    "full_name": "Mugabo Kambale Jean",
    "status": "active"
  },
  "category_id": 1,
  "category": {
    "id": 1,
    "name": "Dîme",
    "slug": "tithe"
  },
  "event_id": null,
  "event": null,
  "currency_id": 1,
  "currency": {
    "id": 1,
    "code": "USD",
    "name": "Dollar américain",
    "symbol": "$"
  },
  "amount": "50.00",
  "contributed_at": "2026-11-28T00:00:00+00:00",
  "payment_method": "cash",
  "notes": "Contribution dominicale",
  "recorded_by": 3,
  "recorded_by_user": {
    "id": 3,
    "name": "Trésorier"
  },
  "status": "active",
  "cancelled_at": null,
  "cancelled_by": null,
  "cancelled_by_user": null,
  "cancellation_reason": null,
  "created_at": "2026-11-28T10:30:00+00:00",
  "updated_at": "2026-11-28T10:30:00+00:00"
}
```

Remarque de nommage : la base de données et l'API exposent `contributed_at`. Le champ documenté historiquement `contribution_date` reste accepté en entrée comme alias.

### 7.4 Modification d'une contribution

**PUT** `/contributions/{id}` (Permission : `contributions.update`)

Permet de modifier partiellement les champs suivants : `member_id`, `category_id`, `event_id`, `amount`, `currency_code` ou `currency_id`, `contributed_at` ou `contribution_date`, `payment_method`, `notes`.

Règles :
- Une contribution annulée ne peut pas être modifiée : retourne `409 Conflict`.
- `reference`, `status`, `recorded_by` et les champs d'annulation ne sont pas modifiables via cet endpoint : retourne `422` s'ils sont fournis.
- Le changement de statut passe exclusivement par l'endpoint d'annulation.
- Les valeurs modifiées sont validées avec les mêmes règles que la création.
- Les changements sont journalisés dans `activity_logs` avec les valeurs avant/après (`contribution.updated`).

### 7.5 Annulation d'une contribution

**POST** `/contributions/{id}/cancel` (Permission : `contributions.cancel`)

Requête :

```json
{
  "reason": "Erreur de saisie du montant."
}
```

`reason` est obligatoire (500 caractères maximum). L'annulation :
- Passe la contribution au statut `cancelled`.
- Renseigne `cancelled_at`, `cancelled_by` et `cancellation_reason`.
- Ne supprime jamais physiquement la contribution.
- Retourne `409 Conflict` si la contribution est déjà annulée.
- Journalise l'action `contribution.cancelled`.

Les contributions annulées sont exclues des futurs totaux courants et rapports, tout en restant consultables dans l'historique.

### 7.6 Suppression

Aucun endpoint `DELETE` n'est exposé. Une contribution ne doit jamais être supprimée physiquement ; l'annulation tracée est le seul mécanisme prévu par le MVP.

---

## 8. Gestion des dépenses

Les dépenses représentent les sorties de fonds de la paroisse. Chaque montant est
associé à une seule devise : aucune conversion monétaire n'est effectuée par l'API
et aucun total multi-devises n'est calculé par les endpoints de dépenses.

Le champ canonique de date est `spent_at` (colonne de la base de données). Le champ
documenté historiquement `expense_date` reste accepté en entrée comme alias.
Le champ `description` de la base est le seul champ de texte libre ; `notes` est
accepté en entrée comme alias de `description` et n'est jamais persisté séparément.

### 8.1 Liste des dépenses

**GET** `/expenses` (Permission : `expenses.view`)

Paramètres :

| Paramètre | Description |
|---|---|
| `search` | Référence, libellé, description ou titre de l'événement associé |
| `category_id` | Identifiant de la catégorie de dépense |
| `event_id` | Identifiant de l'événement associé |
| `payment_method` | `cash`, `mobile_money`, `bank_transfer` ou `other` |
| `currency_code` | Code ISO de la devise, par exemple `USD` ou `CDF` |
| `start_date` | Date de début (incluse), comparée à `spent_at` |
| `end_date` | Date de fin (incluse), comparée à `spent_at` |
| `status` | `active` ou `cancelled` |
| `page` | Numéro de page |
| `per_page` | Résultats par page (max 100, défaut 15) |
| `sort_by` | `spent_at` (défaut), `amount`, `reference`, `label`, `status` ou `created_at` |
| `sort_order` | `asc` ou `desc` (défaut `desc`) |

Les dépenses annulées sont incluses par défaut afin de conserver la visibilité de
l'historique. Utiliser `status=cancelled` pour les isoler ou `status=active` pour
ne retourner que les dépenses courantes.

Réponse paginée standard : `data` contient la collection et `meta` contient
`current_page`, `per_page`, `total` et `last_page`.

### 8.2 Création d'une dépense

**POST** `/expenses` (Permission : `expenses.create`)

Requête :

```json
{
  "label": "Achat de matériel",
  "description": "Achat de matériel pour les activités.",
  "category_id": 1,
  "event_id": null,
  "amount": "75.00",
  "currency_code": "USD",
  "expense_date": "2026-11-28",
  "payment_method": "cash",
  "notes": "Dépense validée"
}
```

Règles de validation :

| Champ | Règle |
|---|---|
| `label` | Obligatoire ; 180 caractères maximum |
| `category_id` | Obligatoire ; catégorie existante et active |
| `event_id` | Facultatif ; événement existant et non annulé |
| `amount` | Obligatoire ; strictement positif ; au maximum 2 décimales ; valeur maximale `9999999999999.99` (`DECIMAL(15,2)`) |
| `currency_code` | Devise active, code de 3 caractères ; ou `currency_id` |
| `currency_id` | Variante acceptée à la place de `currency_code` ; si les deux sont fournis, ils doivent désigner la même devise |
| `expense_date` | Obligatoire (lui ou `spent_at`) ; date ISO 8601 |
| `spent_at` | Alias canonique de `expense_date` ; si les deux sont fournis, ils doivent désigner la même date |
| `payment_method` | Obligatoire ; `cash`, `mobile_money`, `bank_transfer` ou `other` |
| `description` | Facultatif ; 5000 caractères maximum |
| `notes` | Alias de `description` ; lorsque les deux sont fournis, ils doivent être identiques |

Les champs `reference`, `status`, `recorded_by`, `cancelled_at`, `cancelled_by`,
`cancellation_reason` et `receipt_path` sont gérés exclusivement par le backend.
Toute tentative de les fournir retourne `422`. L'upload de justificatif reste une
décision MVP ouverte ; `receipt_path` est donc exposé en lecture seule et reste
`null` dans cette phase.

Le backend :

- Génère une référence unique au format `EXP-YYYYMM-000001`.
- Fixe `recorded_by` à partir de l'utilisateur authentifié.
- Définit le statut initial `active`.
- Vérifie l'existence et l'activité de la catégorie et de la devise.
- Enregistre la dépense dans une transaction et journalise l'action `expense.created`.

Réponse : `201 Created` avec la dépense créée.

### 8.3 Détails d'une dépense

**GET** `/expenses/{id}` (Permission : `expenses.view`)

Retourne la dépense avec les données publiques de la catégorie (`category`), de
l'événement (`event`), de la devise (`currency`), de l'enregistreur
(`recorded_by_user`) et de l'auteur de l'annulation (`cancelled_by_user`). Aucune
donnée sensible du compte utilisateur (mot de passe, email, téléphone) n'est exposée.

Exemple de ressource :

```json
{
  "id": 17,
  "reference": "EXP-202611-000017",
  "label": "Achat de matériel",
  "category_id": 6,
  "category": {
    "id": 6,
    "name": "Matériel",
    "slug": "equipment"
  },
  "event_id": null,
  "event": null,
  "currency_id": 1,
  "currency": {
    "id": 1,
    "code": "USD",
    "name": "Dollar américain",
    "symbol": "$"
  },
  "amount": "75.00",
  "spent_at": "2026-11-28T00:00:00+00:00",
  "payment_method": "cash",
  "description": "Achat de matériel pour les activités.",
  "receipt_path": null,
  "recorded_by": 3,
  "recorded_by_user": {
    "id": 3,
    "name": "Trésorier"
  },
  "status": "active",
  "cancelled_at": null,
  "cancelled_by": null,
  "cancelled_by_user": null,
  "cancellation_reason": null,
  "created_at": "2026-11-28T10:30:00+00:00",
  "updated_at": "2026-11-28T10:30:00+00:00"
}
```

### 8.4 Modification d'une dépense

**PUT** `/expenses/{id}` (Permission : `expenses.update`)

Permet de modifier partiellement les champs suivants : `label`, `category_id`,
`event_id`, `amount`, `currency_code` ou `currency_id`, `spent_at` ou
`expense_date`, `payment_method`, `description` ou `notes`.

Règles :

- Une dépense annulée ne peut pas être modifiée : retourne `409 Conflict`.
- `reference`, `status`, `recorded_by`, `receipt_path` et les champs d'annulation
  ne sont pas modifiables via cet endpoint : retourne `422` s'ils sont fournis.
- Le changement de statut passe exclusivement par l'endpoint d'annulation.
- Les valeurs modifiées sont validées avec les mêmes règles que la création.
- Les changements sont journalisés dans `activity_logs` avec les valeurs
  avant/après (`expense.updated`).

### 8.5 Annulation d'une dépense

**POST** `/expenses/{id}/cancel` (Permission : `expenses.cancel`)

Requête :

```json
{
  "reason": "Dépense enregistrée par erreur."
}
```

`reason` est obligatoire (500 caractères maximum). L'annulation :

- Passe la dépense au statut `cancelled`.
- Renseigne `cancelled_at`, `cancelled_by` et `cancellation_reason`.
- Ne supprime jamais physiquement la dépense.
- Retourne `409 Conflict` si la dépense est déjà annulée.
- Journalise l'action `expense.cancelled`.

Une dépense annulée ne doit plus être incluse dans les totaux financiers actifs,
tout en restant consultable dans l'historique.

### 8.6 Suppression

Aucun endpoint `DELETE` n'est exposé. Une dépense ne doit jamais être supprimée
physiquement ; l'annulation motivée et tracée est le seul mécanisme prévu par le MVP.

---

## 9. Catégories et devises

Les catégories et devises sont des données de référence utilisées par Flutter pour construire les formulaires et filtres.

### 9.1 Catégories des contributions

**GET** `/contribution-categories`

Réponse indicative :

```json
{
  "success": true,
  "data": [
    {
      "id": 1,
      "name": "Dîme",
      "slug": "tithe",
      "is_active": true
    },
    {
      "id": 2,
      "name": "Offrande",
      "slug": "offering",
      "is_active": true
    }
  ]
}
```

### 9.2 Catégories des dépenses

**GET** `/expense-categories`

Retourne les catégories disponibles.

### 9.3 Devises

**GET** `/currencies`

Réponse indicative :

```json
{
  "success": true,
  "data": [
    {
      "code": "USD",
      "name": "Dollar américain",
      "symbol": "$",
      "is_active": true
    },
    {
      "code": "CDF",
      "name": "Franc congolais",
      "symbol": "FC",
      "is_active": true
    }
  ]
}
```

Les devises définitives doivent correspondre à celles configurées dans la base de données.

---

## 10. Tableau de bord

Tous les endpoints de cette section exigent un token Bearer valide et la permission `dashboard.view`. Les données sont en lecture seule.

### 10.0 Période, devises et permissions

**Période (`summary` et `charts`)**

| Paramètre | Type | Défaut | Description |
|---|---|---|---|
| `period` | string | `current_month` | `current_month`, `previous_month`, `current_year` ou `custom`. |
| `start_date` | date | — | Obligatoire avec `period=custom`. Fournie avec `end_date`, elle implique `period=custom` si `period` est absent. |
| `end_date` | date | — | Obligatoire avec `period=custom` et postérieure ou égale à `start_date`. |

- Les bornes sont inclusives et interprétées en **UTC**.
- Une date seule (`Y-m-d`) couvre la journée entière, de `00:00:00` à `23:59:59`.
- Une période `custom` ne peut pas dépasser **366 jours**.
- La période de comparaison est la période équivalente précédente immédiate : mois précédent, année précédente, ou même durée se terminant juste avant `start_date`.
- Fournir `start_date` ou `end_date` avec une période autre que `custom` produit une erreur `422`.

**Devises**

- `currency_code` : code à 3 lettres existant (insensible à la casse).
- Sans filtre : une entrée par devise active, plus toute devise inactive ayant des transactions sur la période.
- Les montants de devises différentes ne sont **jamais** additionnés ni convertis.
- Les transactions au statut `cancelled` sont exclues des totaux, des répartitions et des graphiques.

**Permissions et accès partiel**

| Donnée | Permission requise |
|---|---|
| `members` | `members.view` |
| `events` | `events.view` |
| `finances` → contributions | `contributions.view` |
| `finances` → dépenses | `expenses.view` |
| `balance` et comparaison de solde | `contributions.view` **et** `expenses.view` |

- Les sections non autorisées sont omises de la réponse (`summary`) ou des séries (`charts`, `recent-activities`).
- `charts` et `recent-activities` retournent `403` si l'utilisateur n'a ni `contributions.view` ni `expenses.view`.
- `upcoming-events` retourne `403` sans `events.view`.

### 10.1 Statistiques générales

**GET** `/dashboard/summary`

Paramètres : `period`, `start_date`, `end_date`, `currency_code`.

Réponse :

```json
{
  "success": true,
  "message": "Résumé du tableau de bord récupéré avec succès.",
  "data": {
    "period": {
      "key": "current_month",
      "start": "2026-12-01T00:00:00+00:00",
      "end": "2026-12-31T23:59:59+00:00",
      "previous": {
        "start": "2026-11-01T00:00:00+00:00",
        "end": "2026-11-30T23:59:59+00:00"
      },
      "timezone": "UTC"
    },
    "access": {
      "members": true,
      "events": true,
      "contributions": true,
      "expenses": true
    },
    "members": {
      "total": 250,
      "active": 230,
      "archived": 20,
      "new_in_period": 6
    },
    "events": {
      "upcoming": 4,
      "in_period": 12,
      "by_status": {
        "planned": 5,
        "in_progress": 2,
        "finished": 4,
        "cancelled": 1
      }
    },
    "finances": {
      "comparison_period": {
        "start": "2026-11-01T00:00:00+00:00",
        "end": "2026-11-30T23:59:59+00:00"
      },
      "currencies": [
        {
          "currency": {
            "code": "CDF",
            "name": "Franc congolais",
            "symbol": "FC",
            "decimal_places": 2
          },
          "has_data": true,
          "previous": {
            "contributions": { "total": "400000.00", "count": 8 },
            "expenses": { "total": "120000.00", "count": 3 },
            "balance": "280000.00"
          },
          "change": {
            "contributions": "100000.00",
            "expenses": "30000.00",
            "balance": "70000.00"
          },
          "contributions": {
            "total": "500000.00",
            "count": 9,
            "by_category": [
              {
                "category_id": 1,
                "name": "Dîme",
                "slug": "tithe",
                "total": "300000.00",
                "count": 6
              }
            ]
          },
          "expenses": {
            "total": "150000.00",
            "count": 3,
            "by_category": [
              {
                "category_id": 1,
                "name": "Opérations",
                "slug": "operations",
                "total": "150000.00",
                "count": 3
              }
            ]
          },
          "balance": "350000.00"
        }
      ]
    }
  }
}
```

Définitions :

- `members.total` : tous les fidèles, tous statuts confondus.
- `members.active` / `members.archived` : répartition par statut.
- `members.new_in_period` : fidèles dont `registration_date` tombe dans la période (bornes incluses).
- `events.upcoming` : événements non annulés dont `starts_at >= now`, indépendamment de la période.
- `events.in_period` : événements dont `starts_at` tombe dans la période, tous statuts confondus.
- `events.by_status` : répartition des événements de la période par statut.
- `finances` : absent si l'utilisateur n'a aucune permission financière.
- `access` : indique les sections effectivement disponibles.
- `contributions` / `expenses` : total et nombre de transactions **actives** de la période, plus la répartition par catégorie triée par `sort_order` puis nom.
- `previous` : mêmes indicateurs sur la période de comparaison, pour les transactions actives.
- `change` : variation absolue `courant - précédent`, pouvant être négative.
- `balance` : `contributions - expenses`, uniquement lorsque les deux permissions sont accordées.
- `has_data` : au moins une transaction active existe sur la période pour cette devise.

Les montants sont des chaînes décimales à 2 décimales, calculées avec une arithmétique exacte côté backend.

### 10.2 Données des graphiques

**GET** `/dashboard/charts`

Paramètres :

- `period`, `start_date`, `end_date`, `currency_code`
- `group_by` : `day`, `month` ou `year` (défaut : `month`).

Exemple :

```json
{
  "success": true,
  "message": "Données des graphiques récupérées avec succès.",
  "data": {
    "period": {
      "key": "current_year",
      "start": "2026-01-01T00:00:00+00:00",
      "end": "2026-12-31T23:59:59+00:00",
      "previous": {
        "start": "2025-01-01T00:00:00+00:00",
        "end": "2025-12-31T23:59:59+00:00"
      },
      "timezone": "UTC"
    },
    "group_by": "month",
    "access": {
      "members": true,
      "events": true,
      "contributions": true,
      "expenses": true
    },
    "currencies": [
      {
        "currency": {
          "code": "USD",
          "name": "Dollar américain",
          "symbol": "$",
          "decimal_places": 2
        },
        "has_data": true,
        "contributions": [
          { "period": "2026-01", "amount": "0.00", "count": 0 },
          { "period": "2026-02", "amount": "1200.00", "count": 12 }
        ],
        "expenses": [
          { "period": "2026-01", "amount": "0.00", "count": 0 },
          { "period": "2026-02", "amount": "450.00", "count": 3 }
        ]
      }
    ],
    "has_data": true
  }
}
```

Règles :

- Les séries sont produites par devise ; aucune devise n'est convertie.
- Chaque période de la plage est présente, y compris les périodes sans transaction (`amount: "0.00"`, `count: 0`).
- Libellés : `Y-m-d` pour `day`, `Y-m` pour `month`, `Y` pour `year`.
- Seules les séries autorisées par les permissions sont présentes.
- Les transactions `cancelled` ne sont jamais comptées.
- `has_data` au niveau supérieur vaut `true` dès qu'au moins une série contient une transaction.

### 10.3 Activités récentes

**GET** `/dashboard/recent-activities`

Paramètres :

- `limit` : entier de `1` à `20` (défaut : `5`).

Réponse :

```json
{
  "success": true,
  "message": "Activités récentes récupérées avec succès.",
  "data": {
    "access": {
      "contributions": true,
      "expenses": true
    },
    "contributions": [
      { "id": 42, "status": "cancelled", "amount": "50.00" }
    ],
    "expenses": [
      { "id": 17, "status": "active", "amount": "20.00" }
    ]
  }
}
```

Règles :

- Retourne les transactions actives **et** annulées, avec leur `status` et leurs informations d'annulation.
- Triées par date métier décroissante (`contributed_at` / `spent_at`), puis par identifiant décroissant.
- Les listes non autorisées sont omises.
- `403` si l'utilisateur n'a aucune permission financière.

Les objets complets respectent les formats de `ContributionResource` et `ExpenseResource` décrits aux sections 7 et 8.

### 10.4 Événements à venir

**GET** `/dashboard/upcoming-events`

Paramètres :

- `limit` : entier de `1` à `20` (défaut : `5`).

Réponse :

```json
{
  "success": true,
  "message": "Événements à venir récupérés avec succès.",
  "data": {
    "events": [
      { "id": 8, "title": "Culte dominical", "status": "planned" }
    ]
  }
}
```

Règles :

- Sélectionne les événements dont `starts_at >= now` et dont le statut est `planned`, `in_progress` ou `finished`.
- Les événements `cancelled` sont exclus.
- Tri par `starts_at` croissant, puis par identifiant croissant.
- `403` sans `events.view`.

Les objets complets respectent le format de `EventResource` décrit à la section 6.

### 10.5 Erreurs

| Cas | Statut | Code |
|---|---|---|
| Token absent ou invalide | `401` | `UNAUTHENTICATED` |
| Compte inactif | `403` | `ACCOUNT_INACTIVE` |
| Permission insuffisante | `403` | `FORBIDDEN` |
| Paramètres invalides | `422` | `VALIDATION_ERROR` |

---

## 11. Rapports financiers PDF

Le MVP expose un seul type de rapport : le **rapport financier de période**. Il est calculé exclusivement côté backend à partir des données persistées, afin de garantir la cohérence avec le Dashboard et les modules Contributions/Dépenses.

### 11.1 Téléchargement d'un rapport PDF

**GET** `/reports/financial/pdf`

Authentification : `Authorization: Bearer {token}`  
Permission : `reports.financial.export`

Un utilisateur qui possède seulement `reports.financial.view` ne peut pas télécharger le PDF : la génération d'un document exportable exige `reports.financial.export`.

Paramètres :

| Paramètre | Type | Obligatoire | Règles |
|---|---|---|---|
| `start_date` | date `Y-m-d` | oui | Borne incluse, interprétée au début de journée UTC |
| `end_date` | date `Y-m-d` | oui | Postérieure ou égale à `start_date`, interprétée à la fin de journée UTC, période maximale de 366 jours |
| `currency_code` | chaîne de 3 caractères | non | Doit exister dans `currencies` ; insensible à la casse (normalisée en majuscules) |
| `include_details` | booléen | non | `true`/`1` ou `false`/`0` ; défaut `false` |

Exemple :

```text
GET /api/v1/reports/financial/pdf?start_date=2026-11-01&end_date=2026-11-30&currency_code=USD&include_details=true
```

Réponse en cas de succès : flux binaire PDF.

```http
Content-Type: application/pdf
Content-Disposition: attachment; filename="rapport-financier_2026-11-01_2026-11-30_USD.pdf"
Content-Length: 42322
Cache-Control: no-store, no-cache, must-revalidate, private
X-Content-Type-Options: nosniff
```

Le nom du fichier suit le format :

```text
rapport-financier_{start_date}_{end_date}[_{CODE_DEVISE}].pdf
```

Le suffixe de devise est présent uniquement lorsque `currency_code` est fourni.

### 11.2 Contenu du rapport

Le PDF contient :

- Le nom de la paroisse et, lorsqu'ils sont renseignés dans `parish_settings`, son adresse, son téléphone et son email.
- Le titre « Rapport financier », la période couverte, la date et l'heure de génération (UTC) ainsi que l'utilisateur ayant généré le document.
- Pour chaque devise concernée :
  - le total des recettes et le nombre d'opérations actives ;
  - la répartition des recettes par catégorie (nombre d'opérations et montant) ;
  - le total des dépenses et le nombre d'opérations actives ;
  - la répartition des dépenses par catégorie ;
  - le solde de la période (`recettes - dépenses`) ;
  - si `include_details=true`, le détail chronologique des contributions et des dépenses actives.
- Un pied de page indiquant la page courante et le nombre total de pages.

Les totaux sont présentés avec deux décimales, suivis du code ISO de la devise. Aucun total inter-devises n'est produit.

### 11.3 Choix de la devise

- Si `currency_code` est fourni, le PDF ne contient qu'une seule section, pour cette devise.
- S'il est omis, le PDF contient une section distincte pour chaque devise active, ainsi que pour toute devise inactive utilisée par une opération active de la période. Chaque section est indépendante et commence sur une nouvelle page.
- Les montants ne sont jamais additionnés, convertis ni agrégés entre devises.
- Une période sans opération produit un PDF valide avec des totaux à `0.00` et la mention explicite de l'absence de données.

### 11.4 Règles de calcul

- Seules les transactions au statut `active` sont comptabilisées. Les contributions et dépenses `cancelled` sont exclues des totaux, des répartitions et des détails.
- Les bornes de période sont incluses : `start_date` à `00:00:00 UTC` et `end_date` à `23:59:59 UTC`.
- Les recettes utilisent `contributions.contributed_at` ; les dépenses utilisent `expenses.spent_at`.
- Le solde correspond à `total des contributions - total des dépenses` pour la devise concernée, calculé avec une arithmétique décimale exacte (`brick/math`).
- Les catégories sont triées par `sort_order` puis par nom.
- Le détail des opérations est trié par date métier croissante puis par identifiant croissant.

### 11.5 Stockage et téléchargement

- Le PDF est généré en mémoire et renvoyé directement dans la réponse HTTP ; aucun fichier n'est écrit sur le disque.
- Aucun chemin de stockage interne n'est exposé et aucune URL publique n'est créée.
- La génération d'un rapport est tracée dans `activity_logs` (`report.financial.generated`) avec la période, la devise, l'option de détail, le nom du fichier et l'adresse IP.
- Le rendu désactive les ressources distantes et l'exécution PHP dans le moteur PDF.

### 11.6 Codes d'erreur

| Cas | Statut | Code |
|---|---|---|
| Token absent ou invalide | `401` | `UNAUTHENTICATED` |
| Compte inactif | `403` | `ACCOUNT_INACTIVE` |
| Permission `reports.financial.export` absente | `403` | `FORBIDDEN` |
| `start_date` ou `end_date` absente / invalide | `422` | `VALIDATION_ERROR` |
| `end_date` antérieure à `start_date` | `422` | `VALIDATION_ERROR` |
| Période supérieure à 366 jours | `422` | `VALIDATION_ERROR` |
| Devise inconnue | `422` | `VALIDATION_ERROR` |
| `include_details` invalide | `422` | `VALIDATION_ERROR` |
| Erreur interne de génération | `500` | `SERVER_ERROR` |

Les erreurs respectent l'enveloppe JSON standard (`success: false`, `message`, `code`, `errors`).

### 11.7 Points à valider

Les choix suivants sont implémentés mais restent à confirmer par le propriétaire du projet :

- Autoriser l'absence de `currency_code` avec une section par devise (plutôt que d'imposer une devise unique).
- Limiter la période à 366 jours, par cohérence avec les périodes personnalisées du Dashboard.
- Valeur par défaut `include_details=false` et volume maximal du détail non plafonné (risque de PDF volumineux sur une longue période).
- Aucun logo paroissial n'est rendu tant qu'aucun fichier ni identité visuelle officielle n'est configuré.
- La prévisualisation des paramètres ou du résumé avant génération n'a pas d'endpoint JSON dédié : elle relève de l'écran Flutter (Phase 10B), le contrat ne définissant que le téléchargement du PDF.
- Le rapport limité aux événements d'un `responsable_activites` n'est pas implémenté : ce rôle n'a aucune permission de rapport.

---

## 12. Pagination, recherche et filtrage

Toutes les listes importantes doivent supporter la pagination côté serveur.

Paramètres standards :

```text
?page=1
&per_page=15
&search=Jean
&sort_by=created_at
&sort_order=desc
```

Règles :
- `page` commence à 1.
- `per_page` possède une valeur par défaut de 15.
- Une limite maximale doit être appliquée à `per_page`.
- Les champs de tri doivent être contrôlés par une liste blanche.
- Les filtres doivent être combinables.
- La recherche doit être effectuée côté backend.

Flutter ne doit pas télécharger toutes les données pour effectuer localement la pagination.

---

## 13. Permissions et sécurité

Les permissions doivent être vérifiées exclusivement côté backend.

Les contrôles de visibilité dans Flutter servent uniquement à améliorer l'expérience utilisateur. Ils ne remplacent jamais les contrôles de sécurité Laravel.

Exemples de permissions :

```text
dashboard.view

members.view
members.create
members.update
members.archive
members.restore

events.view
events.create
events.update
events.cancel

contributions.view
contributions.create
contributions.update
contributions.cancel

expenses.view
expenses.create
expenses.update
expenses.cancel

reports.financial.view
reports.financial.export

users.view
users.create
users.update
users.deactivate
users.manage_roles
```

Les rôles initiaux prévus par le SFD sont :
- Administrateur de la paroisse.
- Trésorier.
- Secrétaire / administrateur.
- Responsable des activités.

La matrice définitive des permissions doit être cohérente avec le SFD.

### Règles obligatoires

1. Toutes les routes métier sont protégées par authentification.
2. Les permissions sont vérifiées pour chaque opération sensible.
3. Un utilisateur désactivé ne peut plus accéder aux routes protégées.
4. Les mots de passe sont hachés.
5. Les tokens peuvent être révoqués.
6. Les données financières sensibles doivent être tracées.
7. Les erreurs ne doivent pas exposer les informations internes.
8. Les validations sont effectuées côté backend.
9. Les requêtes doivent être protégées contre les accès non autorisés aux ressources.
10. Les fichiers générés ou justificatifs ne doivent pas être accessibles publiquement sans autorisation.

---

## 14. Règles de validation des données

### 14.1 Montants

Les montants :
- Doivent être strictement positifs.
- Doivent respecter la précision décimale définie en base.
- Doivent être envoyés sous forme de chaînes.
- Doivent être associés à une devise valide.

Exemple :

```json
{
  "amount": "125.50",
  "currency_code": "USD"
}
```

Ne jamais utiliser de calculs monétaires imprécis avec des nombres flottants côté frontend.

### 14.2 Fidèles

- Le prénom et le nom sont obligatoires.
- L'email doit être valide lorsqu'il est fourni.
- Le téléphone doit respecter le format accepté.
- La date de naissance ne doit pas être dans le futur.
- Un fidèle archivé ne doit pas être traité comme un fidèle actif.

Les champs exacts restent alignés sur le modèle de données validé.

### 14.3 Événements

- Le titre est obligatoire.
- La date de fin doit être postérieure à la date de début.
- Le statut doit appartenir aux valeurs autorisées.
- Le responsable, s'il est renseigné, doit exister et être valide.

### 14.4 Contributions et dépenses

- Le montant doit être positif.
- La devise doit exister et être active.
- La catégorie doit exister et être valide.
- La date doit être valide.
- Le moyen de paiement doit appartenir à une valeur autorisée.
- L'utilisateur responsable de l'enregistrement est déterminé par le token, jamais par une valeur libre envoyée par Flutter.

### 14.5 Moyens de paiement

Valeurs initiales proposées :

```text
cash
mobile_money
bank_transfer
other
```

Ces valeurs décrivent le moyen de paiement utilisé. Elles ne représentent pas une intégration à un fournisseur de paiement.

---

## 15. Gestion des erreurs côté Flutter

Flutter doit interpréter les réponses selon leur code HTTP et leur code métier.

Comportement attendu :

| Situation | Comportement Flutter |
|---|---|
| 401 | Effacer la session invalide et rediriger vers la connexion |
| 403 | Afficher un message de permission insuffisante |
| 404 | Afficher une ressource introuvable |
| 422 | Afficher les erreurs dans les formulaires |
| 429 | Informer l'utilisateur qu'il doit patienter |
| 500 | Afficher un message d'erreur générique |

En cas d'erreur réseau, l'application doit afficher un message compréhensible et permettre une nouvelle tentative lorsque cela est pertinent.

Le MVP ne prévoit pas de synchronisation hors ligne complète.

---

## 16. Organisation indicative des routes

Résumé des endpoints :

| Domaine | Méthode | Endpoint |
|---|---|---|
| Auth | POST | `/auth/login` |
| Auth | POST | `/auth/logout` |
| Auth | GET | `/auth/me` |
| Auth | PUT | `/auth/profile` |
| Auth | PUT | `/auth/password` |
| Utilisateurs | GET | `/users` |
| Utilisateurs | POST | `/users` |
| Utilisateurs | GET | `/users/roles` |
| Utilisateurs | GET | `/users/{id}` |
| Utilisateurs | PUT | `/users/{id}` |
| Utilisateurs | PATCH | `/users/{id}/status` |
| Utilisateurs | PUT | `/users/{id}/roles` |
| Fidèles | GET | `/members` |
| Fidèles | POST | `/members` |
| Fidèles | GET | `/members/{id}` |
| Fidèles | PUT | `/members/{id}` |
| Fidèles | POST | `/members/{id}/archive` |
| Fidèles | POST | `/members/{id}/restore` |
| Fidèles | GET | `/members/{id}/photo` |
| Fidèles | POST | `/members/{id}/photo` |
| Fidèles | DELETE | `/members/{id}/photo` |
| Fidèles | GET | `/members/{id}/card/pdf` |
| Vérification publique | GET | `/public/member-verifications/{id}` |
| Événements | GET | `/events` |
| Événements | POST | `/events` |
| Événements | GET | `/events/{id}` |
| Événements | PUT | `/events/{id}` |
| Événements | POST | `/events/{id}/cancel` |
| Contributions | GET | `/contributions` |
| Contributions | POST | `/contributions` |
| Contributions | GET | `/contributions/{id}` |
| Contributions | PUT | `/contributions/{id}` |
| Contributions | POST | `/contributions/{id}/cancel` |
| Dépenses | GET | `/expenses` |
| Dépenses | POST | `/expenses` |
| Dépenses | GET | `/expenses/{id}` |
| Dépenses | PUT | `/expenses/{id}` |
| Dépenses | POST | `/expenses/{id}/cancel` |
| Référentiels | GET | `/contribution-categories` |
| Référentiels | GET | `/expense-categories` |
| Référentiels | GET | `/currencies` |
| Dashboard | GET | `/dashboard/summary` |
| Dashboard | GET | `/dashboard/charts` |
| Dashboard | GET | `/dashboard/recent-activities` |
| Dashboard | GET | `/dashboard/upcoming-events` |
| Rapports | GET | `/reports/financial/pdf` |

Les endpoints sont versionnés sous `/api/v1`.

---

## 17. Responsabilités du backend Laravel

Le backend doit :
- Déclarer les routes dans les fichiers API Laravel.
- Utiliser des Form Requests pour les validations.
- Utiliser des Policies ou middleware pour les permissions.
- Utiliser des Services pour la logique métier lorsque nécessaire.
- Utiliser des API Resources pour standardiser les réponses.
- Utiliser des transactions SQL pour les opérations financières sensibles.
- Générer les références métier uniques.
- Gérer la pagination, la recherche et les filtres.
- Générer les rapports PDF.
- Enregistrer les actions sensibles dans les journaux d'activité.

Les contrôleurs doivent rester légers et ne pas contenir toute la logique métier.

## 18. Responsabilités du frontend Flutter

Le frontend doit :
- Centraliser l'URL de base de l'API.
- Utiliser Dio pour les requêtes HTTP.
- Ajouter automatiquement le token Bearer aux requêtes protégées.
- Gérer les erreurs HTTP de manière centralisée.
- Utiliser des modèles pour représenter les réponses JSON.
- Séparer les sources de données, repositories et interfaces utilisateur.
- Respecter les permissions retournées par le backend pour adapter l'interface.
- Gérer les états de chargement, succès, erreur et absence de données.
- Télécharger et partager les rapports PDF.
- Ne jamais considérer les contrôles d'interface comme une sécurité suffisante.

## 19. Points à confirmer avant finalisation

Les éléments suivants doivent être confirmés avec le SFD, le document de base de données et les décisions du groupe :

- Mode de connexion : email ou nom d'utilisateur.
- Nom officiel de la paroisse.
- Devises effectivement utilisées.
- Fuseau horaire officiel.
- Champs définitifs du fidèle.
- Utilisation ou non des groupes de fidèles.
- Matrice exacte des permissions.
- Catégories définitives des contributions et dépenses.
- Format des références métier.
- Format détaillé du PDF et niveau de détail (`include_details`).
- Devise du rapport : filtre optionnel avec une section par devise, ou devise unique obligatoire.
- Limite de 366 jours appliquée aux périodes de rapport.
- Rendu ou non du logo et de l'identité visuelle de la paroisse dans le PDF.
- Politique exacte de modification et d'annulation des transactions financières.
- Gestion des utilisateurs : email obligatoire à la création tant que la connexion
  est effectuée par email ; règle d'attribution des rôles limitée aux rôles dont
  les permissions sont déjà détenues par l'acteur ; blocage de la modification de
  ses propres rôles et protection du dernier administrateur actif. Ces règles sont
  implémentées en Phase 11A et restent à valider par le propriétaire.
- Carte d'identification des membres (Phase 12A, bonus) : permission définitive
  (`members.view` réutilisée par défaut) et éventuelle permission dédiée à
  l'impression. La photo privée et le QR code avec vérification publique signée
  sont implémentés. Restent à valider par le propriétaire : l'URL publique
  réelle (`PAROISSE360_CARD_VERIFICATION_URL`), la politique de conservation
  des photos, la durée de vie des signatures et la stratégie de rotation de
  `APP_KEY`.

Ne pas inventer ces décisions pendant l'implémentation. Les signaler et demander validation lorsqu'elles bloquent une fonctionnalité.

## 20. Critères de validation

Le contrat API est considéré comme correctement implémenté lorsque :

- Toutes les routes documentées existent.
- Les réponses respectent les structures définies.
- L'authentification fonctionne avec Bearer token.
- Les permissions sont réellement appliquées côté backend.
- Les opérations CRUD fonctionnent.
- L'archivage des fidèles conserve leurs données.
- Les annulations financières conservent une trace.
- Les filtres et la pagination fonctionnent côté serveur.
- Les statistiques sont calculées à partir des données réelles.
- Les devises sont traitées séparément.
- Le rapport financier PDF est généré correctement.
- La carte d'identification PDF d'un membre est générée correctement.
- Les erreurs de validation sont exploitables par Flutter.
- Les endpoints essentiels disposent de tests automatisés.

---

**Fin du document — Contrat API REST Paroisse360 v1.0**