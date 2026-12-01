# Mission 2 – Serveur web SRV-WEB (Rawad)

**Responsable :** Rawad (Stagiaire 3)
**Rôle :** serveur web Nginx de la maquette, joignable depuis tous les VLANs

## 0. Fiche d'identité (plan d'adressage de l'équipe)

| Paramètre | Valeur |
|---|---|
| Nom d'hôte | `srv-web` (FQDN `srv-web.lab.mediaschool.local`) |
| Système | VM Debian 13 (trixie) |
| VLAN | 40 – SERVEURS |
| Adresse IP | 192.168.40.20/24 (255.255.255.0) |
| Passerelle | 192.168.40.1 (VIP HSRP R1/R2) |
| DNS | 192.168.40.10 (SRV-DNS, Paula), domaine `lab.mediaschool.local` |
| Services | HTTP 80, HTTPS 443, SSH 22 (depuis le VLAN 30 uniquement) |

## 1. Points à vérifier avant de créer la VM

- [ ] **Port du switch** : le PC hôte doit être branché sur un port **access VLAN 40** de SW1 ou SW2 (demander le numéro du port à Paula ou Liam).
- [ ] **Port-security** : si le port est sécurisé avec une limite d'adresses MAC, en prévoir **2** (le PC et la VM en mode pont), sinon le port passe en err-disabled.
- [ ] **Enregistrement DNS** : demander à Paula d'ajouter `srv-web` et `www` → 192.168.40.20.
- [ ] **ACL des routeurs** : vérifier avec Paula et Liam que le trafic 80/443 vers 192.168.40.20 est bien autorisé.

## 2. Création de la VM (VirtualBox, mode pont)

| Réglage | Valeur proposée |
|---|---|
| Nom | srv-web |
| ISO | debian-13-netinst |
| CPU / RAM | 1 vCPU / 1 Go |
| Disque | 10 Go (VDI, dynamique) |
| Réseau | Carte 1 en **Accès par pont (Bridged)** sur la carte Ethernet du PC reliée au switch (pas le Wi-Fi) |

À l'installation de Debian : sans interface graphique, cocher uniquement **SSH server** et **standard system utilities**, puis créer un utilisateur personnel (`rawad`).

## 3. Configuration réseau

`/etc/network/interfaces` (sous VirtualBox l'interface s'appelle souvent `enp0s3`, à vérifier avec `ip a`) :

```
auto enp0s3
iface enp0s3 inet static
    address 192.168.40.20/24
    gateway 192.168.40.1
```

`/etc/resolv.conf` :

```
domain lab.mediaschool.local
search lab.mediaschool.local
nameserver 192.168.40.10
```

```bash
hostnamectl set-hostname srv-web
systemctl restart networking
ip a ; ip r                      # vérifier l'IP et la route par défaut
ping -c 3 192.168.40.1           # passerelle HSRP
ping -c 3 192.168.40.10          # DNS
ping -c 3 1.1.1.1                # Internet via NAT
```

## 4. Installation de Nginx

```bash
apt update && apt full-upgrade -y
apt install -y nginx curl
systemctl enable --now nginx
```

Page de test `/var/www/html/index.html` :

```html
<!DOCTYPE html>
<html lang="fr">
<head><meta charset="utf-8"><title>SRV-WEB – lab.mediaschool.local</title></head>
<body>
  <h1>SRV-WEB opérationnel</h1>
  <p>VLAN 40 – 192.168.40.20 – Maquette BTS SISR Mediaschool</p>
</body>
</html>
```

Masquer la version de Nginx dans `/etc/nginx/nginx.conf`, bloc `http { }` :

```
server_tokens off;
```

```bash
nginx -t && systemctl reload nginx
curl -I http://localhost         # attendu : HTTP/1.1 200 OK, sans numéro de version
```

## 5. HTTPS (certificat auto-signé)

```bash
openssl req -x509 -nodes -days 365 -newkey rsa:2048 \
  -keyout /etc/ssl/private/srv-web.key \
  -out /etc/ssl/certs/srv-web.crt \
  -subj "/CN=srv-web.lab.mediaschool.local"
```

`/etc/nginx/sites-available/default` (remplace le contenu) :

```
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
```

```bash
nginx -t && systemctl reload nginx
```

## 6. Durcissement de la VM

Pare-feu local (UFW). Ouvrir SSH **avant** d'activer UFW :

```bash
apt install -y ufw
ufw default deny incoming
ufw default allow outgoing
ufw allow from 192.168.30.0/24 to any port 22 proto tcp   # SSH : VLAN ADMIN uniquement
ufw allow 80/tcp
ufw allow 443/tcp
ufw enable
ufw status verbose
```

Durcissement SSH, `/etc/ssh/sshd_config` :

```
PermitRootLogin no
MaxAuthTries 3
```

```bash
systemctl restart ssh
```

Mises à jour de sécurité automatiques :

```bash
apt install -y unattended-upgrades
dpkg-reconfigure -plow unattended-upgrades
```

## 7. Vérifications à faire (preuves pour le cahier de recette L7)

| Test | Commande / action | Résultat attendu |
|---|---|---|
| Service actif | `systemctl status nginx` | active (running) |
| Ports en écoute | `ss -tlnp` | 22, 80 et 443 |
| Depuis un poste VLAN 10 / 20 | navigateur → `https://srv-web.lab.mediaschool.local` | page de test affichée |
| Redirection HTTP | `curl -I http://192.168.40.20` | 301 vers https |
| Résolution DNS | `nslookup srv-web.lab.mediaschool.local` | 192.168.40.20 |
| SSH depuis le VLAN 30 | `ssh rawad@192.168.40.20` | connexion OK |
| SSH depuis le VLAN 10 | `ssh rawad@192.168.40.20` | refusé ou timeout |
| Version masquée | `curl -kI https://192.168.40.20` | `Server: nginx`, sans version |
| Journaux | `tail /var/log/nginx/srv-web_access.log` | requêtes des tests visibles |

## 8. Retour arrière

- Nginx : `systemctl stop nginx`, puis restaurer `/etc/nginx/sites-available/default` (faire une copie `.bak` avant toute modification).
- UFW : `ufw disable` (depuis la console VirtualBox si SSH est coupé).
- VM : instantané VirtualBox **avant** chaque grosse étape (après l'installation, après Nginx, après le durcissement).
