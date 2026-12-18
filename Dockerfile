# iTop application image (Apache + PHP). See docker/README.md
FROM php:8.3-apache-bookworm

# Runtime tools: graphviz (impact analysis / lifecycle diagrams), mariadb-client (mysqldump, used by backups)
# libldap-common provides the CA configuration needed by LDAPS
RUN set -eux; \
	apt-get update; \
	apt-get install -y --no-install-recommends \
		fonts-dejavu-core graphviz mariadb-client \
		libfreetype6 libjpeg62-turbo libldap-2.5-0 libldap-common libpng16-16 libwebp7 libxml2 libzip4; \
	buildDeps='libfreetype-dev libjpeg62-turbo-dev libldap-dev libpng-dev libwebp-dev libxml2-dev libzip-dev'; \
	apt-get install -y --no-install-recommends $buildDeps; \
	docker-php-ext-configure gd --with-freetype --with-jpeg --with-webp; \
	docker-php-ext-configure ldap --with-libdir="lib/$(dpkg-architecture --query DEB_HOST_MULTIARCH)"; \
	docker-php-ext-install -j"$(nproc)" gd ldap mysqli opcache soap zip; \
	pecl install apcu; \
	docker-php-ext-enable apcu; \
	apt-get purge -y --auto-remove $buildDeps; \
	rm -rf /var/lib/apt/lists/* /tmp/pear; \
	# Fail the build if a shared library was purged by mistake
	php -r 'foreach (["apcu", "curl", "dom", "fileinfo", "gd", "iconv", "ldap", "mbstring", "mysqli", "openssl", "simplexml", "soap", "zip", "zlib"] as $sExt) { if (!extension_loaded($sExt)) { fwrite(STDERR, "Missing PHP extension: $sExt\n"); exit(1); } }'; \
	mv "$PHP_INI_DIR/php.ini-production" "$PHP_INI_DIR/php.ini"; \
	install -d -o www-data -g www-data -m 0700 /var/lib/php/sessions

COPY docker/php.ini "$PHP_INI_DIR/conf.d/zz-itop.ini"
COPY docker/apache.conf /etc/apache2/conf-available/itop.conf
COPY --chmod=0755 docker/itop-cron.sh /usr/local/bin/itop-cron
RUN a2enconf itop

WORKDIR /var/www/html

# The code belongs to root: the web server can only write to the folders below
COPY . .
RUN set -eux; \
	chown root:root .; \
	chmod 0755 .; \
	mkdir -p conf data log env-production env-production-build; \
	chown -R www-data:www-data conf data log env-production env-production-build

VOLUME ["/var/www/html/conf", "/var/www/html/data", "/var/www/html/log", "/var/www/html/env-production"]

EXPOSE 80

HEALTHCHECK --interval=30s --timeout=10s --start-period=20s --retries=3 \
	CMD curl -fsS -o /dev/null http://localhost/ || exit 1
