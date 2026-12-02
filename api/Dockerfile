FROM php:8.4-apache
# Instala o driver PDO usado pela API para acessar o MySQL.
RUN apt-get update \
    && apt-get install -y --no-install-recommends msmtp \
    && rm -rf /var/lib/apt/lists/* \
    && docker-php-ext-install pdo_mysql
COPY api.php /var/www/html/api.php
