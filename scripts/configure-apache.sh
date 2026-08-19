#!/bin/bash
# ==============================================================================
# Script: configure-apache.sh
# Description: Automated setup script for Apache Web Server, PHP 8.x, MySQL client,
#              and WordPress deployment on Amazon Linux 2023 (EC2 User Data).
# ==============================================================================

set -e

echo "--> Updating system packages..."
dnf update -y

echo "--> Installing Apache (httpd), PHP 8.x runtime, and MariaDB client..."
dnf install -y httpd php php-mysqlnd php-gd php-xml php-mbstring mariadb105

echo "--> Starting and enabling Apache Web Server..."
systemctl start httpd
systemctl enable httpd

echo "--> Downloading WordPress core files..."
cd /var/www/html
wget https://wordpress.org/latest.tar.gz
tar -xzf latest.tar.gz
cp -r wordpress/* .
rm -rf wordpress latest.tar.gz

echo "--> Setting permissions for Apache web user..."
chown -R apache:apache /var/www/html
chmod -R 755 /var/www/html

echo "--> Restarting Apache to apply configurations..."
systemctl restart httpd

echo "=== WordPress and Apache setup completed successfully ==="
