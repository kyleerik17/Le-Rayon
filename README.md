# LE RAYON

StockPro est une application Django pour suivre le stock d’une ou plusieurs boutiques. Le projet inclut une interface web responsive et une API REST utilisable par un client mobile ou un outil tiers.

## Fonctions disponibles

- Comptes avec adresse e-mail et mot de passe, et création initiale d’une entreprise.
- Rôles d’entreprise : propriétaire, gérant, gestionnaire de stock et caissier.
- Catalogue isolé par entreprise avec références, catégories, prix et seuils.
- Unités d’achat et de suivi distinctes (ex. carton de 12 bouteilles).
- Journal des entrées, ventes, pertes, ajustements et mouvements de transfert.
- Contrôle du stock négatif, conversion des unités et traçabilité par compte.
- Réapprovisionnement indicatif selon les seuils, budget facultatif et texte WhatsApp à partager manuellement.
- Transfert inter-boutiques avec sortie à l’envoi et entrée après confirmation de réception.
- Historique des actions et tableau de bord : niveaux bas, références et valeur estimée au coût d’achat.
- Mise en attente chiffrée des ventes dans le navigateur en cas de coupure, puis synchronisation idempotente au retour du réseau.

## Démarrage sous Windows

Dans PowerShell, depuis le dossier du projet :

    py -3.13 -m venv .venv
    .\.venv\Scripts\Activate.ps1
    python -m pip install --upgrade pip
    pip install -r requirements.txt
    Copy-Item .env.example .env

Ouvre ensuite .env et remplace SECRET_KEY par une valeur aléatoire réservée au développement local. Pour générer une clé :

    python -c "import secrets; print(secrets.token_urlsafe(64))"

Conserve DEBUG=True uniquement en local. Puis :

    python manage.py migrate
    python manage.py createsuperuser
    python manage.py runserver

Ouvre http://127.0.0.1:8000/. Les comptes et les entreprises peuvent être créés via POST /api/auth/register/. L’interface d’administration se trouve sur /admin/.

## Environnement

- SECRET_KEY : clé privée Django, obligatoire.
- DEBUG : False par défaut ; utiliser True uniquement sur une machine de développement.
- ALLOWED_HOSTS : noms d’hôtes séparés par des virgules.
- DATABASE_URL : URL PostgreSQL ; SQLite est utilisé en développement, mais le démarrage en production exige PostgreSQL avec TLS (`sslmode=require` au minimum).
- CACHE_URL : URL Redis requise en production pour partager les limites de connexion entre processus ; utilise `rediss://` pour chiffrer la liaison.
- SECURE_SSL_REDIRECT : activé obligatoirement en production ; configure le proxy pour transmettre correctement HTTPS.
- CSRF_TRUSTED_ORIGINS : origines HTTPS autorisées si le site est derrière un domaine.
- TRUST_PROXY_SSL_HEADER=True : uniquement si le reverse proxy de confiance renseigne X-Forwarded-Proto.
- CORS_ALLOWED_ORIGINS : origines exactes des clients web tiers ; ne pas utiliser * avec des identifiants.

Ne publie jamais .env ni les secrets de production. `.env.production.example` fournit un modèle avec valeurs factices ; remplace-les dans le gestionnaire de secrets de l’hébergeur. En production, les réglages échouent volontairement si la clé, les hôtes sans joker, PostgreSQL ou Redis ne sont pas configurés. Derrière un reverse proxy TLS de confiance, active `TRUST_PROXY_SSL_HEADER=True` uniquement s’il définit `X-Forwarded-Proto: https`.

## API

Toutes les routes métier requièrent une session Django ou un jeton JWT.

- POST /api/auth/register/ — crée un compte et une entreprise.
- POST /api/auth/token/ et POST /api/auth/token/refresh/ — jetons JWT.
- GET /api/auth/me/ — profil du compte.
- DELETE /api/auth/me/ — supprime le compte après nouvelle vérification du mot de passe et de l’adresse e-mail.
- GET /api/businesses/mine/ — entreprises accessibles.
- GET /api/inventory/dashboard/?business_id=ID — indicateurs de stock.
- GET|POST /api/inventory/products/?business_id=ID — lister ou créer des produits.
- PATCH /api/inventory/products/ID/ — modifier un produit.
- GET|POST /api/inventory/movements/?business_id=ID — lire ou inscrire un mouvement.
- GET|POST /api/inventory/transfers/?business_id=ID — lire ou préparer un transfert.
- POST /api/inventory/transfers/ID/receive/ — confirmer la réception.
- GET /api/inventory/audit/?business_id=ID — historique des actions.
- GET /api/auth/csrf/ — jeton CSRF pour les appels de l’interface avec session.

Pour un accès JWT, ajoute Authorization: Bearer <access_token>. Le navigateur utilise les sessions et la protection CSRF Django.

La suppression exige un corps JSON `{ "password": "…", "confirm_email": "…", "delete_business_data": true }`. La dernière valeur doit être `true` si le compte possède une boutique : ses produits, commandes, mouvements et historiques seront alors supprimés avec elle. Dans les autres entreprises, les opérations restent présentes mais l’identité de la personne est remplacée par « Compte supprimé ». La demande est refusée avec HTTP 409 si une boutique détenue est partagée ou liée à un transfert inter-entreprises ; il faut transférer sa propriété ou résoudre le transfert avant de réessayer. L’endpoint est limité à trois tentatives par heure.

## Rôles

| Rôle | Accès principal |
| --- | --- |
| Propriétaire / Gérant | Produits, mouvements, réapprovisionnement, transferts et historique |
| Gestionnaire de stock | Produits et opérations de stock |
| Caissier | Ventes uniquement |

Les comptes supplémentaires et leurs adhésions se gèrent pour l’instant via l’administration Django. Les contrôles d’accès sont vérifiés côté serveur, pas uniquement par les boutons visibles.

## Contrôles qualité

    python manage.py check
    python manage.py makemigrations --check --dry-run
    python manage.py test
    node --test tests_js/offline-queue-lock.test.cjs
    node --check inventory/static/inventory/app.js

## Limites à connaître avant mise en production

- Le mode hors ligne chiffre les ventes en attente avec AES-GCM dans IndexedDB quand la page est déjà ouverte et que le navigateur fournit WebCrypto en contexte sécurisé (HTTPS/localhost). Il migre les anciennes files `localStorage`, puis les supprime après écriture réussie. Cela protège les données au repos, mais une faille XSS active pourrait toujours agir dans la session ; aucune page privée n’est mise en cache.
- Le cache local du navigateur n’est pas une sauvegarde de la base. Configure des sauvegardes PostgreSQL automatisées et vérifie une restauration avant mise en production.
- Le message WhatsApp est préparé puis partagé par la personne ; aucune commande fournisseur n’est envoyée automatiquement.
- Les suggestions d’achat sont indicatives et reposent sur les seuils définis, pas sur une prévision de ventes ou une intégration fournisseur.
- Les transferts exigent des produits correspondants avec la même unité de suivi dans les deux boutiques.
- Utilise PostgreSQL en production. SQLite ne fournit pas les mêmes garanties de verrouillage des lignes pour des opérations de stock concurrentes.
- Les frais, la comptabilité, la facturation, les paiements, l’invitation de collaborateurs et le déploiement ne sont pas configurés dans ce socle.
