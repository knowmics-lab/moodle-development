FROM php:8.2-apache

# Install dependencies
RUN apt-get update && apt-get install -y \
    git unzip libzip-dev libpng-dev libicu-dev libxml2-dev libfreetype6-dev libjpeg62-turbo-dev \
    && docker-php-ext-configure gd --with-freetype --with-jpeg \
    && docker-php-ext-install -j$(nproc) zip pdo pdo_mysql mysqli intl xml opcache gd soap exif \
    && rm -rf /var/lib/apt/lists/*

# Enable Apache mod_rewrite
RUN a2enmod rewrite

# Download Moodle 4.5.10
RUN curl -sSL "https://download.moodle.org/download.php/direct/stable405/moodle-4.5.10.zip" -o /tmp/moodle.zip \
    && unzip -q /tmp/moodle.zip -d /tmp/ \
    && find /var/www/html -mindepth 1 -delete \
    && cp -a /tmp/moodle/. /var/www/html/ \
    && rm -rf /tmp/moodle /tmp/moodle.zip \
    && chown -R www-data:www-data /var/www/html

WORKDIR /var/www/html

# Copy plugin installation script
COPY install-plugins.sh /usr/local/bin/install-plugins.sh
RUN chmod +x /usr/local/bin/install-plugins.sh

# Copy entrypoint script
COPY docker-entrypoint.sh /usr/local/bin/docker-entrypoint.sh
RUN chmod +x /usr/local/bin/docker-entrypoint.sh

# Install plugins during build
RUN /usr/local/bin/install-plugins.sh

# Backup Moodle+plugins for bootstrap when host ./moodle is empty
RUN cp -a /var/www/html /usr/src/moodle-backup

# Create moodledata directory and symlink for Moodle installer default path
# Moodle suggests /var/www/moodledata (parent of html); symlink to our /var/moodledata
RUN mkdir -p /var/moodledata \
    && chown -R www-data:www-data /var/moodledata \
    && chmod -R 777 /var/moodledata \
    && ln -sf /var/moodledata /var/www/moodledata

# Configure PHP for development and Moodle requirements
RUN echo "display_errors = On" >> /usr/local/etc/php/conf.d/docker-php-dev.ini \
    && echo "error_reporting = E_ALL" >> /usr/local/etc/php/conf.d/docker-php-dev.ini \
    && echo "log_errors = On" >> /usr/local/etc/php/conf.d/docker-php-dev.ini \
    && echo "max_input_vars = 5000" >> /usr/local/etc/php/conf.d/docker-php-dev.ini

ENTRYPOINT ["/usr/local/bin/docker-entrypoint.sh"]
CMD ["apache2-foreground"]
