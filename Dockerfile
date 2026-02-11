FROM moodle:4.4-apache

# Install git and unzip for plugin installation
RUN apt-get update && apt-get install -y \
    git \
    unzip \
    && rm -rf /var/lib/apt/lists/*

# Set working directory
WORKDIR /var/www/html

# Copy plugin installation script
COPY install-plugins.sh /usr/local/bin/install-plugins.sh
RUN chmod +x /usr/local/bin/install-plugins.sh

# Copy entrypoint script
COPY docker-entrypoint.sh /usr/local/bin/docker-entrypoint.sh
RUN chmod +x /usr/local/bin/docker-entrypoint.sh

# Install plugins during build
RUN /usr/local/bin/install-plugins.sh

# Set proper permissions for moodledata
RUN mkdir -p /var/moodledata && \
    chown -R www-data:www-data /var/moodledata && \
    chmod -R 777 /var/moodledata

# Configure PHP for development
RUN echo "display_errors = On" >> /usr/local/etc/php/conf.d/docker-php-dev.ini && \
    echo "error_reporting = E_ALL" >> /usr/local/etc/php/conf.d/docker-php-dev.ini && \
    echo "log_errors = On" >> /usr/local/etc/php/conf.d/docker-php-dev.ini

# Use custom entrypoint
ENTRYPOINT ["/usr/local/bin/docker-entrypoint.sh"]
CMD ["apache2-foreground"]
