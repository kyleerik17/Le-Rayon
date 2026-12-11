# LE RAYON

<p align="center">
  <img src="inventory/static/inventory/le_rayon_logo.png" alt="Logo LE RAYON" width="180">
</p>

<p align="center"><strong>Le stock de votre commerce, clair et maîtrisé.</strong><br>Une application de gestion pour suivre les produits, les ventes, les mouvements et les approvisionnements de plusieurs boutiques.</p>

<p align="center">
  <a href="https://github.com/kyleerik17/Le-Rayon/actions/workflows/quality.yml"><img src="https://github.com/kyleerik17/Le-Rayon/actions/workflows/quality.yml/badge.svg?branch=main" alt="Contrôles qualité"></a>
  <img src="https://img.shields.io/badge/API-Django%20REST-0C7A62" alt="API Django REST">
  <img src="https://img.shields.io/badge/langue-Fran%C3%A7ais-716FB7" alt="Documentation en français">
</p>

## Pourquoi LE RAYON ?

LE RAYON aide les commerces à garder une vue fiable sur leurs stocks et leurs opérations. Le projet comprend une interface web responsive et une API REST conçue pour communiquer avec l’application mobile et d’autres clients.

### Ce que le projet permet

- **Gérer plusieurs boutiques** avec des données cloisonnées par entreprise et des rôles adaptés aux équipes.
- **Tenir un catalogue précis** avec références, catégories, prix, unités de vente et conditionnements d’achat.
- **Suivre les mouvements** : ventes, entrées, pertes, ajustements et transferts entre boutiques.
- **Préparer les achats** avec des fournisseurs, des commandes et une mise à jour du stock à la réception.
- **Repérer les besoins** avec un tableau de bord, des seuils de réapprovisionnement et une estimation de valeur du stock.
- **Continuer en cas de coupure** : les ventes web en attente sont chiffrées localement et synchronisées de façon idempotente au retour du réseau.
- **Garder une trace** des opérations sensibles dans un journal d’audit.

## Aperçu technique

| Élément | Choix |
| --- | --- |
| Serveur et interface web | Django 5.2 |
| API | Django REST Framework et JWT |
| Base locale | SQLite |
| Base de production | PostgreSQL avec TLS |
| Cache de production | Redis avec TLS |
| Interface web | Templates Django, CSS et JavaScript |
| Client mobile | Flutter, présent dans le projet de développement local |

> Ce dépôt GitHub publie le **backend Django et l’interface web**. Le dossier mobile n’est pas inclus dans ce dépôt.

## Démarrer en local

### Prérequis

- Python 3.13 ou une version compatible avec les dépendances du projet.
- Git.
- Node.js pour exécuter les vérifications JavaScript.

### Installation sous Windows

```powershell
py -3.13 -m venv .venv
.\.venv\Scripts\Activate.ps1
python -m pip install --upgrade pip
pip install -r requirements.txt
Copy-Item .env.example .env
```

Génère une clé Django réservée au développement et place-la dans `.env` :

```powershell
python -c "import secrets; print(secrets.token_urlsafe(64))"
```

Garde `DEBUG=True` uniquement sur ta machine locale, puis initialise la base et démarre le serveur :

```powershell
python manage.py migrate
python manage.py createsuperuser
python manage.py runserver
```

