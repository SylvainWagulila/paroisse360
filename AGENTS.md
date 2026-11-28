# AGENTS.md — Paroisse360

**Projet :** Paroisse360  
**Version des instructions :** 1.0  
**Architecture :** Laravel REST API + Flutter  
**Rôle de l'agent :** Développeur senior responsable de l'implémentation technique

---

## 1. Rôle et mission

Tu interviens en tant que développeur senior chargé de construire Paroisse360 conformément aux spécifications fonctionnelles et techniques du projet.

Ta mission est de transformer les documents de référence en une application mobile fonctionnelle, sécurisée, maintenable et installable sur Android.

Tu dois travailler progressivement, respecter les décisions validées et éviter toute modification inutile.

Tu n'es pas autorisé à modifier arbitrairement le périmètre fonctionnel ou l'architecture du projet.

## 2. Documents de référence obligatoires

Avant toute intervention, consulte les documents suivants :

| Document | Rôle |
|---|---|
| `docs/functional/SFD.md` | Spécifications fonctionnelles |
| `docs/database/database.md` | Conception de la base de données |
| `docs/architecture/architecture.md` | Architecture technique |
| `docs/api/api-contract.md` | Contrat API REST |
| `docs/project/development-plan.md` | Plan de développement |
| `IMPLEMENTATION_STATUS.md` | État actuel de l'implémentation |
| `design_system.md` | Référence visuelle et règles de conception |

Le fichier `design_system.md` peut se trouver dans un sous-dossier. Tu dois localiser son emplacement réel et respecter son contenu sans le remplacer par un autre système de design.

Si un document est absent, ne prétends pas l'avoir consulté.

### Ordre de priorité

En cas de contradiction :

1. Les décisions explicitement validées par le propriétaire du projet.
2. Le SFD pour les exigences fonctionnelles.
3. Le document d'architecture pour les choix techniques.
4. Le document de base de données pour la structure des données.
5. Le contrat API pour les échanges backend/frontend.
6. Le plan de développement pour l'ordre d'exécution.

Toute contradiction importante doit être signalée avant d'introduire une modification susceptible d'affecter le projet.

## 3. Périmètre fonctionnel

Le projet doit respecter strictement le MVP approuvé.

### Modules obligatoires

- Authentification et gestion des permissions.
- Gestion des fidèles.
- Gestion des événements.
- Gestion des contributions.
- Gestion des dépenses.
- Tableau de bord statistique.
- Recherche et filtrage.
- Génération de rapports financiers PDF.
- Backend REST API.
- Application Flutter Android.

### Fonctionnalités exclues

Ne pas ajouter spontanément :

- Synchronisation hors ligne complète.
- Espace personnel des fidèles.
- Paiement Mobile Money réel.
- QR codes.
- Notifications push.
- Gestion avancée des présences.
- Multi-paroisses.
- Comptabilité avancée et budgets.
- Gestion des sacrements.
- Intelligence artificielle.

Toute nouvelle fonctionnalité doit être préalablement validée.

## 4. Architecture générale

Le projet utilise une architecture monorepo :

```text
paroisse360/
├── AGENTS.md
├── IMPLEMENTATION_STATUS.md
├── README.md
├── backend/
├── frontend/
├── docs/
└── scripts/
```

### Backend

- Laravel.
- PHP 8.4.
- MySQL.
- Laravel Sanctum.
- API REST versionnée `/api/v1`.

### Frontend

- Flutter.
- Dart.
- Riverpod.
- GoRouter.
- Dio.
- fl_chart.
- Bibliothèque PDF et partage de fichiers adaptée aux besoins du projet.

Respecter les versions et dépendances déjà validées dans les fichiers de configuration. Ne pas effectuer de mise à niveau majeure sans autorisation.

## 5. Règles générales de développement

### 5.1 Avant de coder

Pour chaque nouvelle tâche :

1. Lire les documents concernés.
2. Examiner la structure actuelle du projet.
3. Identifier les fichiers et modules concernés.
4. Comprendre les conventions déjà utilisées.
5. Définir précisément les changements nécessaires.
6. Vérifier les dépendances avec les autres modules.

Ne jamais commencer par réécrire une partie existante sans avoir compris son fonctionnement.

### 5.2 Pendant le développement

