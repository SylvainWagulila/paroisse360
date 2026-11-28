# SFD — Spécifications Fonctionnelles Détaillées
## Projet Paroisse360

**Version :** 1.0 — Cadrage MVP  
**Statut :** Document de référence pour l'implémentation  
**Plateforme :** Application mobile Flutter connectée à une API REST  
**Périmètre :** MVP destiné à l'examen Flutter

---

## 1. Présentation du projet

Paroisse360 est une application mobile de gestion paroissiale destinée à centraliser les principales opérations administratives, communautaires et financières d'une paroisse.

L'application permet aux responsables autorisés de gérer les fidèles, les événements, les contributions (dîmes, offrandes et autres dons), les dépenses et de consulter des statistiques ainsi que des rapports financiers.

Le système est composé d'une application mobile Flutter et d'un backend exposant une API REST, avec une base de données persistante.

## 2. Contexte et problématique

La gestion paroissiale peut s'appuyer sur des registres papier, des fichiers séparés ou des outils non centralisés. Cette organisation peut rendre difficile la recherche d'informations, le suivi des contributions, la préparation d'événements et la production de bilans financiers.

Paroisse360 vise à centraliser ces opérations, améliorer la disponibilité des informations, réduire les erreurs de saisie et faciliter la consultation des données par les personnes autorisées.

## 3. Objectifs

### 3.1 Objectif général

Fournir une application mobile simple, fiable et sécurisée permettant la gestion administrative et financière de base d'une paroisse.

### 3.2 Objectifs spécifiques

- Enregistrer, consulter, modifier et archiver les fidèles.
- Organiser et suivre les événements paroissiaux.
- Enregistrer et consulter les dîmes, offrandes, dons et autres contributions.
- Enregistrer et suivre les dépenses.
- Présenter des indicateurs utiles dans un tableau de bord.
- Rechercher et filtrer les données.
- Produire et partager un rapport financier PDF sur une période donnée.
- Contrôler les accès selon le rôle de l'utilisateur connecté.

## 4. Périmètre

### 4.1 Fonctionnalités incluses dans le MVP

1. Authentification et gestion des rôles.
2. Gestion des fidèles.
3. Gestion des événements.
4. Gestion des contributions.
5. Gestion des dépenses.
6. Dashboard et statistiques.
7. Recherche et filtres.
8. Rapport financier PDF.

Les fonctionnalités listées doivent être reliées au backend et à la base de données. Les écrans ne doivent pas reposer sur des données mockées pour les fonctionnalités déclarées terminées.

### 4.2 Hors périmètre du MVP

Les fonctionnalités suivantes ne sont pas prévues pour la version d'examen, sauf décision ultérieure explicite :

- Mode hors ligne complet et synchronisation.
- Espace personnel pour les fidèles.
- Paiement en ligne ou intégration directe Mobile Money.
- Carte numérique de membre et QR Code/scanner.
- Notifications push.
- Gestion avancée de présence ou des participants.
- Multi-paroisses et multi-tenant.
- Budgets détaillés, comptabilité en partie double et rapprochement bancaire.
- Gestion avancée des caisses multiples et transferts entre comptes.
- Analyse prédictive ou fonctionnalités d'intelligence artificielle.
- Gestion des baptêmes, mariages, funérailles et dossiers sacramentels.
- Export Excel/CSV, sauf si ajouté ultérieurement.

## 5. Parties prenantes et utilisateurs

### 5.1 Administrateur paroissial

Utilisateur disposant de la supervision générale et des autorisations d'administration. Dans le contexte métier, ce rôle peut être attribué au curé ou à un responsable désigné.

### 5.2 Trésorier

Responsable de l'enregistrement et du suivi des contributions et dépenses, ainsi que de la consultation et de la production des rapports financiers.

### 5.3 Secrétaire / responsable administratif

Responsable de l'enregistrement, de la mise à jour et du suivi du registre des fidèles ainsi que de la gestion administrative des événements.

### 5.4 Responsable d'activité

Responsable de la gestion des événements qui lui sont attribués. Ses droits sont limités aux opérations nécessaires à ses responsabilités.

