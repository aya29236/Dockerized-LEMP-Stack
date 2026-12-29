#!/bin/bash
# Exécuté une seule fois, lors de la première initialisation du volume db_data.
# La base et l'utilisateur sont créés par l'entrypoint (variables MARIADB_*) ;
# on force ici l'encodage utf8mb4 de la base WordPress et on limite les droits.
# Le fichier n'est pas exécutable : il est "sourcé" par l'entrypoint, ce qui donne
# accès à la fonction docker_process_sql.

docker_process_sql --database=mysql <<-EOSQL
  ALTER DATABASE \`${MARIADB_DATABASE}\` CHARACTER SET utf8mb4 COLLATE utf8mb4_unicode_ci;
  REVOKE ALL PRIVILEGES, GRANT OPTION FROM '${MARIADB_USER}'@'%';
  GRANT SELECT, INSERT, UPDATE, DELETE, CREATE, DROP, ALTER, INDEX,
        CREATE TEMPORARY TABLES, LOCK TABLES
     ON \`${MARIADB_DATABASE}\`.* TO '${MARIADB_USER}'@'%';
  FLUSH PRIVILEGES;
EOSQL
echo "[init] Base ${MARIADB_DATABASE} configurée pour l'utilisateur ${MARIADB_USER}"
