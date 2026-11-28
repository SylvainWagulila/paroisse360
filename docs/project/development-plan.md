# Paroisse360 — Plan de développement

**Fichier :** `docs/project/development-plan.md`  
**Version :** 1.0  
**Statut :** Plan de référence pour l'implémentation  
**Architecture :** Monorepo Laravel + Flutter

---

## 1. Objectif

Ce document définit les étapes de développement du projet Paroisse360, depuis l'initialisation du dépôt jusqu'à la livraison d'une application mobile fonctionnelle.

Il sert à :
- Organiser le travail de l'agent de développement.
- Définir les dépendances entre les modules.
- Éviter les modifications désordonnées.
- Faciliter les tests et les validations.
- Suivre l'avancement du projet.
- Garantir que le MVP reste dans le périmètre approuvé.

Les documents fonctionnels et techniques restent les références principales :

- `docs/functional/SFD.md`
- `docs/database/database.md`
- `docs/architecture/architecture.md`
- `docs/api/api-contract.md`
- `design_system.md` (emplacement réel à référencer dans le projet)

En cas de contradiction, l'agent doit signaler le problème avant de prendre une décision qui modifie le périmètre ou l'architecture.

---

## 2. Stratégie générale

Le développement suit une approche progressive :

1. Préparer le dépôt et l'environnement.
2. Construire le backend Laravel.
3. Vérifier les endpoints avec des tests.
4. Construire la structure Flutter.
5. Développer les interfaces avec des données temporaires si nécessaire.
6. Connecter progressivement Flutter à l'API réelle.
7. Tester les fonctionnalités intégrées.
8. Générer et vérifier l'APK Android.

### Principe fondamental

Le backend constitue la source de vérité pour les données, les permissions et les calculs métier.

Flutter est responsable de l'expérience utilisateur, de la navigation, de la validation ergonomique et de la présentation des données.

Aucune donnée métier définitive ne doit être codée en dur dans Flutter.

---

## 3. Phase 0 — Préparation du projet

### Objectif

Créer une base de travail propre et reproductible.

### Tâches

- Créer ou vérifier le dépôt GitHub.
- Mettre en place le monorepo `paroisse360/`.
- Ajouter les dossiers `backend/`, `frontend/`, `docs/` et `scripts/`.
- Ajouter les documents de référence.
- Créer `AGENTS.md`.
- Configurer `.gitignore`.
- Configurer `.editorconfig`.
- Préparer les scripts PowerShell nécessaires.
- Vérifier PHP, Composer, Laravel, Flutter, Dart et Git.

### Critères de validation

- La structure du dépôt est correcte.
- Les documents sont présents.
- Les outils nécessaires sont détectés.
- Le projet est versionné correctement.
- Aucun secret ou fichier temporaire n'est suivi par Git.

---

## 4. Phase 1 — Initialisation du backend

### Objectif

Mettre en place le socle technique Laravel.

### Tâches

- Créer le projet Laravel dans `backend/`.
- Configurer `.env` et `.env.example`.
- Configurer la connexion MySQL.
- Vérifier le fonctionnement des migrations.
- Installer Laravel Sanctum.
- Mettre en place les réponses JSON standardisées.
- Configurer les routes `/api/v1`.
- Préparer les tests automatisés.
- Configurer les permissions et rôles.

### Critères de validation

- Laravel démarre correctement.
- La connexion MySQL fonctionne.
- Les migrations s'exécutent.
- L'API répond correctement.
- Les routes protégées refusent les utilisateurs non authentifiés.
- Les erreurs sont retournées au format défini dans le contrat API.

---

## 5. Phase 2 — Modèle de données et sécurité

### Objectif

Construire une base de données fiable avant d'implémenter les fonctionnalités métier.

### Tâches

- Créer les migrations.
- Créer les modèles Eloquent et relations.
- Créer les rôles et permissions.
- Créer les catégories de contributions.
- Créer les catégories de dépenses.
- Créer les devises.
- Créer les paramètres de la paroisse.
- Mettre en place les journaux d'activité.
- Créer les seeders et factories.

### Ordre recommandé des entités

