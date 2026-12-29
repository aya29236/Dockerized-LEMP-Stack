# Image MariaDB personnalisée pour WordPress
FROM mariadb:11.4

LABEL maintainer="Mini-projet Langages Évolués - ISG Tunis" \
      description="MariaDB 11.4 configurée pour WordPress"

# Configuration serveur optimisée pour WordPress (utf8mb4, InnoDB)
COPY conf/wordpress.cnf /etc/mysql/conf.d/wordpress.cnf

# Script exécuté une seule fois, à la première initialisation du volume
COPY --chmod=644 conf/01-init.sh /docker-entrypoint-initdb.d/01-init.sh

# Données stockées dans un volume
VOLUME ["/var/lib/mysql"]

EXPOSE 3306

# Le conteneur est "healthy" quand InnoDB est démarré et que la base répond
HEALTHCHECK --interval=10s --timeout=5s --start-period=30s --retries=5 \
  CMD healthcheck.sh --connect --innodb_initialized || exit 1
