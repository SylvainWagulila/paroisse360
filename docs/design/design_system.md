# DESIGN_SYSTEM.md — Paroisse360 (Flutter MVP)

---

## 1. Direction Artistique & Identité Visuelle

### 1.1 Signature Visuelle : « Néobanque Institutionnelle & Clarté Féutrée »

L'interface de **Paroisse360** repose sur une architecture visuelle **bicolore à contraste maîtrisé** (Dual-Surface Hybrid UI) inspirée des applications financières modernes :

* **Zone Supérieure (Cockpit Analytique & Identité) :** Un fond dégradé profond bleu pétrole / ardoise nuit (`#112A3B` → `#1E4660`) qui ancre la navigation, met en valeur les indicateurs clés (KPIs), les courbes financières et la synthèse des soldes par devise. Les conteneurs y adoptent un traitement **glassmorphique sombre** (verre dépoli translucide avec bordure lumineuse fine de `1px`).
* **Zone Inférieure (Feuille de Travail & Listes Métier) :** Une surface flottante claire de type **brume glacée / periwinkle dépoli** (`#DCE3EC` → `#CFD8E4`) aux angles fortement arrondis (`28dp`), suspendue au-dessus de la barre de navigation. Cette séparation crée une hiérarchie immédiate entre la *vision macro* (en haut) et l'*action opérationnelle* (listes de fidèles, écritures comptables, événements en bas).

### 1.2 Densité d'Information & Traitement de la Lumière

