#!/bin/bash
set -e

APP_DIR="/var/www/backend"
REPO_URL="https://github.com/YOUR_USERNAME/laravel.git"

cd $APP_DIR

# Check if it's first deployment
if [ ! -d ".git" ]; then
    echo "First deployment - cloning repository..."
    git clone $REPO_URL .
else
    echo "Pulling latest changes..."
    git fetch origin
    git reset --hard origin/main
fi

# Install dependencies
echo "Installing Composer dependencies..."
composer install --no-dev --optimize-autoloader --no-interaction

# Setup environment
if [ ! -f ".env" ]; then
    echo "Creating .env file..."
    cp .env.example .env
    php artisan key:generate
fi

# Update database credentials
echo "Updating database configuration..."
sed -i "s/DB_HOST=.*/DB_HOST=$DB_HOST/" .env
sed -i "s/DB_DATABASE=.*/DB_DATABASE=$DB_NAME/" .env
sed -i "s/DB_USERNAME=.*/DB_USERNAME=$DB_USER/" .env
sed -i "s/DB_PASSWORD=.*/DB_PASSWORD=$DB_PASS/" .env

# Run migrations
echo "Running database migrations..."
php artisan migrate --force

# Optimize application
echo "Optimizing application..."
php artisan config:cache
php artisan route:cache
php artisan view:cache

# Set permissions
echo "Setting permissions..."
sudo chown -R ubuntu:www-data $APP_DIR
sudo chmod -R 775 $APP_DIR/storage
sudo chmod -R 775 $APP_DIR/bootstrap/cache

# Restart services
echo "Restarting services..."
sudo systemctl restart php8.2-fpm
sudo systemctl reload nginx

echo "Deployment completed successfully at $(date)"