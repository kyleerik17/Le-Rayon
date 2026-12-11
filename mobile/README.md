# LE RAYON

Application Flutter pour Android, iOS et le web, reliée à l’API Django du projet. LE RAYON regroupe le tableau de bord, le catalogue, les mouvements, les transferts, l’historique et le profil. Son identité utilise la police Plus Jakarta Sans intégrée à l’application et le logo fourni.

## Parcours disponibles

- Connexion et création d’un compte avec sa boutique.
- Tableau de bord avec ventes, marge estimée, seuils bas et mouvements récents.
- Recherche et filtrage du catalogue, création et consultation des produits.
- Saisie d’entrées, ventes, pertes et ajustements selon les droits du compte.
- Mise en attente locale des ventes en cas de coupure réseau et renvoi idempotent au retour de la connexion.
- Transferts entre boutiques, historique des opérations et changement de boutique.

Les autorisations sont aussi contrôlées par l’API Django. Les boutons de l’app ne remplacent jamais ces vérifications serveur.

## Lancer sur un émulateur Android

Depuis la racine du dépôt, démarrer l’API :

```powershell
python manage.py migrate
python manage.py runserver 0.0.0.0:8000
```

Dans un second terminal :

```powershell
Set-Location mobile
flutter pub get
flutter run --dart-define=STOCKPRO_API_BASE_URL=http://10.0.2.2:8000/api/
```

`10.0.2.2` est l’adresse de la machine hôte vue depuis l’émulateur Android. Le manifeste autorise HTTP en configuration **debug uniquement** ; les builds release doivent utiliser HTTPS.

## Lancer sur un téléphone Android

Connecter le téléphone et l’ordinateur au même réseau Wi-Fi. Remplacer `10.0.2.2` par l’adresse IPv4 locale de l’ordinateur, puis lancer :

```powershell
flutter run --dart-define=STOCKPRO_API_BASE_URL=http://ADRESSE_IPV4_DU_PC:8000/api/
```

Ajouter cette même adresse à `ALLOWED_HOSTS` dans le `.env` Django. Le pare-feu Windows doit autoriser le port 8000 sur le réseau privé. Ne pas exposer ce serveur de développement sur Internet.

## iOS

Le dossier iOS est généré et utilise la même API. Pour un build release ou un appareil iOS, configurer une URL HTTPS accessible par l’appareil : iOS bloque normalement les connexions HTTP non chiffrées. La configuration HTTPS et la signature iOS ne sont pas incluses dans ce socle local.

## Configuration de l’API

L’adresse par défaut est l’émulateur Android local. Elle peut être remplacée au build ou à l’exécution avec `--dart-define` :

```sh
flutter run --dart-define=STOCKPRO_API_BASE_URL=https://api.example.com/api/
```

Les jetons d’accès et de renouvellement ainsi que la file des ventes hors ligne sont stockés avec `flutter_secure_storage`. Les anciennes files enregistrées dans les préférences sont migrées lors de leur prochaine lecture. Android n’inclut pas les données de l’application dans ses sauvegardes automatiques. La déconnexion révoque le jeton de renouvellement si le serveur est joignable ; hors connexion, les jetons locaux sont supprimés mais la révocation serveur attendra une connexion.

Le build release n’utilise pas la clé de signature debug. Avant publication, crée une clé privée et copie `android/key.properties.example` vers `android/key.properties`, puis renseigne les valeurs locales. `key.properties` et les keystores sont ignorés par Git. Les tâches `assembleRelease` et `bundleRelease` échouent tant que les valeurs de signature ne sont pas renseignées. Sauvegarde la keystore et ses mots de passe dans un coffre sécurisé : perdre cette clé peut empêcher la mise à jour de l’application publiée. Les versions release refusent également les URL API qui ne sont pas en HTTPS.

## Vérifier

```powershell
dart format lib test
flutter analyze
flutter test
flutter build apk --debug --dart-define=STOCKPRO_API_BASE_URL=http://10.0.2.2:8000/api/
```

Une connexion physique ou à un émulateur est nécessaire pour vérifier le parcours complet contre l’API locale.
