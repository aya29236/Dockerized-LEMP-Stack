#!/usr/bin/env bash
# Tests de validation : déploiement, accès HTTP, installation WordPress,
# persistance des données après redémarrage et après recréation des conteneurs.
set -euo pipefail
cd "$(dirname "$0")/.."
[ -f .env ] || cp .env.example .env
set -a; . ./.env; set +a
URL="http://localhost:${HTTP_PORT:-8080}"
pass(){ echo -e "  \e[32m[OK]\e[0m $*"; }
fail(){ echo -e "  \e[31m[ECHEC]\e[0m $*"; exit 1; }
sql(){ docker exec wp_db mariadb -u"$DB_USER" -p"$DB_PASSWORD" "$DB_NAME" -N -e "$1"; }
wait_http(){ for i in $(seq 1 60); do curl -s -o /dev/null "$URL/nginx-health" && return 0; sleep 2; done; return 1; }
wait_healthy(){ for i in $(seq 1 60); do [ "$(docker inspect -f '{{.State.Health.Status}}' "$1" 2>/dev/null)" = healthy ] && return 0; sleep 2; done; return 1; }

echo "== 1. Construction des images et démarrage =="
docker compose up -d --build
wait_healthy wp_db && pass "MariaDB healthy" || fail "MariaDB ne démarre pas"
wait_healthy wp_app && pass "WordPress (PHP-FPM) healthy" || fail "WordPress ne démarre pas"
wait_http && pass "Nginx répond" || fail "Nginx ne répond pas"

echo "== 2. Réseau et volumes =="
docker network inspect wp_net >/dev/null && pass "Réseau wp_net présent"
for c in wp_db wp_app wp_web; do
  docker inspect -f '{{json .NetworkSettings.Networks}}' $c | grep -q wp_net && pass "$c connecté à wp_net" || fail "$c hors réseau"
done
docker volume inspect wp_db_data >/dev/null && pass "Volume wp_db_data présent"
docker inspect -f '{{range .Mounts}}{{.Name}}:{{.Destination}} {{end}}' wp_db | grep -q 'wp_db_data:/var/lib/mysql' && pass "Données MariaDB dans wp_db_data"
docker exec wp_app php -r 'exit(version_compare(PHP_VERSION,"8.0",">=")?0:1);' && pass "PHP $(docker exec wp_app php -r 'echo PHP_VERSION;')"

echo "== 3. Installation de WordPress =="
CODE=$(curl -s -o /dev/null -w '%{http_code}' -L "$URL/")
[ "$CODE" = 200 ] && pass "Page d'accueil HTTP 200" || fail "HTTP $CODE"
if ! sql "SHOW TABLES LIKE '${WP_TABLE_PREFIX}options'" | grep -q options; then
  curl -s -o /dev/null "$URL/wp-admin/install.php?step=2" \
    --data-urlencode "weblog_title=Site Mini-Projet ISG" \
    --data-urlencode "user_name=admin" \
    --data-urlencode "admin_password=Admin@2026!" \
    --data-urlencode "admin_password2=Admin@2026!" \
    --data-urlencode "pw_weak=1" \
    --data-urlencode "admin_email=admin@example.com" \
    --data-urlencode "blog_public=0" \
    --data-urlencode "language="
fi
sql "SELECT option_value FROM ${WP_TABLE_PREFIX}options WHERE option_name='blogname'" | grep -q "Site Mini-Projet ISG" \
  && pass "WordPress installé (tables créées dans MariaDB)" || fail "Installation WordPress"

# Article témoin écrit dans la base
MARK="Article de test persistance $(date +%s)"
sql "INSERT INTO ${WP_TABLE_PREFIX}posts (post_author,post_date,post_date_gmt,post_content,post_title,post_excerpt,post_status,post_name,to_ping,pinged,post_modified,post_modified_gmt,post_content_filtered,post_type)
     VALUES (1,NOW(),UTC_TIMESTAMP(),'Contenu de test','$MARK','','publish','test-persistance','','',NOW(),UTC_TIMESTAMP(),'','post');"
curl -s "$URL/" | grep -q "$MARK" && pass "Article témoin visible sur le site" || fail "Article non affiché"

echo "== 4. Sécurité Nginx (fichiers sensibles bloqués) =="
for path in /wp-config.php /xmlrpc.php /.git/config /readme.html /wp-content/uploads/test.php; do
  SC=$(curl -s -o /dev/null -w '%{http_code}' "$URL$path")
  [ "$SC" = 403 ] && pass "$path bloqué (HTTP 403)" || fail "$path a répondu HTTP $SC au lieu de 403"
done

echo "== 5. Persistance : redémarrage des conteneurs =="
docker compose restart
wait_healthy wp_db; wait_healthy wp_app; wait_http
curl -s "$URL/" | grep -q "$MARK" && pass "Article toujours présent après restart" || fail "Données perdues (restart)"

echo "== 6. Persistance : suppression puis recréation des conteneurs =="
docker compose down          # supprime conteneurs + réseau, PAS les volumes
docker compose up -d
wait_healthy wp_db; wait_healthy wp_app; wait_http
curl -s "$URL/" | grep -q "$MARK" && pass "Article toujours présent après down/up" || fail "Données perdues (down/up)"

echo
echo "Tous les tests sont passés. WordPress : $URL  (admin / Admin@2026!)"
