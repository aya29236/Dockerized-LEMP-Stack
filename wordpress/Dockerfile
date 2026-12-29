# Image WordPress personnalisée : PHP 8.3 en mode FPM (sans serveur web intégré)
FROM wordpress:6.8-php8.3-fpm

LABEL maintainer="Mini-projet Langages Évolués - ISG Tunis" \
      description="WordPress 6.8 sur PHP-FPM 8.3"

# Réglages PHP (limites d'upload, mémoire, OPcache)
COPY conf/php-wordpress.ini /usr/local/etc/php/conf.d/zz-wordpress.ini

# Réglage du pool PHP-FPM
COPY conf/www-pool.conf /usr/local/etc/php-fpm.d/zz-www-pool.conf

# Paramètres supplémentaires injectés dans wp-config.php
ENV WORDPRESS_CONFIG_EXTRA="define('WP_MEMORY_LIMIT', '256M'); define('FS_METHOD', 'direct'); define('DISALLOW_FILE_EDIT', true);"

WORKDIR /var/www/html
VOLUME ["/var/www/html"]

# PHP-FPM écoute sur le port 9000 (FastCGI) ; seul Nginx s'y connecte
EXPOSE 9000

# Le conteneur est "healthy" quand WordPress est initialisé et PHP-FPM écoute sur 9000
HEALTHCHECK --interval=10s --timeout=5s --start-period=30s --retries=5 \
  CMD php -r 'if (!file_exists("/var/www/html/wp-config.php") || !file_exists("/var/www/html/wp-includes/version.php")) exit(1); $s = @fsockopen("127.0.0.1", 9000, $errno, $errstr, 2); if (!$s) exit(1); fclose($s);' || exit 1

CMD ["php-fpm"]