* **Densité modérée et respirante :** Chaque donnée financière ou administrative est isolée dans un conteneur dédié avec des marges internes généreuses (`16dp` à `20dp`) pour éviter toute surcharge cognitive lors de la saisie sur mobile.
* **Lumière directionnelle subtile :** L'éclairage provient du centre-haut de l'écran via un halo radial doux (`#23506E` à 35 % d'opacité) sur le fond sombre, tandis que les cartes claires utilisent des ombres portées diffuses très basses (`#091924` à 18 %) plutôt que des bordures lourdes.

### 1.3 Règles d'Or Visuelles (Non-Négociables)

1. **Ségrégation stricte des devises :** Conformément au SFD, deux devises différentes (ex. `USD` et `CDF`) ne sont **jamais** additionnées dans un même composant. Chaque carte KPI ou barre de solde affiche explicitement le code ISO de la devise (`USD`, `CDF`, `EUR`) ou propose un sélecteur de bascule dédié.


2. **Alignement tabulaire systématique :** Tout chiffre (montant, référence `#REF-0042`, effectif de fidèles, date) utilise `FontFeature.tabularFigures()` afin de garantir un alignement vertical parfait dans les listes et tableaux.
3. **Hiérarchie par le contraste de surface :** Les actions principales globales (ex. *Nouvelle contribution*, *Générer rapport PDF*) utilisent la pilule signature **Pastel Iridescent** (`#D6E0EC` → `#E7D6EF`) sur fond sombre, tandis que les actions contextuelles dans les listes claires utilisent la pilule **Ambre Chaud** (`#E2B368`) ou le **Bleu Pétrole Profond** (`#122B3C`).
4. **Sobriété des indicateurs de flux :** Les recettes (dîmes, offrandes, dons) et dépenses ne sont jamais surchargées de texte ; elles sont identifiées au premier regard par une flèche directionnelle vectorielle (`↙` vert menthe pour entrée, `↗` corail pour sortie) associée à un montant coloré ou neutre à fort contraste.

---

## 2. Design Tokens : Palette de Couleurs

### 2.1 Couleurs de Marque & Accents

| Token | Code HEX | Rôle & Usage UI |
| --- | --- | --- |
| `primary` | `#16354B` | Bleu pétrole profond ; couleur dominante des surfaces sombres et boutons primaires sur fond clair. |
| `primaryLight` | `#265372` | Bleu ardoise lumineux ; survols, fonds de cartes glassmorphiques actifs, halo supérieur. |
| `primaryDark` | `#0E2231` | Bleu nuit abyssal ; fond de barre système, ombres profondes, texte fort sur fond clair. |
| `secondary` | `#63849C` | Bleu gris institutionnel ; icônes secondaires, éléments graphiques inactifs. |
| `accent` | `#E2B368` | Or / Ambre doux (pilule *Pay Now*) ; actions rapides contextuelles, mise en avant d'objectifs de collecte. |
| `ctaIridescentStart` | `#D6E0EC` | Début du dégradé de la pilule d'action principale flottante (ex. *Nouvelle contribution*). |
| `ctaIridescentEnd` | `#E7D6EF` | Fin du dégradé lavande poudré de la pilule d'action principale flottante. |

### 2.2 Surfaces & Arrière-Plans

| Token | Code HEX | Rôle & Usage UI |
| --- | --- | --- |
| `background` | `#122D40` | Fond d'écran principal (base du dégradé `#112A3B` → `#1E4660` → `#132E41`). |
| `surfaceGlass` | `#234862` | Conteneurs translucides sur fond sombre (cartes KPI, barre de solde, filtres actifs) — Opacité `0.68`. |
| `surfaceGlassElevated` | `#2B5675` | Tooltip de graphique, modales sombres, boutons icônes d'AppBar — Opacité `0.85`. |
| `surfaceLight` | `#DCE3EC` | Feuille de travail flottante inférieure et cartes de grille claires (dégradé subtil vers `#CFD8E4`). |
| `surfaceLightCard` | `#E8EDF4` | Cartes internes ou champs de saisie posés sur `surfaceLight`. |
| `surfaceInputDark` | `#1C3D54` | Champs de formulaire en mode sombre (écran de connexion). |

### 2.3 Textes & Icônes

| Token | Code HEX | Rôle & Usage UI |
| --- | --- | --- |
| `textOnDarkPrimary` | `#FFFFFF` | Titres d'écrans, montants KPI, valeurs de graphiques, onglet actif de navigation. |
| `textOnDarkSecondary` | `#9BB3C6` | Sous-titres d'accueil, dates sur tooltip, libellés de axes de graphiques. |
| `textOnDarkMuted` | `#6F8B9F` | Onglets de navigation inactifs, placeholders sur fond sombre, séparateurs textuels. |
| `textPrimary` | `#122B3C` | Titres sur feuille claire, noms des fidèles, libellés de dépenses, montants principaux sur fond clair. |
| `textSecondary` | `#526677` | Sous-titres métier (rôle, mode de réception, référence `#REF`), descriptions d'événements. |
| `textMuted` | `#7E8F9F` | En-têtes de colonnes (*Fidèles & Opérations*, *Montant*), dates secondaires, champs vides. |
| `textOnAccent` | `#FFFFFF` | Texte sur pilule ambre (`#E2B368`) ou badge sémantique plein. |

### 2.4 Bordures & Séparateurs

| Token | Code HEX | Rôle & Usage UI |
| --- | --- | --- |
| `borderGlass` | `#FFFFFF` (14%) | Contour lumineux `1px` (`0x24FFFFFF`) entourant toutes les cartes sur fond sombre. |
| `borderLightSubtle` | `#C2CDD9` | Bordure fine `1px` des champs de saisie et cartes secondaires sur fond clair. |
| `borderFocus` | `#4A8DB7` | Contour `1.5px` des champs actifs en cours de saisie. |
| `dividerDark` | `#FFFFFF` (15%) | Séparateur vertical dans les barres de solde (`Wallet Balance |
| `dividerLight` | `#CBD5E1` | Séparateur horizontal discret entre les lignes d'une liste sur feuille claire. |

### 2.5 Couleurs Sémantiques (Contextualisées Paroisse360)

| Rôle Métier | Couleur Principale (`main`) | Fond Pastel (`bgSubtle`) | Usage dans Paroisse360 |
| --- | --- | --- | --- |
| `success` | `#2E9E66` (sur clair) / `#4CD08D` (sur sombre) | `#D6EFE2` | Contributions (dîmes, offrandes, dons), statut fidèle **Actif**, événement **Terminé**, validation réussie. |
| `error` | `#D9534F` (sur clair) / `#F07167` (sur sombre) | `#F9DFDD` | Dépenses / sorties de caisse, opérations **Annulées**, erreurs de formulaire ou réseau. |
| `warning` | `#D4943A` (sur clair) / `#E8B86B` (sur sombre) | `#F9EEDB` | Événement **Planifié**, action en attente, alerte de seuil ou confirmation sensible. |
| `info` | `#2B709E` (sur clair) / `#63B3ED` (sur sombre) | `#D9EAF7` | Événement **En cours**, statut fidèle **Archivé** (neutre institutionnel), filtres actifs. |

---

## 3. Typographie & Hiérarchie de l'Information

### 3.1 Police Recommandée

* **Famille principale :** **`Plus Jakarta Sans`** (via `google_fonts`), qui reproduit exactement les terminaisons géométriques ouvertes et la lisibilité des chiffres visibles sur la maquette.
* **Fallback système :** `Inter`, `SF Pro Display`, `Roboto`.

### 3.2 Échelle Typographique Complète

| Style (`TextTheme`) | Taille (`sp`) | Graisse (`FontWeight`) | Hauteur de ligne (`height`) | Espacement (`letterSpacing`) | Usage Type |
| --- | --- | --- | --- | --- | --- |
| `displayLarge` | `28.0` | `w700` (Bold) | `1.15` | `-0.6` | Solde net principal du Dashboard, KPI majeur. |
| `headlineMedium` | `22.0` | `w600` (SemiBold) | `1.25` | `-0.4` | Titres d'écrans dans l'AppBar (*Dashboard*, *Fidèles*). |
| `titleLarge` | `18.0` | `w600` (SemiBold) | `1.30` | `-0.2` | Titres de sections (*Dernières opérations*, *Événements*). |
| `titleMedium` | `15.0` | `w600` (SemiBold) | `1.35` | `-0.1` | Nom d'un fidèle en liste, libellé d'opération, montant en liste. |
| `bodyLarge` | `14.0` | `w400` (Regular) | `1.45` | `0.0` | Corps de texte, descriptions d'événements, notes. |
| `bodyMedium` | `13.0` | `w500` (Medium) | `1.40` | `0.0` | Libellés de navigation, boutons secondaires, valeurs de barres. |
| `labelMedium` | `12.0` | `w500` (Medium) | `1.30` | `0.1` | En-têtes de colonnes, badges de statut, dates de cartes. |
| `caption` (`bodySmall`) | `11.0` | `w400` (Regular) | `1.25` | `0.2` | Références `#CTR-2026-014`, axes de graphiques, horodatages. |

### 3.3 Règles d'Affichage des Montants & Devises

* **Tabular Figures obligatoires :** Tout `TextStyle` affichant un montant doit intégrer `fontFeatures: [FontFeature.tabularFigures()]`.
* **Formatage par devise :**
* **USD / EUR :** Symbole ou code suivi d'un espace insécable, séparateur de milliers par espace, 2 décimales (ex. `$ 1 500,50` ou `1 500,50 USD`).
* **CDF (Franc Congolais) :** Entier sans décimales superflues lorsque nulles, suivi du code ISO (ex. `245 000 CDF`).


* **Règle d'or multi-devises :** Si la paroisse enregistre des opérations en `USD` et en `CDF`, l'interface affiche un sélecteur de devise (`[ USD | CDF ]`) sur le Dashboard et les rapports afin de ne **jamais** agréger deux devises ensemble.



---

## 4. Système d'Espacement, Grille & Rayons

### 4.1 Grille & Constantes d'Espacement (Base `4dp` / `8dp`)

* `spaceXS` : `4.0 dp` (écart entre icône de flèche et sous-titre, point indicateur sous onglet).
* `spaceSM` : `8.0 dp` (écart entre éléments compacts, padding interne des badges).
* `spaceMD` : `12.0 dp` (espacement vertical entre les lignes d'une liste, gap entre deux cartes de grille).
* `spaceLG` : `16.0 dp` (`screenPadding` latéral standard, padding interne des cartes standards).
* `spaceXL` : `20.0 dp` (`cardPadding` des grandes cartes KPI et de la feuille flottante).
* `space2XL` : `24.0 dp` (séparation entre les blocs majeurs d'un écran).

### 4.2 Rayons d'Arrondi (`BorderRadius`)

| Composant | Rayon (`dp`) | Justification Visuelle |
| --- | --- | --- |
| Feuille flottante principale (`surfaceLight`) | `28.0` | Signature organique visible sur la moitié basse de l'écran d'accueil. |
| Cartes KPI & Cartes de grille (`Bills due`) | `22.0` | Douceur visuelle cohérente avec les écrans modernes sans angles vifs. |
| Bouton CTA Iridescent flottant & Modales | `22.0` | Aspect pilule large tactile et accueillante. |
| Barres de synthèse (`Wallet Balance`) & Inputs | `16.0` | Structure nette et alignée pour les champs de formulaire et filtres. |
| Tooltip de graphique & Avatars carrés arrondis | `12.0` | Contraste subtil entre conteneur d'info et élément parent. |
| Badges de statut, Chips & Pilule *Pay Now* | `20.0` (Stadium) | Forme pilule intégrale (`BorderRadius.circular(999)`). |
| Avatars de liste & Boutons d'AppBar | `999.0` (Cercle) | Forme parfaitement circulaire (`40x40dp`). |

---

## 5. Élévation, Ombres & Contours

L'esthétique de la maquette n'utilise **pas** d'ombres Material standard grises (`elevation: 2` interdit). Elle repose sur deux mécanismes précis :

1. **Sur fond sombre (`background` `#122D40`) :**
* **Zéro ombre portée noire**, remplacée par un **contour lumineux translucide** (`Border.all(color: Color(0x24FFFFFF), width: 1.0)`) et un flou d'arrière-plan léger (`BackdropFilter` `sigmaX: 12, sigmaY: 12` sur les overlays et tooltips).


2. **Sur les surfaces claires flottantes (`surfaceLight` `#DCE3EC`) :**
* **Ombre ambiante profonde teintée pétrole :**
```dart
BoxShadow(
  color: Color(0x33081824), // Bleu nuit à 20% d'opacité
  blurRadius: 24.0,
  spreadRadius: -4.0,
  offset: Offset(0, 12),
)

```


* **Micro-ombre de carte interne (sur fond clair) :**
```dart
BoxShadow(
  color: Color(0x140E2231), // 8% d'opacité
  blurRadius: 12.0,
  spreadRadius: 0.0,
  offset: Offset(0, 4),
)

```





---

## 6. Catalogue des Composants UI (Contextualisé Paroisse360)

### 6.1 Navigation

* **`ParoisseAppBar` :**
* Hauteur : `64dp` (hors barre d'état). Fond transparent laissant apparaître le dégradé supérieur.
* Gauche : Avatar utilisateur (`40x40dp`, `radius: 12dp` avec bordure blanche `1.5px`) ou bouton retour circulaire (`40x40dp`, fond `surfaceGlass`, icône blanche `20dp`) + Titre (`headlineMedium` blanc).
* Droite : Bouton d'action circulaire (`40x40dp`, fond `surfaceGlass`, bordure `borderGlass`) pour la recherche, les filtres (avec pastille badge ambre si filtre actif) ou la déconnexion.


* **`ParoisseBottomNav` (Signature Maquette) :**
* Hauteur : `64dp`, posée directement sur le fond sombre `#122D40`.
* **Style exclusivement typographique** (sans icônes encombrantes, fidèle aux onglets *Home / Dashboard / Profile* de l'image) : 3 à 4 entrées selon les permissions du rôle (ex. `Accueil`, `Fidèles`, `Finances`, `Événements`).
* **État Actif :** Texte `#FFFFFF` (`13sp`, `w600`) + point circulaire lumineux blanc (`4x4dp`) centré `6dp` sous le texte.
* **État Inactif :** Texte `#88A2B5` (`13sp`, `w400`), zone tactile garantie de `48dp` de hauteur.


* **`ParoisseTabBar` (Sous-navigation Finances : Contributions / Dépenses) :**
* Conteneur pilule `surfaceGlass` (`height: 44dp`, `radius: 16dp`, padding `4dp`).
* Onglet sélectionné : pilule blanche `#FFFFFF` avec texte `#122B3C` (`w600`). Onglet inactif : transparent avec texte `#9BB3C6`.



### 6.2 Dashboard & Data Viz

* **Sélecteur de Période & Devise :**
* Ligne horizontale sous l'AppBar : Chips translucides (`Ce mois`, `Mois préc.`, `Année`, `Personnalisé`) + sélecteur segmenté compact `USD | CDF` à droite.


* **Carte KPI Principale (`ParoisseKpiCard`) :**
* Fond `surfaceGlass`, `radius: 22dp`, bordure `borderGlass`, padding `18dp`.
* Affiche l'icône métier dans un cercle translucide (`32dp`), le libellé (`labelMedium` `#9BB3C6`), la valeur en `displayLarge` (`#FFFFFF`, chiffres tabulaires) et une variation ou sous-métrique (ex. `+12 nouveaux ce mois` ou `Solde net : Recettes - Dépenses`).


* **Graphique d'Évolution (`ParoisseSplineChart`) :**
* Courbe lissée (Bezier cubique), épaisseur `2.5dp`, couleur `#FFFFFF` avec dégradé vertical sous la courbe (`#FFFFFF` à 18 % → `0%`).
* Pour comparer **Recettes vs Dépenses** sur la période : courbe principale blanche (`Recettes`) et courbe secondaire en pointillés ambre doux `#E2B368` (`Dépenses`).
* **Interaction tactile :** Ligne verticale pointillée blanche (`strokeWidth: 1.2`), point actif double cercle (`6dp` blanc plein + `14dp` blanc 25%), surmonté d'une bulle flottante `surfaceGlassElevated` (`radius: 12dp`) affichant le montant exact et la date.


* **Barre de Synthèse (`ParoisseBalanceStrip`) :**
* Reproduit le composant `Wallet Balance | $ 1500,50` : conteneur `height: 50dp`, `radius: 16dp`, fond `surfaceGlass`, divisé en deux par `dividerDark` (`1px`). Affiche `Résultat Net (USD)` à gauche et le montant en gras blanc à droite.



### 6.3 Listes & Cartes Métier (Sur Feuille Flottante `surfaceLight`)

* **Carte Fidèle (`FideleListTile`) :**
* Hauteur min `68dp`, séparateur `dividerLight` (sauf dernier élément).
* Gauche : Avatar circulaire `42x42dp` (photo ou initiales sur fond `#C5D3E2` texte `#122B3C` `w600`).
* Centre : Nom complet (`titleMedium` `#122B3C`) + ligne secondaire avec ID membre (`#MBR-0104`, `caption` `#526677`) et téléphone.
* Droite : Badge pilule `Actif` (`bgSubtle: #D6EFE2`, texte `#2E9E66`) ou `Archivé` (`bgSubtle: #D9EAF7`, texte `#2B709E`).


* **Ligne Financière (`TransactionRow` — Contribution ou Dépense) :**
* Reproduit exactement la liste *Statistics* de l'écran 1.
* Gauche : Icône catégorie dans un cercle `40x40dp` (`#E8EDF4` avec bordure `#CBD5E1`).
* Centre : Nom du fidèle (ou *Contribution anonyme*) / Libellé de dépense (`titleMedium` `#122B3C`) ; sous-ligne avec flèche directionnelle (`↙` vert `#2E9E66` pour contribution, `↗` rouge `#D9534F` pour dépense) + catégorie & mode (`Dîme • Mobile Money`).
* Droite : Montant aligné à droite en `titleMedium` (`w700` tabulaire) + code devise (`USD` / `CDF`) et date compacte en dessous.


* **Carte Événement (`EventGridCard` — Inspirée des cartes `Bills due`) :**
* Grille 2 colonnes (`gap: 12dp`) ou carte pleine largeur sur fond `surfaceLightCard` (`#E8EDF4`), `radius: 22dp`, padding `16dp`.
* Haut : Badge icône catégorie (`36x36dp`) à gauche + Badge statut à droite (`Planifié` ambre, `En cours` bleu info, `Terminé` vert, `Annulé` rouge).
* Milieu : Titre de l'événement (`titleMedium` `#122B3C`, max 2 lignes) + Lieu (`caption` `#526677`).
* Bas : Date/heure (`13 Août • 09:00`) à gauche + objectif ou total collecté en gras à droite.



### 6.4 Formulaires & Actions

* **Champs de Texte (`ParoisseTextField`) :**
* Hauteur minimale `52dp` (zone tactile > `48dp`), `radius: 16dp`.
* Fond `#E8EDF4` (sur feuille claire) ou `#1C3D54` (sur fond sombre).
* Label flottant ou supérieur clair, message d'erreur explicite sous le champ en `#D9534F` (`12sp`).


* **Boutons & Zones Tactiles (`minHeight: 48dp`) :**
* **`PrimaryIridescentButton` :** Hauteur `54dp`, `radius: 22dp`, dégradé linéaire `#D6E0EC` → `#E7D6EF`, texte `#122B3C` (`15sp`, `w600`) + icône circulaire à gauche (style *Send Money* de l'écran 2). Utilisé pour l'action principale flottante en bas d'écran.
* **`PrimaryDarkButton` :** Hauteur `50dp`, `radius: 16dp`, fond `#16354B`, texte `#FFFFFF` (`w600`). Utilisé pour soumettre un formulaire sur fond clair.
* **`AccentPillButton` :** Hauteur `32dp` (avec `minWidth: 48dp` et hit-test élargi à `48dp`), `radius: 999dp`, fond `#E2B368`, texte `#FFFFFF` (`12sp`, `w600`, style *Pay Now*).
* **`DestructiveButton` :** Fond `#F9DFDD`, bordure `#D9534F`, texte `#D9534F` (pour annulation traçable d'opération ou archivage).
* **Protection anti-double soumission :** Tous les boutons de validation intègrent un état `isLoading` qui désactive immédiatement le clic et remplace le label par un `CircularProgressIndicator` (`20x20dp`, `strokeWidth: 2.2`).



### 6.5 États Système (Exigences SFD)

* **Chargement (`ParoisseShimmer`) :** Squelettes reprenant exactement les rayons (`22dp` / `16dp`) avec animation de balayage `#1E4660` → `#2C5E80` sur zone sombre et `#CFD8E4` → `#E8EDF4` sur zone claire.
* **État Vide (`ParoisseEmptyState`) :** Conteneur centré avec icône vectorielle dans un cercle translucide (`64dp`), titre explicite (*« Aucune contribution sur cette période »*), sous-titre explicatif et bouton d'action (*Réinitialiser les filtres* ou *Ajouter*) si le rôle le permet.


* **État d'Erreur (`ParoisseErrorState`) :** Carte bordée `error` (`#D9534F`) avec message humain (sans fuite technique), accompagnée obligatoirement d'un bouton **`Réessayer`** (`48dp` min).
* **Modale de Confirmation & `SnackBar` :** BottomSheet (`radius: 28dp`, fond `surfaceLight`) pour confirmer les actions sensibles (archivage fidèle, annulation d'opération financière) ; `SnackBar` flottant (`radius: 14dp`, fond `#16354B` avec bordure gauche sémantique `4dp` verte ou rouge) pour le feedback immédiat.

---

## 7. Architecture Technique Flutter (`lib/core/theme/`)

### 7.1 Arborescence des Fichiers

```text
lib/
└── core/
    └── theme/
        ├── app_colors.dart       # Palette complète + ThemeExtension sémantique
        ├── app_typography.dart   # Plus Jakarta Sans + Tabular Figures
        ├── app_dimensions.dart   # Espacements, Rayons, Ombres & Bordures
        └── app_theme.dart        # ThemeData Material 3 global prêt à l'emploi

```

### 7.2 `lib/core/theme/app_colors.dart`

```dart
import 'package:flutter/material.dart';

abstract final class AppColors {
  // Marque & Accents
  static const Color primary = Color(0xFF16354B);
  static const Color primaryLight = Color(0xFF265372);
  static const Color primaryDark = Color(0xFF0E2231);
  static const Color secondary = Color(0xFF63849C);
  static const Color accent = Color(0xFFE2B368);

  // Dégradé CTA Iridescent Signature
  static const Color ctaIridescentStart = Color(0xFFD6E0EC);
  static const Color ctaIridescentEnd = Color(0xFFE7D6EF);

  // Surfaces Sombres (Cockpit)
  static const Color background = Color(0xFF122D40);
  static const Color backgroundTop = Color(0xFF112A3B);
  static const Color backgroundGlow = Color(0xFF1E4660);
  static const Color surfaceGlass = Color(0xAD234862); // ~68% opacité
  static const Color surfaceGlassElevated = Color(0xD92B5675); // ~85% opacité
  static const Color surfaceInputDark = Color(0xFF1C3D54);

  // Surfaces Claires (Feuille de travail flottante)
  static const Color surfaceLight = Color(0xFFDCE3EC);
  static const Color surfaceLightBottom = Color(0xFFCFD8E4);
  static const Color surfaceLightCard = Color(0xFFE8EDF4);

  // Textes sur fond sombre
  static const Color textOnDarkPrimary = Color(0xFFFFFFFF);
  static const Color textOnDarkSecondary = Color(0xFF9BB3C6);
  static const Color textOnDarkMuted = Color(0xFF6F8B9F);

  // Textes sur fond clair
  static const Color textPrimary = Color(0xFF122B3C);
  static const Color textSecondary = Color(0xFF526677);
  static const Color textMuted = Color(0xFF7E8F9F);
  static const Color textOnAccent = Color(0xFFFFFFFF);

  // Bordures & Séparateurs
  static const Color borderGlass = Color(0x24FFFFFF);
  static const Color borderLightSubtle = Color(0xFFC2CDD9);
  static const Color borderFocus = Color(0xFF4A8DB7);
  static const Color dividerDark = Color(0x26FFFFFF);
  static const Color dividerLight = Color(0xFFCBD5E1);

  // Sémantique Métier Paroisse360
  static const Color success = Color(0xFF2E9E66);
  static const Color successOnDark = Color(0xFF4CD08D);
  static const Color successBgSubtle = Color(0xFFD6EFE2);

  static const Color error = Color(0xFFD9534F);
  static const Color errorOnDark = Color(0xFFF07167);
  static const Color errorBgSubtle = Color(0xFFF9DFDD);

  static const Color warning = Color(0xFFD4943A);
  static const Color warningOnDark = Color(0xFFE8B86B);
  static const Color warningBgSubtle = Color(0xFFF9EEDB);

  static const Color info = Color(0xFF2B709E);
  static const Color infoOnDark = Color(0xFF63B3ED);
  static const Color infoBgSubtle = Color(0xFFD9EAF7);

  // Dégradés prêts à l'emploi
  static const LinearGradient screenBackgroundGradient = LinearGradient(
    begin: Alignment.topLeft,
    end: Alignment.bottomRight,
    colors: [backgroundTop, backgroundGlow, background],
    stops: [0.0, 0.45, 1.0],
  );

  static const LinearGradient lightSheetGradient = LinearGradient(
    begin: Alignment.topCenter,
    end: Alignment.bottomCenter,
    colors: [surfaceLight, surfaceLightBottom],
  );

  static const LinearGradient iridescentCtaGradient = LinearGradient(
    begin: Alignment.centerLeft,
    end: Alignment.centerRight,
    colors: [ctaIridescentStart, ctaIridescentEnd],
  );
}

@immutable
class ParoisseSemanticColors extends ThemeExtension<ParoisseSemanticColors> {
  final Color income;
  final Color incomeBg;
  final Color expense;
  final Color expenseBg;
  final Color pending;
  final Color pendingBg;
  final Color archived;
  final Color archivedBg;
  final Color glassSurface;
  final Color glassBorder;
  final Color lightSheetSurface;

  const ParoisseSemanticColors({
    required this.income,
    required this.incomeBg,
    required this.expense,
    required this.expenseBg,
    required this.pending,
    required this.pendingBg,
    required this.archived,
    required this.archivedBg,
    required this.glassSurface,
    required this.glassBorder,
    required this.lightSheetSurface,
  });

  static const ParoisseSemanticColors standard = ParoisseSemanticColors(
    income: AppColors.success,
    incomeBg: AppColors.successBgSubtle,
    expense: AppColors.error,
    expenseBg: AppColors.errorBgSubtle,
    pending: AppColors.warning,
    pendingBg: AppColors.warningBgSubtle,
    archived: AppColors.info,
    archivedBg: AppColors.infoBgSubtle,
    glassSurface: AppColors.surfaceGlass,
    glassBorder: AppColors.borderGlass,
    lightSheetSurface: AppColors.surfaceLight,
  );

  @override
  ParoisseSemanticColors copyWith({
    Color? income,
    Color? incomeBg,
    Color? expense,
    Color? expenseBg,
    Color? pending,
    Color? pendingBg,
    Color? archived,
    Color? archivedBg,
    Color? glassSurface,
    Color? glassBorder,
    Color? lightSheetSurface,
  }) {
    return ParoisseSemanticColors(
      income: income ?? this.income,
      incomeBg: incomeBg ?? this.incomeBg,
      expense: expense ?? this.expense,
      expenseBg: expenseBg ?? this.expenseBg,
      pending: pending ?? this.pending,
      pendingBg: pendingBg ?? this.pendingBg,
      archived: archived ?? this.archived,
      archivedBg: archivedBg ?? this.archivedBg,
      glassSurface: glassSurface ?? this.glassSurface,
      glassBorder: glassBorder ?? this.glassBorder,
      lightSheetSurface: lightSheetSurface ?? this.lightSheetSurface,
    );
  }

  @override
  ParoisseSemanticColors lerp(
    ThemeExtension<ParoisseSemanticColors>? other,
    double t,
  ) {
    if (other is! ParoisseSemanticColors) return this;
    return ParoisseSemanticColors(
      income: Color.lerp(income, other.income, t)!,
      incomeBg: Color.lerp(incomeBg, other.incomeBg, t)!,
      expense: Color.lerp(expense, other.expense, t)!,
      expenseBg: Color.lerp(expenseBg, other.expenseBg, t)!,
      pending: Color.lerp(pending, other.pending, t)!,
      pendingBg: Color.lerp(pendingBg, other.pendingBg, t)!,
      archived: Color.lerp(archived, other.archived, t)!,
      archivedBg: Color.lerp(archivedBg, other.archivedBg, t)!,
      glassSurface: Color.lerp(glassSurface, other.glassSurface, t)!,
      glassBorder: Color.lerp(glassBorder, other.glassBorder, t)!,
      lightSheetSurface:
          Color.lerp(lightSheetSurface, other.lightSheetSurface, t)!,
    );
  }
}

```

### 7.3 `lib/core/theme/app_typography.dart`

```dart
import 'dart:ui';
import 'package:flutter/material.dart';
import 'package:google_fonts/google_fonts.dart';
import 'app_colors.dart';

abstract final class AppTypography {
  static const List<FontFeature> tabularFeatures = [
    FontFeature.tabularFigures(),
  ];

  static TextTheme get textTheme {
    final base = GoogleFonts.plusJakartaSansTextTheme();

    return base.copyWith(
      displayLarge: base.displayLarge?.copyWith(
        fontSize: 28,
        fontWeight: FontWeight.w700,
        height: 1.15,
        letterSpacing: -0.6,
        color: AppColors.textOnDarkPrimary,
        fontFeatures: tabularFeatures,
      ),
      headlineMedium: base.headlineMedium?.copyWith(
        fontSize: 22,
        fontWeight: FontWeight.w600,
        height: 1.25,
        letterSpacing: -0.4,
        color: AppColors.textOnDarkPrimary,
      ),
      titleLarge: base.titleLarge?.copyWith(
        fontSize: 18,
        fontWeight: FontWeight.w600,
        height: 1.30,
        letterSpacing: -0.2,
        color: AppColors.textPrimary,
      ),
      titleMedium: base.titleMedium?.copyWith(
        fontSize: 15,
        fontWeight: FontWeight.w600,
        height: 1.35,
        letterSpacing: -0.1,
        color: AppColors.textPrimary,
        fontFeatures: tabularFeatures,
      ),
      bodyLarge: base.bodyLarge?.copyWith(
        fontSize: 14,
        fontWeight: FontWeight.w400,
        height: 1.45,
        letterSpacing: 0.0,
        color: AppColors.textPrimary,
      ),
      bodyMedium: base.bodyMedium?.copyWith(
        fontSize: 13,
        fontWeight: FontWeight.w500,
        height: 1.40,
        letterSpacing: 0.0,
        color: AppColors.textSecondary,
      ),
      labelMedium: base.labelMedium?.copyWith(
        fontSize: 12,
        fontWeight: FontWeight.w500,
        height: 1.30,
        letterSpacing: 0.1,
        color: AppColors.textMuted,
        fontFeatures: tabularFeatures,
      ),
      bodySmall: base.bodySmall?.copyWith(
        fontSize: 11,
        fontWeight: FontWeight.w400,
        height: 1.25,
        letterSpacing: 0.2,
        color: AppColors.textMuted,
        fontFeatures: tabularFeatures,
      ),
    );
  }

  /// Style dédié aux montants financiers alignés en colonne ou carte KPI
  static TextStyle financialAmount({
    required double fontSize,
    Color color = AppColors.textPrimary,
    FontWeight fontWeight = FontWeight.w700,
  }) {
    return GoogleFonts.plusJakartaSans(
      fontSize: fontSize,
      fontWeight: fontWeight,
      height: 1.2,
      letterSpacing: -0.3,
      color: color,
      fontFeatures: tabularFeatures,
    );
  }
}

```

### 7.4 `lib/core/theme/app_dimensions.dart`

```dart
import 'package:flutter/material.dart';

abstract final class AppDimensions {
  // Espacements (Grille 4dp / 8dp)
  static const double spaceXS = 4.0;
  static const double spaceSM = 8.0;
  static const double spaceMD = 12.0;
  static const double spaceLG = 16.0;
  static const double spaceXL = 20.0;
  static const double space2XL = 24.0;

  // Padding Standards
  static const EdgeInsets screenPadding = EdgeInsets.symmetric(horizontal: 16.0);
  static const EdgeInsets cardPadding = EdgeInsets.all(16.0);
  static const EdgeInsets sheetPadding = EdgeInsets.all(20.0);

  // Zones Tactiles & Hauteurs Fixes
  static const double minTouchTarget = 48.0;
  static const double buttonHeight = 52.0;
  static const double inputHeight = 52.0;
  static const double bottomNavHeight = 64.0;
  static const double avatarSize = 40.0;

  // Rayons d'arrondi
  static const double radiusTooltip = 12.0;
  static const double radiusInput = 16.0;
  static const double radiusCard = 22.0;
  static const double radiusSheet = 28.0;
  static const double radiusPill = 999.0;

  static final BorderRadius borderRadiusTooltip =
      BorderRadius.circular(radiusTooltip);
  static final BorderRadius borderRadiusInput =
      BorderRadius.circular(radiusInput);
  static final BorderRadius borderRadiusCard =
      BorderRadius.circular(radiusCard);
  static final BorderRadius borderRadiusSheet =
      BorderRadius.circular(radiusSheet);
  static final BorderRadius borderRadiusPill =
      BorderRadius.circular(radiusPill);

  // Ombres & Contours
  static const List<BoxShadow> floatingSheetShadow = [
    BoxShadow(
      color: Color(0x33081824),
      blurRadius: 24.0,
      spreadRadius: -4.0,
      offset: Offset(0, 12),
    ),
  ];

  static const List<BoxShadow> lightCardShadow = [
    BoxShadow(
      color: Color(0x140E2231),
      blurRadius: 12.0,
      spreadRadius: 0.0,
      offset: Offset(0, 4),
    ),
  ];

  static BoxDecoration glassCardDecoration({double radius = radiusCard}) {
    return BoxDecoration(
      color: const Color(0xAD234862),
      borderRadius: BorderRadius.circular(radius),
      border: Border.all(
        color: const Color(0x24FFFFFF),
        width: 1.0,
      ),
    );
  }
}

```

### 7.5 `lib/core/theme/app_theme.dart`

```dart
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'app_colors.dart';
import 'app_dimensions.dart';
import 'app_typography.dart';

abstract final class AppTheme {
  static ThemeData get lightTheme {
    final textTheme = AppTypography.textTheme;

    return ThemeData(
      useMaterial3: true,
      brightness: Brightness.dark,
      scaffoldBackgroundColor: AppColors.background,
      textTheme: textTheme,
      colorScheme: const ColorScheme.dark(
        primary: AppColors.primary,
        onPrimary: AppColors.textOnDarkPrimary,
        secondary: AppColors.accent,
        onSecondary: AppColors.textPrimary,
        surface: AppColors.surfaceLight,
        onSurface: AppColors.textPrimary,
        error: AppColors.error,
        onError: AppColors.textOnAccent,
      ),
      extensions: const <ThemeExtension<dynamic>>[
        ParoisseSemanticColors.standard,
      ],
      appBarTheme: AppBarTheme(
        backgroundColor: Colors.transparent,
        elevation: 0,
        scrolledUnderElevation: 0,
        centerTitle: false,
        titleTextStyle: textTheme.headlineMedium,
        iconTheme: const IconThemeData(
          color: AppColors.textOnDarkPrimary,
          size: 20,
        ),
        systemOverlayStyle: SystemUiOverlayStyle.light,
      ),
      cardTheme: CardThemeData(
        color: AppColors.surfaceLightCard,
        elevation: 0,
        margin: EdgeInsets.zero,
        shape: RoundedRectangleBorder(
          borderRadius: AppDimensions.borderRadiusCard,
        ),
      ),
      inputDecorationTheme: InputDecorationTheme(
        filled: true,
        fillColor: AppColors.surfaceLightCard,
        contentPadding: const EdgeInsets.symmetric(
          horizontal: AppDimensions.spaceLG,
          vertical: 14.0,
        ),
        hintStyle: textTheme.bodyLarge?.copyWith(color: AppColors.textMuted),
        labelStyle: textTheme.bodyMedium?.copyWith(color: AppColors.textSecondary),
        errorStyle: textTheme.bodySmall?.copyWith(
          color: AppColors.error,
          fontWeight: FontWeight.w500,
        ),
        border: OutlineInputBorder(
          borderRadius: AppDimensions.borderRadiusInput,
          borderSide: const BorderSide(color: AppColors.borderLightSubtle),
        ),
        enabledBorder: OutlineInputBorder(
          borderRadius: AppDimensions.borderRadiusInput,
          borderSide: const BorderSide(color: AppColors.borderLightSubtle),
        ),
        focusedBorder: OutlineInputBorder(
          borderRadius: AppDimensions.borderRadiusInput,
          borderSide: const BorderSide(
            color: AppColors.borderFocus,
            width: 1.5,
          ),
        ),
        errorBorder: OutlineInputBorder(
          borderRadius: AppDimensions.borderRadiusInput,
          borderSide: const BorderSide(color: AppColors.error, width: 1.2),
        ),
      ),
      elevatedButtonTheme: ElevatedButtonThemeData(
        style: ElevatedButton.styleFrom(
          backgroundColor: AppColors.primary,
          foregroundColor: AppColors.textOnDarkPrimary,
          minimumSize: const Size(double.infinity, AppDimensions.buttonHeight),
          elevation: 0,
          textStyle: textTheme.titleMedium?.copyWith(
            color: AppColors.textOnDarkPrimary,
          ),
          shape: RoundedRectangleBorder(
            borderRadius: AppDimensions.borderRadiusInput,
          ),
        ),
      ),
      dividerTheme: const DividerThemeData(
        color: AppColors.dividerLight,
        thickness: 1.0,
        space: 1.0,
      ),
      snackBarTheme: SnackBarThemeData(
        behavior: SnackBarBehavior.floating,
        backgroundColor: AppColors.primaryDark,
        contentTextStyle: textTheme.bodyMedium?.copyWith(
          color: AppColors.textOnDarkPrimary,
        ),
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(14.0),
          side: const BorderSide(color: AppColors.borderGlass),
        ),
      ),
      bottomSheetTheme: BottomSheetThemeData(
        backgroundColor: AppColors.surfaceLight,
        modalBackgroundColor: AppColors.surfaceLight,
        elevation: 0,
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.vertical(
            top: Radius.circular(AppDimensions.radiusSheet),
          ),
        ),
      ),
    );
  }
}

```