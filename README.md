# Mini-projet : WordPress dockerisé (Nginx + MariaDB + PHP 8.3)


Déploiement automatisé de WordPress avec Docker Compose. Chaque service est construit à partir de son propre `Dockerfile`.

## Démarrage rapide

```bash
cp .env.example .env          # puis modifier les mots de passe (et HTTP_PORT si 8080 est occupé)
docker compose up -d --build
```

Ouvrir `http://localhost:8080` (ou le port configuré via `HTTP_PORT` dans `.env`) et suivre l'assistant d'installation WordPress.

> **Note Windows :** Le dépôt inclut `.gitattributes` pour forcer les fins de ligne Unix (`LF`) sur les scripts et fichiers de configuration (`01-init.sh`, `test.sh`, etc.).

## Tests automatiques

```bash
./tests/test.sh               # déploiement + installation + sécurité + tests de persistance
```

Un workflow GitHub Actions ([`.github/workflows/ci.yml`](.github/workflows/ci.yml)) exécute automatiquement `docker compose config` et `./tests/test.sh` à chaque `push` et `pull_request` sur `main`.

## Services

| Service | Image construite | Rôle | Healthcheck | Réseau |
|---|---|---|---|---|
| `db` | `wplamp/mariadb:1.0` | MariaDB 11.4, volume `wp_db_data` | `healthcheck.sh` | `wp_net` (172.28.0.10) |
| `wordpress` | `wplamp/wordpress:1.0` | WordPress 6.8 sur PHP-FPM 8.3, volume `wp_app_data` | WordPress prêt + port 9000 | `wp_net` (172.28.0.20) |
| `web` | `wplamp/nginx:1.0` | Nginx, port `HTTP_PORT` (8080 par défaut) | `/nginx-health` | `wp_net` (172.28.0.30) |


## Arrêt

```bash
docker compose down       # conserve les données
docker compose down -v    # supprime aussi les volumes (données perdues)
```
