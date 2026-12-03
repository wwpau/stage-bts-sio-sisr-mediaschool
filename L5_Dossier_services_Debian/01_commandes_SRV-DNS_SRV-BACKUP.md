# Commandes et configurations — Serveurs VLAN 40 (`SRV-DNS` & `SRV-BACKUP`)

Documentation technique des commandes et fichiers de configuration déployés pour les serveurs de la **VLAN 40 (`192.168.40.0/24`)** dans le cadre du projet d'infrastructure réseau.

## Récapitulatif de l'architecture (VLAN 40)

| Serveur | Hostname | Adresse IP / Masque | Passerelle | DNS / Domaine | Rôle |
| :--- | :--- | :--- | :--- | :--- | :--- |
| **SRV-DNS** | `srv-dns` | `192.168.40.10/24` | `192.168.40.1` | `127.0.0.1` (`lab.mediaschool.local`) | Serveur DNS autoritaire (BIND9) |
| **SRV-BACKUP** | `srv-backup` | `192.168.40.40/24` | `192.168.40.1` | `192.168.40.10` (`lab.mediaschool.local`) | Serveur de sauvegarde (`rsync` / SSH) |

---

## 1. Déploiement de `SRV-DNS` (`192.168.40.10/24`)

### 1.1 Identité et réseau statique

```bash
hostnamectl set-hostname srv-dns
```

Fichier `/etc/network/interfaces` :

```text
auto enp0s3
iface enp0s3 inet static
    address 192.168.40.10
    netmask 255.255.255.0
    gateway 192.168.40.1
    dns-nameservers 127.0.0.1
    dns-search lab.mediaschool.local
```

Application de la configuration réseau :

```bash
systemctl restart networking
ip -br a && ip r
```

### 1.2 Installation et configuration de BIND9 (`lab.mediaschool.local`)

```bash
apt update && apt install -y bind9 bind9utils dnsutils
```

Déclaration de la zone directe dans `/etc/bind/named.conf.local` :

```text
zone "lab.mediaschool.local" {
    type master;
    file "/etc/bind/db.lab.mediaschool.local";
};
```

Fichier de zone `/etc/bind/db.lab.mediaschool.local` :

```text
$TTL    604800
@       IN      SOA     ns1.lab.mediaschool.local. admin.lab.mediaschool.local. (
                              2         ; Serial
                         604800         ; Refresh
                          86400         ; Retry
                        2419200         ; Expire
                         604800 )       ; Negative Cache TTL
;
@       IN      NS      ns1.lab.mediaschool.local.
ns1     IN      A       192.168.40.10
srv-dns IN      A       192.168.40.10
srv-backup IN   A       192.168.40.40
```

### 1.3 Validation locale et arrêt propre

```bash
named-checkconf
named-checkzone lab.mediaschool.local /etc/bind/db.lab.mediaschool.local
systemctl restart bind9
systemctl status bind9 --no-pager
dig @127.0.0.1 srv-dns.lab.mediaschool.local +short
dig @127.0.0.1 srv-backup.lab.mediaschool.local +short
systemctl poweroff
```

---

## 2. Déploiement de `SRV-BACKUP` (`192.168.40.40/24`)

### 2.1 Identité et réseau statique

```bash
hostnamectl set-hostname srv-backup
cat /etc/hostname
grep -n "srv-backup" /etc/hosts || echo "127.0.1.1 srv-backup.lab.mediaschool.local srv-backup" >> /etc/hosts
```

Fichier `/etc/network/interfaces` :

```text
auto enp0s3
iface enp0s3 inet static
    address 192.168.40.40
    netmask 255.255.255.0
    gateway 192.168.40.1
    dns-nameservers 192.168.40.10
    dns-search lab.mediaschool.local
```

Application de la configuration réseau :

```bash
systemctl restart networking
ip -br a && ip r
```

### 2.2 Installation des outils de sauvegarde et accès distant

```bash
apt update && apt install -y rsync openssh-server
systemctl is-active ssh
rsync --version
```

### 2.3 Arrêt propre avant raccordement physique

```bash
systemctl poweroff
```

---

## 3. Commandes de vérification sur le réseau physique (VLAN 40)

À exécuter après raccordement des machines virtuelles au port d'accès VLAN 40 (`Gi1/0/40` sur `SW1`) :

```bash
# Sur SRV-BACKUP : vérifier le lien actif, la passerelle et la résolution DNS
ip -br a
ping -c 4 192.168.40.1
ping -c 4 192.168.40.10
getent hosts srv-dns.lab.mediaschool.local
ping -c 4 srv-dns.lab.mediaschool.local
```
