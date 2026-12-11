# syntax=docker/dockerfile:1
FROM php:8.3-fpm-bookworm

RUN \
  --mount=type=cache,target=/var/lib/apt,sharing=locked \
  --mount=type=cache,target=/var/cache/apt,sharing=locked \
  apt-get update -qq && apt-get install -y unzip libmemcached-dev zlib1g-dev libssl-dev

RUN docker-php-ext-install pdo pdo_mysql

RUN pecl install memcached \
  && docker-php-ext-enable memcached

SHELL ["/bin/bash", "-o", "pipefail", "-c"]

RUN curl -sS https://getcomposer.org/installer | php \
  && mv composer.phar /usr/local/bin/composer

COPY ./composer.json /var/www/html
COPY ./composer.lock /var/www/html
WORKDIR /var/www/html

RUN composer install --no-dev

COPY . /var/www/html

# クラスの読み込みを最適化する。
# --optimize で全クラスの場所をあらかじめ一覧（クラスマップ）にし、
# --classmap-authoritative で一覧にないクラスをファイルシステムから探さないようにする
RUN composer dump-autoload --no-dev --optimize --classmap-authoritative

COPY ./opcache.ini /usr/local/etc/php/conf.d/zz-opcache.ini