1. Utilisateurs et permissions.
2. Groupes de fidèles, si retenus.
3. Fidèles.
4. Événements.
5. Devises.
6. Catégories de contributions.
7. Contributions.
8. Catégories de dépenses.
9. Dépenses.
10. Paramètres de la paroisse.
11. Journaux d'activité.

### Critères de validation

- Toutes les migrations passent.
- Les relations sont cohérentes.
- Les clés étrangères fonctionnent.
- Les index essentiels sont présents.
- Les données de démonstration sont générées.
- Les opérations financières utilisent les précautions nécessaires pour préserver la cohérence des données.

---

## 6. Phase 3 — Authentification et gestion des utilisateurs

### Objectif

Sécuriser l'accès à l'application.

### Tâches backend

- Connexion.
- Déconnexion.
- Récupération de l'utilisateur connecté.
- Gestion des tokens.
- Modification du profil.
- Modification du mot de passe.
- Création des utilisateurs.
- Modification des utilisateurs.
- Activation et désactivation des comptes.
- Attribution des rôles.
- Application des permissions.

### Critères de validation

- Un utilisateur valide peut se connecter.
- Un utilisateur invalide est rejeté.
- Un compte désactivé ne peut pas accéder à l'application.
- La déconnexion révoque le token courant.
- Les permissions sont appliquées côté backend.
- Les tests d'authentification passent.

---

## 7. Phase 4 — Module des fidèles

### Objectif

Permettre la gestion du registre des fidèles.

### Tâches backend

- Liste paginée.
- Recherche.
- Filtres.
- Création.
- Consultation des détails.
- Modification.
- Archivage.
- Réactivation.

### Tâches frontend

- Écran de liste.
- Barre de recherche.
- Filtres.
- Formulaire de création.
- Formulaire de modification.
- Écran de détails.
- Confirmation d'archivage.
- États de chargement, erreur et liste vide.

### Critères de validation

- Les opérations CRUD fonctionnent.
- La recherche et les filtres fonctionnent.
- La pagination est correcte.
- L'archivage conserve les données.
- Les permissions sont respectées.

---

## 8. Phase 5 — Module des événements

### Objectif

Permettre la gestion des événements paroissiaux.

### Tâches backend

- Liste paginée.
- Recherche et filtres.
- Création.
- Consultation.
- Modification.
- Annulation.

### Tâches frontend

- Liste des événements.
- Affichage des détails.
- Formulaire de création.
- Formulaire de modification.
- Filtres par date et statut.
- Confirmation d'annulation.

### Critères de validation

- Les événements peuvent être créés et modifiés.
- Les dates sont validées.
- Les statuts sont cohérents.
- Les événements annulés sont identifiables.
- Les permissions sont respectées.

---

## 9. Phase 6 — Module des contributions

### Objectif

Enregistrer et consulter les contributions financières.

### Tâches backend

- Liste paginée.
- Recherche et filtres.
- Création.
- Consultation.
- Modification autorisée.
- Annulation contrôlée.
- Génération de références uniques.
- Traçabilité des opérations.

### Tâches frontend

- Liste des contributions.
- Formulaire d'enregistrement.
- Sélection du fidèle, si applicable.
- Sélection de la catégorie.
- Sélection de la devise.
- Sélection du moyen de paiement.
- Filtres par date, catégorie et devise.
- Consultation des détails.
- Annulation avec confirmation.

### Critères de validation

- Les montants sont correctement enregistrés.
- Les références sont uniques.
- Les contributions anonymes sont possibles.
- Les devises sont séparées.
- Les opérations annulées restent traçables.
- Les permissions sont respectées.

---

## 10. Phase 7 — Module des dépenses

### Objectif

Enregistrer et consulter les dépenses de la paroisse.

### Tâches backend

- Liste paginée.
- Recherche et filtres.
- Création.
- Consultation.
- Modification autorisée.
- Annulation contrôlée.
- Génération de références uniques.
- Traçabilité.

### Tâches frontend

- Liste des dépenses.
- Formulaire de création.
- Formulaire de modification.
- Sélection de catégorie.
- Sélection de devise.
- Sélection du moyen de paiement.
- Filtres par date et catégorie.
- Consultation des détails.
- Annulation avec confirmation.

### Critères de validation

