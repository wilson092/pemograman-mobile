FROM php:8.4-apache

RUN apt-get update && apt-get install -y --no-install-recommends libicu-dev libsqlite3-dev unzip \
    && docker-php-ext-install intl pdo_sqlite \
    && a2enmod rewrite \
    && rm -rf /var/lib/apt/lists/*

ENV APACHE_DOCUMENT_ROOT=/var/www/html/public
RUN sed -ri -e 's!/var/www/html!${APACHE_DOCUMENT_ROOT}!g' /etc/apache2/sites-available/*.conf \
    && sed -ri -e 's!/var/www/!${APACHE_DOCUMENT_ROOT}!g' /etc/apache2/apache2.conf /etc/apache2/conf-available/*.conf

WORKDIR /var/www/html
COPY app-project/ /var/www/html/
RUN chown -R www-data:www-data storage bootstrap/cache database \
    && mkdir -p storage/framework/{cache,sessions,views} storage/logs \
    && touch database/database.sqlite \
    && chown www-data:www-data database/database.sqlite

COPY docker-entrypoint.sh /usr/local/bin/weatherinsight-entrypoint
RUN chmod +x /usr/local/bin/weatherinsight-entrypoint

ENTRYPOINT ["weatherinsight-entrypoint"]
CMD ["apache2-foreground"]

EXPOSE 80