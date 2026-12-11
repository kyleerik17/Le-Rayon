# Contribuer à LE RAYON

Merci de prendre le temps d’améliorer le projet. Les changements doivent rester faciles à comprendre, testés et adaptés aux boutiques qui utilisent l’application.

## Avant de commencer

1. Consulte les issues existantes avant d’en ouvrir une nouvelle.
2. Pour un changement important, ouvre d’abord une issue afin de discuter du besoin et de son périmètre.
3. Ne publie jamais de données de boutique, de secrets, de clés API ou de fichiers `.env`.

## Préparer une modification

1. Crée une branche dédiée depuis `main`.
2. Garde le changement centré sur un besoin précis.
3. Ajoute ou adapte des tests pour le comportement modifié.
4. Mets à jour la documentation si les commandes, routes ou comportements visibles changent.
5. Vérifie les changements avant de créer une pull request :

```bash
python manage.py check
python manage.py makemigrations --check --dry-run
python manage.py test
node --test tests_js/offline-queue-lock.test.cjs
node --check inventory/static/inventory/app.js
```

## Pull requests

Une pull request devrait expliquer le problème, le comportement obtenu, les choix importants et les vérifications effectuées. Ajoute des captures d’écran pour les changements d’interface. Indique clairement les points restant à vérifier.

Les workflows GitHub exécutent automatiquement les contrôles Django et JavaScript. Une revue ne remplace pas la protection des données : garde toute donnée réelle hors des tests et des captures.
