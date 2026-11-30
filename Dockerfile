FROM php:8.5-apache-bookworm AS runtime
COPY --from=mlocati/php-extension-installer:2 /usr/bin/install-php-extensions /usr/local/bin/
RUN install-php-extensions mysqli pdo_mysql gd intl mbstring curl zip exif ldap soap bcmath gettext \
    && mv "$PHP_INI_DIR/php.ini-production" "$PHP_INI_DIR/php.ini"

FROM runtime AS build
COPY --from=node:22-bookworm-slim /usr/local/bin/node /usr/local/bin/node
COPY --from=node:22-bookworm-slim /usr/local/lib/node_modules/npm /usr/local/lib/node_modules/npm
COPY --from=composer:2 /usr/bin/composer /usr/local/bin/composer
RUN ln -s /usr/local/lib/node_modules/npm/bin/npm-cli.js /usr/local/bin/npm \
    && ln -s /usr/local/lib/node_modules/npm/bin/npx-cli.js /usr/local/bin/npx
WORKDIR /src
COPY package*.json ./
RUN npm ci
COPY . .
ENV COMPOSER_ALLOW_SUPERUSER=1
RUN npm run build && composer --working-dir=build check-platform-reqs --no-dev

FROM runtime
COPY --from=build /src/build/ /var/www/html/
COPY docker/production/config.php /var/www/html/config.php
COPY docker/production/apache.conf /etc/apache2/conf-available/easyappointments.conf
RUN a2enconf easyappointments && apache2ctl configtest \
    && chown -R www-data:www-data /var/www/html/storage