L’interface est disponible sur [http://127.0.0.1:8000/](http://127.0.0.1:8000/) et l’administration Django sur [http://127.0.0.1:8000/admin/](http://127.0.0.1:8000/admin/).

### Installation sous macOS ou Linux

```bash
python3 -m venv .venv
source .venv/bin/activate
python -m pip install --upgrade pip
pip install -r requirements.txt
cp .env.example .env
python -c "import secrets; print(secrets.token_urlsafe(64))"
python manage.py migrate
python manage.py createsuperuser
python manage.py runserver
```

## Configuration

Les variables principales se trouvent dans `.env.example`. Le fichier `.env.production.example` montre la forme de la configuration d’hébergement avec des valeurs fictives.

| Variable | Usage |
| --- | --- |
| `SECRET_KEY` | Clé secrète Django ; obligatoire et privée. |
| `DEBUG` | Active le mode développement ; doit être `False` en production. |
| `ALLOWED_HOSTS` | Noms d’hôtes autorisés, séparés par des virgules. |
| `DATABASE_URL` | PostgreSQL en production ; SQLite est utilisé localement si cette variable est absente. |
| `CACHE_URL` | Redis partagé en production ; utiliser une URL `rediss://`. |
| `CSRF_TRUSTED_ORIGINS` | Origines HTTPS autorisées pour la protection CSRF. |
| `CORS_ALLOWED_ORIGINS` | Origines précises autorisées pour les clients web tiers. |
| `TRUST_PROXY_SSL_HEADER` | À activer uniquement derrière un proxy de confiance configuré correctement. |

En production, le serveur refuse les configurations qui n’imposent pas les prérequis de sécurité : `DEBUG=False`, hôtes explicites, PostgreSQL avec TLS, Redis avec TLS et redirection HTTPS.

## API REST

Les routes métier requièrent une session Django ou un jeton d’accès JWT.

| Méthode | Route | Fonction |
| --- | --- | --- |
| `POST` | `/api/auth/register/` | Créer un compte et une première entreprise. |
| `POST` | `/api/auth/token/` | Ouvrir une session JWT. |
| `POST` | `/api/auth/token/refresh/` | Renouveler un jeton. |
| `GET` / `DELETE` | `/api/auth/me/` | Lire le profil ou demander la suppression du compte. |
| `GET` | `/api/businesses/mine/` | Lister les entreprises accessibles au compte. |
| `GET` | `/api/inventory/dashboard/?business_id=ID` | Obtenir les indicateurs de stock. |
| `GET` / `POST` | `/api/inventory/products/?business_id=ID` | Lister ou créer des produits. |
| `PATCH` | `/api/inventory/products/ID/` | Modifier un produit. |
| `GET` / `POST` | `/api/inventory/movements/?business_id=ID` | Lire ou enregistrer un mouvement. |
| `GET` / `POST` | `/api/inventory/transfers/?business_id=ID` | Lister ou créer un transfert. |
| `POST` | `/api/inventory/transfers/ID/receive/` | Confirmer la réception d’un transfert. |
| `GET` | `/api/inventory/audit/?business_id=ID` | Consulter l’historique d’audit. |

Pour l’authentification JWT, envoie `Authorization: Bearer <access_token>`. La suppression du compte demande une nouvelle vérification du mot de passe et de l’adresse e-mail ; la suppression des données d’une boutique détenue doit être confirmée explicitement.

## Comptes et rôles

| Rôle | Accès principal |
| --- | --- |
| Propriétaire | Gestion de l’entreprise et opérations de stock. |
| Gérant | Gestion quotidienne de la boutique. |
| Gestionnaire de stock | Catalogue, mouvements et approvisionnement. |
| Caissier | Enregistrement des ventes. |

Les contrôles d’accès sont appliqués côté serveur. Les adhésions supplémentaires se gèrent actuellement depuis l’administration Django.

## Vérifications

À la racine du projet :

```powershell
python manage.py check
python manage.py makemigrations --check --dry-run
python manage.py test
node --test tests_js/offline-queue-lock.test.cjs
node --check inventory/static/inventory/app.js
```

Une GitHub Action exécute ces contrôles pour chaque pull request et chaque push sur `main`.

## Sécurité et exploitation

- Ne committe jamais `.env`, une clé privée, un keystore, une sauvegarde de base ou des données clients.
- Utilise PostgreSQL et Redis avec TLS pour un déploiement de production. SQLite ne fournit pas les mêmes garanties de verrouillage pour les opérations de stock concurrentes.
- Mets en place des sauvegardes PostgreSQL automatisées et vérifie périodiquement la restauration.
- Le cache hors ligne du navigateur n’est pas une sauvegarde. Il ne met pas en cache les pages privées ; les ventes en attente sont chiffrées via AES-GCM quand le navigateur fournit WebCrypto en contexte sécurisé.
- Pour signaler une vulnérabilité, suis les consignes de [SECURITY.md](SECURITY.md) et évite de publier les détails dans une issue publique.

## État du produit

Le dépôt fournit le socle applicatif backend et web. Il ne comprend pas encore l’hébergement de production, la configuration d’un domaine, les paiements, la comptabilité ni les invitations d’équipe en libre-service. Les suggestions d’achat sont indicatives et ne sont pas reliées automatiquement aux fournisseurs.

## Contribuer

Les propositions d’amélioration et corrections sont les bienvenues. Consulte [CONTRIBUTING.md](CONTRIBUTING.md) pour préparer une branche et vérifier tes changements.

## Licence

Aucune licence open source n’est publiée pour le moment. Tous droits réservés ; demande l’autorisation avant de redistribuer ou de réutiliser ce code.
