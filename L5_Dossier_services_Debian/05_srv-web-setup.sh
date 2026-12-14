#!/bin/sh
# SRV-WEB - configuration au premier demarrage (Stage BTS SISR Mediaschool, Rawad)
# Nginx + HTTPS auto-signe + durcissement SSH + UFW + mises a jour auto
exec >>/var/log/srv-web-setup.log 2>&1
echo "=== Debut $(date) ==="
set -x

# 1. Page de test
cat > /var/www/html/index.html <<'EOF'
<!DOCTYPE html>
<html lang="fr">
<head><meta charset="utf-8"><title>SRV-WEB - lab.mediaschool.local</title></head>
<body>
  <h1>SRV-WEB op&eacute;rationnel</h1>
  <p>VLAN 40 - 192.168.40.20 - Maquette BTS SISR Mediaschool</p>
</body>
</html>
EOF

# 2. Masquer la version de Nginx
sed -i 's/^\s*#\s*server_tokens off;/\tserver_tokens off;/' /etc/nginx/nginx.conf
grep -q '^\s*server_tokens off;' /etc/nginx/nginx.conf || sed -i '/^http {/a \\tserver_tokens off;' /etc/nginx/nginx.conf

# 3. Certificat auto-signe
if [ ! -f /etc/ssl/private/srv-web.key ]; then
  openssl req -x509 -nodes -days 365 -newkey rsa:2048 \
    -keyout /etc/ssl/private/srv-web.key \
    -out /etc/ssl/certs/srv-web.crt \
    -subj "/CN=srv-web.lab.mediaschool.local"
  chmod 600 /etc/ssl/private/srv-web.key
fi

# 4. Site HTTPS avec redirection 80 -> 443
[ -f /etc/nginx/sites-available/default.bak ] || cp /etc/nginx/sites-available/default /etc/nginx/sites-available/default.bak
cat > /etc/nginx/sites-available/default <<'EOF'
server {
    listen 80 default_server;
    server_name srv-web.lab.mediaschool.local www.lab.mediaschool.local;
    return 301 https://$host$request_uri;
}

server {
    listen 443 ssl default_server;
    server_name srv-web.lab.mediaschool.local www.lab.mediaschool.local;

    ssl_certificate     /etc/ssl/certs/srv-web.crt;
    ssl_certificate_key /etc/ssl/private/srv-web.key;
    ssl_protocols       TLSv1.2 TLSv1.3;

    root /var/www/html;
    index index.html;

    add_header X-Content-Type-Options nosniff;
    add_header X-Frame-Options SAMEORIGIN;

    access_log /var/log/nginx/srv-web_access.log;
    error_log  /var/log/nginx/srv-web_error.log;
}
EOF
nginx -t && systemctl restart nginx
systemctl enable nginx

# 5. Durcissement SSH
cat > /etc/ssh/sshd_config.d/10-durcissement.conf <<'EOF'
PermitRootLogin no
MaxAuthTries 3
EOF
systemctl restart ssh

# 6. Pare-feu UFW
ufw default deny incoming
ufw default allow outgoing
ufw allow from 192.168.30.0/24 to any port 22 proto tcp comment 'SSH VLAN 30 ADMIN'
ufw allow 80/tcp comment 'HTTP'
ufw allow 443/tcp comment 'HTTPS'
ufw --force enable

# 7. Mises a jour de securite automatiques
cat > /etc/apt/apt.conf.d/20auto-upgrades <<'EOF'
APT::Periodic::Update-Package-Lists "1";
APT::Periodic::Unattended-Upgrade "1";
EOF

touch /var/lib/srv-web-setup.done
systemctl disable srv-web-setup.service
echo "=== Fin $(date) ==="