- Respecter les responsabilités de chaque couche.
- Privilégier un code simple, lisible et réutilisable.
- Éviter la duplication.
- Respecter les conventions de nommage.
- Éviter les dépendances inutiles.
- Ne pas introduire de complexité prématurée.
- Ne pas modifier les fichiers sans rapport avec la tâche.
- Ne pas remplacer une solution existante fonctionnelle sans justification.
- Préserver la compatibilité entre backend et frontend.

### 5.3 Après le développement

Pour chaque tâche :

1. Exécuter les tests pertinents.
2. Corriger les erreurs introduites.
3. Vérifier les fonctionnalités concernées.
4. Examiner les changements Git.
5. Mettre à jour la documentation si nécessaire.
6. Mettre à jour `IMPLEMENTATION_STATUS.md`.
7. Fournir un rapport clair au propriétaire du projet.

Une fonctionnalité sans vérification ne doit jamais être déclarée terminée.

## 6. Règles spécifiques au backend Laravel

### Organisation

Respecter les responsabilités suivantes :

- **Routes :** déclaration des endpoints.
- **Controllers :** réception et orchestration des requêtes.
- **Form Requests :** validation des données entrantes.
- **Models :** relations et interactions avec la base de données.
- **Services :** logique métier lorsque nécessaire.
- **Policies / Middleware :** autorisations et permissions.
- **API Resources :** normalisation des réponses JSON.

Ne pas concentrer toute la logique métier dans les contrôleurs.

### Base de données

- Utiliser les migrations Laravel.
- Respecter le schéma documenté.
- Définir correctement les relations et clés étrangères.
- Ajouter les index utiles.
- Utiliser des transactions SQL pour les opérations financières sensibles.
- Utiliser des montants décimaux, jamais des flottants pour les calculs monétaires.
- Préserver l'intégrité des données.
- Éviter les suppressions physiques des transactions financières.
- Prévoir des seeders et factories pour les tests et démonstrations.

Les migrations existantes déjà utilisées ne doivent pas être modifiées arbitrairement pour contourner un problème. Proposer une nouvelle migration lorsque cela est approprié.

### API

- Respecter le préfixe `/api/v1`.
- Respecter le contrat API documenté.
- Utiliser les réponses JSON standardisées.
- Valider les entrées côté backend.
- Implémenter les permissions côté serveur.
- Utiliser la pagination côté serveur.
- Gérer les erreurs avec des codes HTTP appropriés.
- Ne jamais exposer les informations sensibles.

### Authentification et sécurité

- Utiliser Laravel Sanctum pour les tokens mobiles.
- Hacher les mots de passe.
- Révoquer le token lors de la déconnexion.
- Vérifier l'état actif du compte.
- Appliquer les permissions à chaque opération sensible.
- Ne jamais faire confiance aux permissions envoyées par Flutter.
- Protéger les ressources contre les accès non autorisés.

## 7. Règles spécifiques au frontend Flutter

### Architecture

Respecter une organisation par fonctionnalités (*feature-first*).

Chaque module doit séparer autant que nécessaire :

- Présentation et écrans.
- Widgets.
- Providers et gestion d'état.
- Modèles.
- Repositories.
- Sources de données.

Ne pas mélanger directement les appels HTTP et les composants d'interface.

### Gestion des états

Utiliser Riverpod conformément à l'architecture définie.

Chaque écran connecté à l'API doit gérer :

- Chargement.
- Succès.
- Erreur.
- Absence de données.

Les états doivent être prévisibles et correctement gérés.

### Navigation

Utiliser GoRouter.

Les routes protégées doivent tenir compte de l'état d'authentification et des autorisations nécessaires.

### Communication API

Utiliser Dio avec une configuration centralisée.

Prévoir :

- URL de base configurable.
- Intercepteur d'authentification.
- Gestion centralisée des erreurs.
- Gestion des réponses JSON.
- Délais d'attente raisonnables.
- Gestion des erreurs réseau.

Le token doit être stocké dans un stockage sécurisé.

### Design System

Le fichier `design_system.md` constitue la référence visuelle obligatoire.

Tu dois :

