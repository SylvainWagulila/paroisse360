# Modules fonctionnels (feature-first)

Chaque module métier vivra dans un dossier dédié :

```text
features/<module>/
├── data/
│   ├── datasources/      # appels Dio et endpoints
│   ├── models/           # DTO / sérialisation JSON
│   └── repositories/     # coordination des sources de données
└── presentation/
    ├── pages/            # écrans
    ├── widgets/          # composants propres au module
    └── providers/        # état Riverpod
```

Modules prévus : `auth`, `dashboard`, `members`, `events`, `contributions`,
`expenses`, `reports`.

Règles :

- Les widgets ne font jamais d'appel HTTP directement.
- Les repositories ne contiennent pas de code UI.
- Les providers exposent explicitement les états chargement / succès / vide /
  erreur.
- Aucun mock ne doit rester dans un flux fonctionnel déclaré terminé.
