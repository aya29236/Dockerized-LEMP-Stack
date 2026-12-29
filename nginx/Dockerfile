# Image Nginx personnalisée : serveur web + reverse proxy FastCGI vers PHP-FPM
FROM nginx:1.28-alpine

LABEL maintainer="Mini-projet Langages Évolués - ISG Tunis" \
      description="Nginx configuré pour servir WordPress via PHP-FPM"

# Configuration globale et virtual host WordPress
COPY conf/nginx.conf      /etc/nginx/nginx.conf
COPY conf/wordpress.conf  /etc/nginx/conf.d/default.conf

EXPOSE 80

HEALTHCHECK --interval=15s --timeout=5s --retries=3 \
  CMD wget -q -O /dev/null http://127.0.0.1/nginx-health || exit 1