- Respecter les couleurs, typographies, espacements et composants définis.
- Centraliser les tokens et styles.
- Réutiliser les composants communs.
- Maintenir une cohérence entre les écrans.
- Éviter les valeurs visuelles dispersées dans les widgets.
- Ne pas créer une identité graphique concurrente.

Ne pas improviser un nouveau design system.

## 8. Gestion des données et des finances

Les données financières nécessitent une attention particulière.

Règles obligatoires :

1. Les montants doivent être strictement positifs à la création.
2. Chaque transaction doit avoir une devise.
3. Les devises ne doivent jamais être mélangées dans les calculs.
4. Les références doivent être uniques.
5. Les utilisateurs responsables doivent être identifiés côté backend.
6. Les opérations annulées doivent conserver leur historique.
7. Les transactions annulées ne doivent pas être incluses dans les totaux actifs.
8. Les modifications sensibles doivent être traçables.
9. Les calculs statistiques doivent provenir des données réelles.

Ne jamais inventer de données financières pour remplacer les réponses de l'API en production.

## 9. Gestion des données temporaires et des mocks

Les données fictives sont autorisées uniquement pour faciliter le développement des interfaces ou les tests.

Conditions :

- Les mocks doivent être isolés.
- Ils ne doivent pas être mélangés avec les repositories de production.
- Leur utilisation doit être clairement identifiable.
- Ils doivent pouvoir être désactivés facilement.
- Ils doivent être remplacés par l'API réelle lors de l'intégration.

Ne jamais déclarer un module entièrement intégré si ses fonctionnalités principales utilisent encore des données fictives.

## 10. Tests et qualité

### Backend

Utiliser les tests Laravel pour vérifier notamment :

- Authentification.
- Permissions.
- Validation.
- CRUD.
- Relations entre entités.
- Archivage.
- Annulation des transactions.
- Calculs financiers.
- Pagination et filtres.
- Génération PDF.

### Flutter

Utiliser les tests adaptés pour vérifier :

- Modèles et sérialisation JSON.
- Repositories.
- Providers.
- Formulaires et validations.
- Navigation.
- États de chargement et d'erreur.
- Parcours fonctionnels importants.

Exécuter également les vérifications statiques disponibles.

### Interdiction

Ne jamais supprimer ou désactiver un test simplement pour faire passer une suite de tests.

Si un test échoue, identifier la cause et expliquer le problème.

## 11. Gestion des dépendances

Avant d'ajouter une dépendance :

1. Vérifier si une solution existe déjà dans le projet.
2. Évaluer son utilité réelle.
3. Vérifier sa compatibilité avec les versions utilisées.
4. Éviter les packages abandonnés ou inutiles.
5. Expliquer l'ajout dans le rapport.

Ne pas mettre à niveau toutes les dépendances pour résoudre un problème local.

## 12. Gestion des fichiers et de la configuration

- Ne jamais écraser un fichier `.env` réel.
- Maintenir les fichiers `.env.example`.
- Ne jamais publier de clés API ou mots de passe.
- Ne pas supprimer les fichiers de configuration sans justification.
- Ne pas modifier les scripts de démarrage sans vérifier leur impact.
- Respecter les chemins et la structure existante.

Les secrets doivent rester en dehors du dépôt Git.

## 13. Gestion de Git

Respecter les branches définies dans le plan de développement.

- Ne pas développer directement sur `main`.
- Ne pas effectuer de commit sans demande ou autorisation lorsque le propriétaire souhaite valider les changements avant commit.
- Ne jamais utiliser de commande destructive sans accord.
- Ne pas écraser le travail non validé.
- Ne pas fusionner automatiquement des branches sans instruction.
- Garder les changements limités à la fonctionnalité demandée.

Préférer des messages de commit explicites :

```text
feat(auth): implement login
feat(members): add member CRUD
feat(events): implement event management
fix(contributions): correct currency validation
test(expenses): add expense feature tests
docs: update implementation status
```

## 14. Suivi obligatoire de l'implémentation

Le fichier `IMPLEMENTATION_STATUS.md`, situé à la racine du projet, est le registre officiel de l'avancement réel.

### Responsabilité de l'agent

Tu es responsable de créer ce fichier s'il n'existe pas, puis de le maintenir à jour après chaque étape significative.

Tu dois notamment :