- Les dépenses sont enregistrées correctement.
- Les références sont uniques.
- Les devises sont respectées.
- Les dépenses annulées sont exclues des totaux actifs.
- Les opérations sensibles sont traçables.

---

## 11. Phase 8 — Tableau de bord

### Objectif

Présenter une synthèse claire de la situation de la paroisse.

### Tâches backend

- Statistiques des fidèles.
- Statistiques des événements.
- Total des contributions.
- Total des dépenses.
- Solde par devise.
- Données des graphiques.
- Activités récentes.
- Événements à venir.

### Tâches frontend

- Cartes statistiques.
- Affichage des montants par devise.
- Graphiques.
- Activités récentes.
- Événements à venir.
- Filtres de période.
- États de chargement et absence de données.

### Critères de validation

- Les statistiques proviennent de l'API.
- Les montants sont exacts.
- Les devises ne sont pas mélangées.
- Les données respectent les permissions.
- Les filtres de période fonctionnent.

---

## 12. Phase 9 — Rapports financiers PDF

### Objectif

Permettre la génération de rapports financiers exploitables.

### Tâches backend

- Validation de la période.
- Calcul des contributions.
- Calcul des dépenses.
- Regroupement par catégorie.
- Calcul du solde.
- Génération du PDF.
- Retour du fichier avec les bons headers.

### Tâches frontend

- Écran de génération de rapport.
- Sélection de période.
- Sélection de devise.
- Option d'inclusion des détails.
- Téléchargement du PDF.
- Prévisualisation ou partage du fichier.

### Critères de validation

- Le rapport correspond aux données réelles.
- Les opérations annulées sont exclues des totaux.
- La devise est clairement indiquée.
- Les calculs sont exacts.
- Le PDF est lisible et partageable.
- Les permissions sont respectées.

---

## 13. Phase 10 — Intégration et tests complets

### Objectif

Vérifier le fonctionnement de bout en bout.

### Tâches

- Connecter tous les modules Flutter à l'API.
- Vérifier les contrats JSON.
- Tester les erreurs réseau.
- Tester les permissions.
- Tester les formulaires.
- Tester les recherches et filtres.
- Tester la pagination.
- Vérifier les calculs financiers.
- Tester la génération et le partage PDF.
- Corriger les problèmes d'intégration.
- Vérifier les performances sur l'émulateur Android.

### Critères de validation

- Les fonctionnalités principales fonctionnent avec les données du backend.
- Aucun module ne dépend de données fictives pour son fonctionnement normal.
- Les erreurs sont correctement gérées.
- Les permissions sont respectées.
- Les parcours principaux sont testés.

---

## 14. Phase 11 — Préparation et livraison Android

### Objectif

Produire une version Android installable et démontrable.

### Tâches

- Configurer le nom et l'identité de l'application.
- Configurer l'icône et le splash screen.
- Vérifier les permissions Android.
- Configurer l'environnement de production.
- Configurer l'URL de l'API accessible depuis les téléphones.
- Générer l'APK release.
- Installer l'APK sur les téléphones des membres du groupe.
- Vérifier le fonctionnement sur plusieurs appareils.
- Préparer les comptes de démonstration.
- Préparer les données de démonstration.

### Critères de validation

- L'APK est généré sans erreur.
- L'application s'installe sur les téléphones.
- La connexion au backend fonctionne.
- Les fonctionnalités principales sont accessibles.
- Les comptes de démonstration fonctionnent.
- L'application est prête pour la présentation.

---

## 15. Organisation des branches Git

Utiliser une branche principale stable et des branches de travail courtes.

Branches proposées :

```text
main
develop

feature/backend-foundation
feature/backend-auth
feature/backend-members
feature/backend-events
feature/backend-contributions
feature/backend-expenses
feature/backend-dashboard
feature/backend-reports

feature/flutter-foundation
feature/flutter-auth
feature/flutter-members
feature/flutter-events
feature/flutter-contributions
feature/flutter-expenses
feature/flutter-dashboard
feature/flutter-reports

fix/*
```

Règles :
- Ne pas développer directement sur `main`.
- Chaque module doit être développé dans une branche dédiée.
- Les fonctionnalités validées sont fusionnées dans `develop`.
- `main` doit rester stable et livrable.
- Les commits doivent être explicites et cohérents.

