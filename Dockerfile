FROM php:8.4-apache
RUN apt-get update && apt-get install -y --no-install-recommends git unzip libpq-dev && docker-php-ext-install -j2 pdo_mysql pdo_pgsql && a2enmod rewrite && rm -rf /var/lib/apt/lists/*
COPY --from=composer:2 /usr/bin/composer /usr/local/bin/composer
WORKDIR /var/www/html
ADD w03-release.tar.gz ./
RUN sed -i 's@DocumentRoot /var/www/html@DocumentRoot /var/www/html/public@' /etc/apache2/sites-available/000-default.conf && mkdir -p storage/framework/cache/data storage/framework/views storage/framework/sessions storage/logs bootstrap/cache && composer install --no-dev --prefer-dist --no-interaction --optimize-autoloader --no-plugins --no-scripts && chown -R www-data:www-data storage bootstrap/cache database
ENV APP_ENV=production APP_DEBUG=false LOG_CHANNEL=stderr SESSION_DRIVER=file SESSION_SECURE_COOKIE=true CACHE_STORE=file QUEUE_CONNECTION=sync
CMD ["sh","boot.sh"]

RUN echo '.card .add{display:grid;grid-template-columns:minmax(0,1fr);gap:10px;container-type:inline-size}.card .add select{width:100%;min-width:0;padding-inline:6px;font-size:clamp(13px,5.6cqi,15px);min-height:44px}.card .add+form{margin-top:10px}.card .add+form button{width:100%;display:block}.card .add button{width:100%}' >> public/style.css && sed -i 's|href="/style.css"|href="/style.css?v=cards2"|g' resources/views/market.blade.php