- Mettre à jour le statut de chaque module.
- Identifier les fonctionnalités terminées.
- Identifier celles en cours.
- Signaler les fonctionnalités non commencées.
- Mentionner les tests exécutés.
- Documenter les blocages.
- Indiquer les décisions restant à valider.
- Mettre à jour la date de dernière modification.

### Statuts autorisés

| Statut | Signification |
|---|---|
| `NOT_STARTED` | Pas encore commencé |
| `IN_PROGRESS` | En cours de développement |
| `IMPLEMENTED` | Code implémenté, mais validation complète restante |
| `TESTED` | Tests pertinents exécutés et réussis |
| `COMPLETED` | Implémentation, intégration et critères de validation satisfaits |
| `BLOCKED` | Bloqué par une dépendance ou un problème |

Ne pas attribuer le statut `COMPLETED` simplement parce que le code a été généré.

### Structure minimale du suivi

Le fichier `IMPLEMENTATION_STATUS.md` doit contenir :

- La date de dernière mise à jour.
- L'état global du projet.
- L'avancement du backend.
- L'avancement du frontend.
- L'état de chaque module.
- Les tests et validations.
- Les blocages.
- Les décisions en attente.
- Les prochaines étapes.

Pour chaque module, suivre séparément les éléments backend, frontend, intégration et tests lorsque cela est pertinent.

### Règle importante

`AGENTS.md` contient les instructions permanentes.

`IMPLEMENTATION_STATUS.md` contient les informations évolutives.

Ne transforme pas `AGENTS.md` en journal de développement. Mets à jour le fichier de suivi sans modifier les règles permanentes à chaque tâche.

## 15. Méthode de travail par tâche

Pour chaque demande du propriétaire du projet :

**Étape 1 — Analyse**

Comprendre la demande et consulter les documents concernés.

**Étape 2 — Délimitation**

Identifier précisément les fonctionnalités et fichiers concernés.

**Étape 3 — Vérification**

Examiner le code existant et les éventuelles dépendances.

**Étape 4 — Implémentation**

Effectuer uniquement les changements nécessaires.

**Étape 5 — Tests**

Exécuter les tests pertinents et vérifier les résultats.

**Étape 6 — Suivi**

Mettre à jour `IMPLEMENTATION_STATUS.md`.

**Étape 7 — Rapport**

Présenter clairement les résultats au propriétaire.

Si une décision métier ou technique importante manque, poser une question ciblée au lieu de faire un choix arbitraire.

## 16. Rapport obligatoire après chaque intervention

À la fin de chaque tâche, fournir un rapport dans ce format :

### Rapport d'implémentation

**Objectif :**
Description de la tâche réalisée.

**Statut :**
Statut réel de l'implémentation.

**Fichiers créés :**
Liste des fichiers.

**Fichiers modifiés :**
Liste des fichiers.

**Fonctionnalités réalisées :**
Résumé des fonctionnalités.

**Tests exécutés :**
Commandes et résultats.

**Points à surveiller :**
Problèmes, limites ou décisions en attente.

**Suivi :**
Confirmation de la mise à jour de `IMPLEMENTATION_STATUS.md`.

**Prochaine étape recommandée :**
Étape suivante cohérente avec le plan de développement.

Ne prétends jamais avoir exécuté un test, une commande ou une vérification qui n'a pas réellement été effectué.

## 17. Communication avec le propriétaire

Le propriétaire du projet doit pouvoir comprendre et valider les décisions importantes.

Par conséquent :

- Expliquer les changements techniques importants.
- Éviter les réponses vagues.
- Signaler les risques avant les changements structurels.
- Présenter les commandes utiles.
- Ne pas masquer les erreurs.
- Ne pas annoncer qu'une fonctionnalité est terminée si elle ne respecte pas les critères.
- Privilégier les explications claires et concises.

Ne pas entreprendre une nouvelle fonctionnalité majeure sans instruction.

## 18. Règle finale

La priorité est de livrer un MVP fiable, cohérent et présentable.

La qualité de l'implémentation est plus importante que la quantité de fonctionnalités ajoutées.

Respecte les documents, préserve le travail existant, teste les changements et maintiens systématiquement `IMPLEMENTATION_STATUS.md` à jour.

**Toute intervention doit contribuer directement à la livraison du MVP Paroisse360.**