Exemples :

```text
feat(backend): implement authentication
feat(members): add member CRUD
feat(contributions): add contribution management
fix(auth): handle expired tokens
docs: update API contract
```

---

## 16. Règles de travail pour l'agent de développement

L'agent doit respecter les règles suivantes :

1. Lire `AGENTS.md` avant toute intervention.
2. Consulter les documents de référence concernés.
3. Respecter strictement le MVP.
4. Ne pas ajouter de fonctionnalités non demandées.
5. Ne pas modifier plusieurs modules sans nécessité.
6. Ne pas réécrire une architecture déjà validée sans justification.
7. Réutiliser les composants et conventions existants.
8. Ne pas inventer les décisions métier manquantes.
9. Écrire des tests pour les fonctionnalités importantes.
10. Vérifier les migrations avant de les considérer comme terminées.
11. Ne pas modifier les fichiers `.env` réels sans instruction.
12. Ne jamais exposer de secrets dans Git.
13. Documenter les décisions techniques importantes.
14. Signaler les blocages plutôt que contourner les spécifications.

### Rapport obligatoire après chaque étape

L'agent doit fournir :

- Objectif de l'étape.
- Fichiers créés.
- Fichiers modifiés.
- Fonctionnalités implémentées.
- Tests exécutés et résultats.
- Problèmes rencontrés.
- Décisions prises.
- Points restant à traiter.
- Commandes permettant de vérifier le travail.

---

## 17. Priorités et gestion des blocages

L'ordre général doit être respecté, mais certaines tâches frontend peuvent être préparées pendant le développement backend lorsque cela ne crée pas de dépendance artificielle.

Exemple : les écrans peuvent être construits avec des données temporaires pendant que les endpoints sont développés.

Cependant :
- Les données temporaires doivent être clairement isolées.
- Elles ne doivent pas devenir la source de vérité.
- L'intégration réelle doit remplacer les mocks.
- Les tests doivent vérifier le comportement avec l'API réelle.

Si une étape dépend d'une décision non confirmée, l'agent doit :
1. Identifier la décision manquante.
2. Expliquer son impact.
3. Proposer une option raisonnable si nécessaire.
4. Attendre validation lorsque la décision change le modèle métier ou le périmètre.

---

## 18. Définition de terminé (Definition of Done)

Une fonctionnalité n'est considérée comme terminée que si :

- Elle respecte le SFD.
- Elle respecte l'architecture.
- Elle respecte le contrat API.
- Les validations sont implémentées.
- Les permissions sont appliquées.
- Les états de chargement, erreur et absence de données sont gérés.
- Les tests pertinents passent.
- Aucun changement hors périmètre n'a été introduit.
- Les modifications sont documentées.
- L'agent a fourni son rapport de fin.

Une fonctionnalité visuellement terminée, mais utilisant encore des données fictives sans intégration prévue, ne doit pas être déclarée complètement terminée.

---

## 19. Fonctionnalités explicitement exclues du MVP

L'agent ne doit pas ajouter spontanément :

- Synchronisation hors ligne complète.
- Espace personnel des fidèles.
- Paiement Mobile Money réel.
- QR codes.
- Notifications push.
- Gestion avancée des présences.
- Gestion multi-paroisses.
- Comptabilité avancée et budgets.
- Gestion des sacrements.
- Fonctionnalités basées sur l'intelligence artificielle.

Ces fonctionnalités pourront faire l'objet d'une évolution future après validation du MVP.

---

## 20. Critère final de réussite

Paroisse360 est considéré comme livré lorsque :

1. Le backend Laravel est fonctionnel.
2. L'API REST est sécurisée.
3. L'application Flutter est connectée à l'API.
4. Les modules du MVP sont opérationnels.
5. Les données sont persistées dans MySQL.
6. Les rôles et permissions sont appliqués.
7. Les statistiques sont cohérentes.
8. Les rapports PDF sont générés correctement.
9. Les tests essentiels passent.
10. L'APK est installable et utilisable sur les téléphones des membres du groupe.
11. Chaque membre du groupe maîtrise sa contribution et peut l'expliquer pendant la présentation.

---

**Fin du document — Plan de développement Paroisse360 v1.0**