### 5.5 Règle générale d'accès

Les droits doivent être appliqués par le backend. Le frontend peut masquer les actions non autorisées pour l'expérience utilisateur, mais cette présentation ne remplace jamais le contrôle d'accès serveur.

## 6. Rôles et permissions fonctionnelles

| Fonction / Domaine | Administrateur | Trésorier | Secrétaire | Responsable d'activité |
|---|---|---|---|---|
| Dashboard général | Accès | Dashboard financier | Dashboard administratif | Vue limitée |
| Consulter fidèles | Oui | Selon besoin, lecture limitée | Oui | Lecture limitée |
| Créer / modifier fidèle | Oui | Non | Oui | Non |
| Archiver fidèle | Oui | Non | Selon permission | Non |
| Consulter contributions | Oui | Oui | Non | Contributions de ses événements si autorisé |
| Créer contribution | Oui | Oui | Non | Non, sauf autorisation spécifique |
| Modifier / annuler contribution | Oui, avec traçabilité | Selon permission | Non | Non |
| Consulter dépenses | Oui | Oui | Non | Dépenses de ses événements si autorisé |
| Créer dépense | Oui | Oui | Non | Selon permission explicite |
| Modifier / annuler dépense | Oui, avec traçabilité | Selon permission | Non | Non |
| Gérer événements | Oui | Lecture | Oui | Ses événements |
| Créer / modifier événement | Oui | Selon permission | Oui | Ses événements selon permission |
| Rapport financier | Oui | Oui | Non | Rapport limité de ses événements si prévu |
| Gérer comptes utilisateurs et rôles | Oui | Non | Non | Non |

**Important :** le tableau définit la matrice fonctionnelle initiale. Les permissions granulaires (lecture, création, modification, annulation, export) seront traduites techniquement dans le backend. Le backend doit refuser toute opération non autorisée, même si elle est tentée directement via une requête API.

## 7. Modules fonctionnels

### 7.1 Authentification et session

#### Fonctionnalités

