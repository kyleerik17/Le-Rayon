# Signaler un problème de sécurité

La sécurité des comptes et des données de stock est importante pour LE RAYON.

## Signaler une vulnérabilité

N’ouvre pas d’issue publique pour une vulnérabilité exploitable. Utilise la fonction **Report a vulnerability** de l’onglet Security du dépôt GitHub afin de transmettre un avis privé. Si cette fonction n’est pas disponible, contacte les mainteneurs par un canal privé avant toute divulgation publique.

Dans ton signalement, indique si possible :

- les versions ou révisions concernées ;
- les étapes de reproduction, sans données réelles ;
- l’impact potentiel et les conditions nécessaires ;
- une suggestion de correction, si tu en as une.

N’inclus aucun mot de passe, jeton, fichier `.env`, donnée client ou secret de production. Attends qu’un correctif soit disponible avant de publier les détails techniques.

## Bonnes pratiques de déploiement

- Garde `DEBUG=False` en production.
- Utilise une `SECRET_KEY` aléatoire et privée ainsi que des valeurs `ALLOWED_HOSTS` explicites.
- Configure PostgreSQL et Redis avec TLS ; ne réutilise pas les identifiants de développement.
- Termine TLS au niveau d’un proxy de confiance et ne configure `TRUST_PROXY_SSL_HEADER` que si ce proxy définit correctement `X-Forwarded-Proto`.
- Restreins les origines CORS et CSRF aux domaines nécessaires.
- Prévois des sauvegardes protégées et teste leur restauration.