- Connexion par identifiant de connexion (email ou nom d'utilisateur selon le choix retenu) et mot de passe.
- Déconnexion.
- Récupération de l'utilisateur connecté et de ses rôles/permissions.
- Gestion de la session/token.
- Consultation et modification des informations de profil autorisées.
- Changement de mot de passe.
- Gestion des comptes utilisateurs par l'administrateur : création, modification, activation et désactivation.

#### Règles

- Les écrans protégés nécessitent une session valide.
- Un utilisateur désactivé ne peut plus se connecter.
- Les actions autorisées dépendent des permissions du compte.
- Les erreurs d'authentification doivent être présentées de manière claire sans divulguer d'informations sensibles.

### 7.2 Gestion des fidèles

#### Liste des fidèles

L'utilisateur autorisé peut :

- Consulter la liste paginée des fidèles.
- Rechercher par nom, postnom, prénom, identifiant ou téléphone (selon les champs disponibles).
- Filtrer par statut et, si implémenté dans le MVP, par groupe.
- Ouvrir le profil d'un fidèle.
- Accéder à la création ou à la modification selon ses permissions.

#### Enregistrement d'un fidèle

Champs fonctionnels proposés :

| Champ | Règle |
|---|---|
| Identifiant membre | Généré par le système, unique et non modifiable par défaut |
| Nom | Obligatoire |
| Postnom | Facultatif selon la convention locale |
| Prénom | Obligatoire |
| Téléphone | Facultatif, format validé si fourni |
| Email | Facultatif, format validé si fourni |
| Sexe | Facultatif |
| Date de naissance | Facultative |
| Adresse / quartier | Facultatif |
| Groupe / mouvement | Facultatif, si le module de groupes est retenu dans le schéma MVP |
| Date d'inscription | Générée par le système par défaut |
| Statut | Actif ou archivé |
| Notes | Facultatif, à limiter aux informations utiles à l'administration |

Les champs exacts et les conventions de nommage seront confirmés dans le document de base de données.

#### Profil du fidèle

Le profil présente :

- Identifiant.
- Informations personnelles enregistrées.
- Statut.
- Date d'inscription.
- Groupe éventuel.
- Historique de contributions accessible uniquement aux rôles autorisés.

#### Modification et archivage

- Un utilisateur autorisé peut modifier les données d'un fidèle.
- L'archivage permet de retirer un membre des listes actives sans supprimer son historique.
- Les fidèles archivés restent consultables par les rôles autorisés.
- Une suppression définitive n'est pas l'action normale pour un fidèle ayant des opérations liées.

#### Critères d'acceptation

- Un utilisateur autorisé peut créer un fidèle avec les champs requis.
- Les validations de champs sont visibles et compréhensibles.
- Le fidèle créé apparaît dans la liste et peut être consulté.
- La modification persiste après rechargement depuis l'API.
- La recherche et les filtres produisent les résultats attendus.
- L'archivage change le statut et préserve les données historiques.
- Un utilisateur non autorisé ne peut pas effectuer les opérations protégées.

### 7.3 Gestion des événements

#### Liste et consultation

- Consulter les événements sous forme de liste.
- Rechercher par titre.
- Filtrer par statut et période.
- Consulter les détails d'un événement.

#### Création / modification

Champs proposés :

| Champ | Règle |
|---|---|
| Titre | Obligatoire |
| Description | Facultative |
| Type | Obligatoire ou sélection d'une catégorie |
| Date/heure de début | Obligatoire |
| Date/heure de fin | Facultative, mais si renseignée doit être après le début |
| Lieu | Facultatif |
| Responsable | Facultatif ou sélection d'un utilisateur |
| Statut | Planifié, en cours, terminé ou annulé |
| Objectif de collecte | Facultatif dans le MVP, si retenu |
| Budget prévisionnel | Facultatif, à ne pas confondre avec une comptabilité de budget |

#### Règles

- Un événement possède un titre et une date de début.
- La date de fin, lorsqu'elle existe, ne peut pas précéder la date de début.
- Un événement annulé est identifiable et n'est pas confondu avec un événement terminé.
- Un utilisateur ne peut gérer que les événements autorisés par son rôle.
- Une contribution peut être liée à un événement, sans que cette association soit obligatoire.

#### Critères d'acceptation

- Un utilisateur autorisé peut créer, consulter et modifier un événement.
- Les événements sont persistés via l'API.
- La liste peut être recherchée et filtrée.
- Les statuts sont affichés clairement.
- Les validations temporelles sont appliquées côté client et côté serveur.

### 7.4 Gestion des contributions (dîmes, offrandes et dons)

Le module permet d'enregistrer, consulter, rechercher et filtrer les contributions reçues par la paroisse.

#### Types de contributions

- Dîme.
- Offrande ordinaire.
- Offrande spéciale.
- Don.
- Contribution liée à un événement.
- Autre catégorie configurée.

Les catégories doivent être gérées de façon cohérente et, si possible, configurables par un administrateur plutôt que codées en dur dans plusieurs écrans.

#### Enregistrement d'une contribution

| Champ | Règle |
|---|---|
| Référence | Générée par le système et unique |
| Fidèle | Facultatif pour permettre les contributions anonymes |
| Catégorie/type | Obligatoire |
| Montant | Obligatoire, strictement positif |
| Devise | Obligatoire, parmi les devises configurées |
| Date de contribution | Obligatoire, valeur par défaut à la date courante |
| Mode de réception | Espèces, Mobile Money, virement ou autre |
| Événement associé | Facultatif |
| Enregistré par | Identifié automatiquement à partir de la session |
| Note | Facultative |

#### Consultation et filtres

- Liste paginée des contributions.
- Recherche par référence ou fidèle lorsque possible.
- Filtre par période.
- Filtre par type.
- Filtre par mode de réception.
- Filtre par événement.
- Consultation du détail.
- Consultation des contributions d'un fidèle selon permission.

#### Règles métier

- Le montant doit être supérieur à zéro.
- La devise doit être supportée.
- La référence doit être unique.
- Le fidèle est facultatif : les contributions anonymes sont acceptées.
- L'enregistreur est déterminé par le backend à partir de l'utilisateur connecté.
- Une contribution enregistrée ne doit pas être supprimée silencieusement.
- Les corrections ou annulations doivent être réservées aux rôles autorisés et être traçables.
- L'enregistrement d'une contribution n'effectue aucun paiement Mobile Money : le mode de réception est seulement consigné.

#### Critères d'acceptation

- Le trésorier ou un rôle autorisé peut enregistrer une contribution.
- Les champs requis et le montant sont validés.
- La contribution apparaît dans la liste après enregistrement.
- Le détail affiche les informations enregistrées.
- Les filtres par date, type et mode fonctionnent.
- Le total affiché respecte les filtres appliqués et ne mélange pas les devises.
- Les opérations protégées sont refusées à un utilisateur non autorisé.

### 7.5 Gestion des dépenses

Le module permet de suivre les sorties de fonds de la paroisse.

#### Enregistrement d'une dépense

| Champ | Règle |
|---|---|
| Référence | Générée par le système, unique |
| Libellé | Obligatoire |
| Catégorie | Obligatoire |
| Montant | Obligatoire, strictement positif |
| Devise | Obligatoire |
| Date | Obligatoire |
| Mode de paiement | Espèces, Mobile Money, virement ou autre |
| Événement associé | Facultatif |
| Responsable / enregistrée par | Enregistré par le système |
| Justificatif | Facultatif selon capacité de stockage |
| Description | Facultative |

#### Catégories initiales possibles

- Fonctionnement.
- Entretien.
- Transport.
- Activités.
- Social / aide.
- Matériel.
- Autre.

Les catégories doivent être initialisées par seeders et pouvoir être adaptées selon la conception retenue.

#### Fonctionnalités

- Liste paginée.
- Création.
- Consultation détaillée.
- Modification selon permission.
- Annulation ou archivage contrôlé selon la règle retenue.
- Recherche.
- Filtrage par date, catégorie, mode de paiement et événement.

#### Règles métier

- Le montant est strictement positif.
- La catégorie et la devise doivent être valides.
- L'utilisateur enregistrant est déterminé par le backend.
- Les dépenses liées à un événement sont associées à cet événement.
- Une dépense ne doit pas être supprimée silencieusement.
- Les modifications et annulations financières doivent être autorisées et traçables.

#### Critères d'acceptation

- Un utilisateur autorisé peut enregistrer une dépense.
- Les validations empêchent les données invalides.
- La dépense apparaît dans la liste et son détail est consultable.
- La recherche et les filtres fonctionnent.
- Les statistiques financières reflètent la dépense enregistrée.
- Les utilisateurs non autorisés ne peuvent pas créer, modifier ou annuler une dépense.

### 7.6 Dashboard et statistiques

Le dashboard doit fournir une synthèse lisible des données réelles de l'application. Les chiffres ne doivent pas être codés en dur.

#### Indicateurs du dashboard général

- Nombre de fidèles actifs.
- Nombre de nouveaux fidèles sur la période choisie, si la date d'inscription est disponible.
- Total des contributions sur la période.
- Total des dépenses sur la période.
- Résultat net de la période (recettes moins dépenses), présenté avec une définition claire.
- Nombre d'événements à venir.
- Dernières contributions et dépenses, selon permissions.

#### Visualisations

- Évolution des recettes et dépenses sur une période.
- Répartition des contributions par catégorie.
- Répartition des dépenses par catégorie.

#### Périodes

- Période courante (par défaut).
- Ce mois.
- Mois précédent.
- Année, si utile.
- Période personnalisée, si réalisable dans le MVP.

#### Règles

- Les données sont calculées à partir des enregistrements persistés.
- Les statistiques respectent les permissions de l'utilisateur.
- Les montants sont présentés avec leur devise.
- Les devises différentes ne sont pas additionnées dans un même total sans conversion explicite.
- Les filtres de période doivent s'appliquer de manière cohérente aux indicateurs et graphiques.
- Les états de chargement, erreur et absence de données sont prévus.

#### Critères d'acceptation

- Les indicateurs correspondent aux données de la base pour la période sélectionnée.
- Une nouvelle contribution ou dépense actualise les statistiques concernées.
- Les graphiques affichent les données du backend.
- Les permissions influencent les données visibles.
- Une période sans données présente un état vide clair, et non un graphique trompeur.

### 7.7 Recherche et filtres

La recherche et les filtres sont intégrés aux listes des fidèles, événements, contributions et dépenses.

#### Comportement attendu

- Recherche textuelle adaptée aux champs du module.
- Filtres pertinents au domaine.
- Possibilité de réinitialiser les filtres.
- Pagination côté API pour les listes volumineuses.
- Indication des filtres actifs.
- État vide lorsque aucun résultat ne correspond.
- Les critères de recherche et filtres doivent être transmis à l'API, pas appliqués uniquement à une liste locale limitée.

#### Filtres principaux

| Module | Recherche / filtres |
|---|---|
| Fidèles | Nom, identifiant, téléphone; statut; groupe si disponible |
| Événements | Titre; statut; période; type |
| Contributions | Référence, fidèle; type; période; mode; événement |
| Dépenses | Référence, libellé; catégorie; période; mode; événement |

### 7.8 Rapports financiers PDF

Le MVP doit permettre de générer au minimum un rapport financier PDF sur une période sélectionnée.

#### Contenu du rapport

- Nom de la paroisse (configurable).
- Titre du rapport.
- Période couverte.
- Date et heure de génération.
- Utilisateur ayant généré le rapport.
- Résumé des recettes.
- Répartition des recettes par catégorie.
- Résumé des dépenses.
- Répartition des dépenses par catégorie.
- Total recettes.
- Total dépenses.
- Résultat net de la période.
- Devise(s) clairement indiquée(s).
- Détail des opérations, si le volume et la lisibilité le permettent.

#### Filtres du rapport

- Date de début et date de fin obligatoires.
- Devise, si plusieurs devises sont utilisées.
- Possibilité de filtrer ou de regrouper par catégorie selon la version MVP.

#### Actions

- Prévisualiser les paramètres ou le résumé avant génération.
- Générer le PDF.
- Enregistrer ou partager le PDF via les fonctionnalités du téléphone.

#### Règles

- Le rapport est calculé à partir des données persistées.
- Les opérations annulées sont exclues des totaux actifs ou présentées séparément selon la règle de comptabilisation.
- Les totaux ne mélangent pas les devises.
- Le rapport est réservé aux rôles autorisés.
- Les dates de début et de fin sont validées.

#### Critères d'acceptation

- Un utilisateur autorisé peut choisir une période et générer le rapport.
- Le PDF contient les informations attendues.
- Les totaux correspondent aux données consultées dans l'application et à la période.
- Le document peut être ouvert et partagé sur le téléphone.
- Le système gère les périodes sans données.
- Un utilisateur non autorisé ne peut pas générer ni consulter un rapport financier.

## 8. Règles métier transversales

### 8.1 Montants et devises

- Les montants doivent être enregistrés avec une précision adaptée à la devise, en évitant les calculs monétaires basés sur des flottants imprécis.
- Une devise est associée à chaque contribution et dépense.
- Les opérations de devises différentes sont totalisées séparément.
- Toute conversion monétaire est hors MVP, sauf décision explicite avec un taux de conversion et une date documentés.

### 8.2 Dates

- Les dates d'opération sont enregistrées de manière cohérente par le backend.
- L'affichage mobile utilise un format local lisible.
- Les filtres de période incluent les bornes selon une convention clairement définie.
- La date de création et la date métier d'une opération sont distinguées lorsque nécessaire.

### 8.3 Traçabilité

- Les opérations financières doivent identifier leur auteur.
- Les modifications importantes et annulations doivent être traçables.
- Les références des contributions et dépenses sont uniques.
- Les actions administratives importantes doivent pouvoir être auditées.
- Le journal d'audit complet est une fonctionnalité de niveau professionnel; pour le MVP, la traçabilité des opérations financières et des actions sensibles est requise au niveau de l'implémentation.

### 8.4 Suppression et archivage

- Les fidèles sont archivés plutôt que supprimés définitivement lorsque leur historique doit être conservé.
- Les événements peuvent être annulés ou archivés selon leur état.
- Les opérations financières liées ne sont pas supprimées silencieusement.
- Les opérations d'annulation ou de correction sont réservées aux permissions adéquates.

### 8.5 Données personnelles

- Collecter uniquement les informations nécessaires au fonctionnement.
- Limiter l'accès aux données personnelles et financières selon le rôle.
- Ne pas exposer les informations sensibles dans les logs ou messages d'erreur.
- Les données de démonstration doivent être fictives.
- Les données personnelles et contributions d'un fidèle ne doivent pas être accessibles à tous les rôles par défaut.

## 9. Exigences non fonctionnelles

### 9.1 UX et interface

- Interface mobile moderne, claire et cohérente.
- Navigation compréhensible.
- Formulaires adaptés à l'écran mobile.
- Validation et messages d'erreur utiles.
- Indicateurs de chargement.
- États vides.
- États d'erreur avec possibilité de réessayer.
- Confirmation des actions sensibles.
- Feedback après les opérations réussies.
- Prévention des doubles soumissions.
- Accessibilité raisonnable : contraste, tailles de texte, zones tactiles.

### 9.2 Performance

- Listes paginées.
- Requêtes API optimisées.
- Chargement des listes et statistiques sans bloquer l'interface.
- Éviter les appels réseau redondants.
- Afficher rapidement les états de chargement et d'erreur.

### 9.3 Sécurité

- Authentification.
- Autorisation serveur pour toutes les opérations protégées.
- Validation serveur.
- Transport HTTPS en environnement de production.
- Protection des tokens dans le stockage sécurisé mobile.
- Gestion de la déconnexion et de la session.
- Contrôle des accès aux données personnelles et financières.
- Ne pas inclure de secrets dans le repository.

### 9.4 Fiabilité

- Données persistées en base.
- Gestion des erreurs réseau et serveur.
- Les opérations financières évitent les doubles enregistrements lors des soumissions répétées.
- Les opérations critiques sont transactionnelles lorsque nécessaire.
- Les erreurs ne doivent pas laisser l'interface dans un état incohérent.

### 9.5 Maintenabilité

- Code organisé selon l'architecture validée.
- Modules séparés.
- Composants réutilisables lorsque cela apporte une réelle valeur.
- Conventions de nommage cohérentes.
- Tests des règles métier principales.
- Documentation d'installation et d'utilisation.

## 10. Parcours utilisateurs principaux

### Parcours A — Connexion

1. L'utilisateur ouvre l'application.
2. L'application vérifie la session existante.
3. Si nécessaire, l'utilisateur saisit ses identifiants.
4. Le backend vérifie les informations et renvoie la session/token ainsi que les informations de rôle.
5. L'application ouvre le dashboard adapté.
6. En cas d'échec, un message clair est affiché.

### Parcours B — Enregistrer un fidèle

1. Ouvrir le module Fidèles.
2. Rechercher ou consulter la liste.
3. Appuyer sur Ajouter.
4. Remplir les champs requis.
5. Soumettre le formulaire.
6. Le backend valide et enregistre.
7. L'application affiche la confirmation et le profil ou la liste mise à jour.

### Parcours C — Enregistrer une contribution

1. Ouvrir Finances / Contributions.
2. Appuyer sur Nouvelle contribution.
3. Choisir le type.
4. Sélectionner un fidèle ou choisir contribution anonyme.
5. Saisir montant, devise, date et mode de réception.
6. Associer éventuellement un événement.
7. Soumettre.
8. Le backend valide, enregistre et génère la référence.
9. L'application affiche le détail et, si prévu dans le flux, propose le reçu.

### Parcours D — Enregistrer une dépense

1. Ouvrir Finances / Dépenses.
2. Appuyer sur Nouvelle dépense.
3. Saisir libellé, catégorie, montant, devise et date.
4. Sélectionner le mode de paiement.
5. Associer éventuellement un événement et un justificatif.
6. Soumettre.
7. Le backend valide et enregistre.
8. La dépense apparaît dans la liste et les statistiques sont mises à jour.

### Parcours E — Créer un événement

1. Ouvrir Événements.
2. Appuyer sur Créer.
3. Saisir titre, type, dates, lieu et responsable.
4. Soumettre.
5. Le backend valide et enregistre.
6. L'événement apparaît dans la liste.
7. L'utilisateur peut ouvrir le détail et modifier les informations selon ses permissions.

### Parcours F — Consulter le dashboard

1. L'utilisateur se connecte.
2. Le dashboard charge les indicateurs correspondant à son rôle.
3. Il choisit éventuellement une période.
4. Les indicateurs et graphiques sont actualisés.
5. Il peut ouvrir une liste ou un détail depuis les sections récentes si le rôle le permet.

### Parcours G — Générer un rapport financier

1. Ouvrir Rapports.
2. Choisir Rapport financier.
3. Définir la période.
4. Confirmer les filtres éventuels.
5. L'application demande les données à l'API.
6. Le rapport est préparé et généré en PDF.
7. L'utilisateur ouvre, enregistre ou partage le fichier.

## 11. Critères de validation globale du MVP

Le MVP sera considéré comme fonctionnel lorsque :

- Les utilisateurs peuvent se connecter et se déconnecter.
- Les permissions sont effectivement contrôlées par le backend.
- Le CRUD et l'archivage des fidèles fonctionnent avec la base réelle.
- Le CRUD des événements fonctionne avec la base réelle.
- Les contributions sont enregistrées, consultées et filtrées.
- Les dépenses sont enregistrées, consultées et filtrées.
- Les recherches et filtres principaux fonctionnent via l'API.
- Le dashboard utilise des données réelles et respecte les rôles.
- Les totaux financiers sont exacts et séparés par devise.
- Un rapport financier PDF peut être généré et partagé.
- Les principaux cas d'erreur et validations sont traités.
- Les fonctionnalités essentielles sont testées.
- L'application Flutter est installable et fonctionne sur le téléphone de démonstration.
- Les données de démonstration sont reproductibles à l'aide des seeders.
- Les instructions du README permettent à un autre membre du groupe de démarrer le projet.

## 12. Données de démonstration

Le projet doit fournir des seeders de démonstration comprenant au minimum :

- Des comptes de démonstration pour les rôles principaux.
- Quelques fidèles fictifs.
- Quelques événements.
- Plusieurs contributions de types différents.
- Plusieurs dépenses.
- Des catégories financières.
- Des données réparties sur plusieurs dates pour rendre les filtres et graphiques démontrables.

Les identifiants de démonstration seront documentés dans le README. Les mots de passe de démonstration ne doivent jamais être utilisés en production.

## 13. Principes de réalisation

- Implémenter le MVP avant les fonctionnalités bonus.
- Respecter les documents d'architecture et les conventions du repository.
- Toute fonctionnalité déclarée terminée doit utiliser le backend réel.
- Ne pas laisser de mocks dans les flux fonctionnels finalisés, sauf mocks explicitement réservés aux tests.
- Ne pas inventer de comportement métier non documenté : signaler les ambiguïtés.
- Les changements doivent rester dans le périmètre du module demandé.
- Les tests et vérifications doivent être exécutés avant de déclarer une tâche terminée.
- L'agent doit fournir un résumé des fichiers modifiés, des fonctionnalités réalisées, des tests exécutés et des limites restantes.

## 14. Décisions à confirmer lors de la conception technique

Les points suivants sont volontairement à préciser dans les documents techniques avant ou pendant le bootstrap, sans remettre en cause le périmètre MVP :

- Nom officiel de la paroisse et identité visuelle.
- Nom définitif de l'application.
- Devise(s) initialement activée(s) et règles de formatage.
- Champs exacts du registre des fidèles.
- Gestion des groupes/mouvements : inclusion simple ou report.
- Permissions granulaires pour modification et annulation des opérations financières.
- Format des références générées.
- Catégories initiales de contributions et dépenses.
- Calcul des périodes et conventions de dates.
- Niveau exact de détail du rapport PDF.
- Hébergement et URL API de démonstration, si un backend distant est requis pour la présentation.

Ces décisions doivent être documentées et ne doivent pas être inventées silencieusement par l'agent.

---

**Fin du document — SFD Paroisse360, version 1.0**
