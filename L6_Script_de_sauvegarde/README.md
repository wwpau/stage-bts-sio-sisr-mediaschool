# L6 — Script de sauvegarde automatique (`SRV-DNS` vers `SRV-BACKUP`)

## 1. Objectif
Mettre en place une sauvegarde automatique de la configuration DNS (`/etc/bind/`) depuis le serveur `SRV-DNS` vers le serveur `SRV-BACKUP` (`/srv/backups/files/`). La sauvegarde est compressée en `.tar.gz`, envoyée via **SSH avec une clé sans mot de passe** et lancée tous les jours automatiquement avec `cron`.

---

## 2. Machines utilisées

| Rôle | Machine | IP | Système | Dossier |
| :--- | :--- | :--- | :--- | :--- |
| **Source** | `SRV-DNS` | `192.168.40.10` | Debian 13 | `/etc/bind/` (à sauvegarder) |
| **Destination** | `SRV-BACKUP` | `192.168.40.40` | Debian 13 | `/srv/backups/files/` (stockage) |

---

## 3. Configuration mise en place

### 3.1. Création du dossier de sauvegarde sur `SRV-BACKUP`
J'ai créé le dossier où seront stockées les archives et appliqué les droits nécessaires :

```bash
mkdir -p /srv/backups/files
chmod 755 /srv/backups/files
```

### 3.2. Connexion SSH sans mot de passe (clé Ed25519)
Pour que le `cron` puisse lancer la sauvegarde tout seul sans demander de mot de passe, j'ai généré une clé SSH sur `SRV-DNS` et ajouté la clé publique sur `SRV-BACKUP` :

* **Sur `SRV-DNS` :**
```bash
ssh-keygen -t ed25519 -f /root/.ssh/id_ed25519_backup -N ""
```

* **Sur `SRV-BACKUP` :**
```bash
mkdir -p /root/.ssh && chmod 700 /root/.ssh
cat clave.pub >> /root/.ssh/authorized_keys
chmod 600 /root/.ssh/authorized_keys
```

### 3.3. Création du script `/usr/local/bin/backup_infra.sh`
Ce script compresse `/etc/bind/` et l'envoie directement par SSH sur `SRV-BACKUP` avec la date du jour dans le nom du fichier. Il écrit aussi chaque exécution dans `/var/log/backup_infra.log`.

```bash
#!/usr/bin/env bash
set -euo pipefail

DATE=$(date +%F_%H-%M)
BACKUP_HOST="192.168.40.40"
BACKUP_USER="root"
SSH_KEY="/root/.ssh/id_ed25519_backup"
LOG_FILE="/var/log/backup_infra.log"

echo "[$DATE] inicio del respaldo desde $(hostname)" \vert{} tee -a "$LOG_FILE"
tar -czf - /etc/bind/ | ssh -i "$SSH_KEY" -o StrictHostKeyChecking=accept-new "$BACKUP_USER@$BACKUP_HOST" "cat > /srv/backups/files/bind_$DATE.tar.gz" \vert{} tee -a "$LOG_FILE"
echo "[$DATE] Fin del respaldo" | tee -a "$LOG_FILE"
```

J'ai ensuite donné les droits d'exécution au script sur `SRV-DNS` :
```bash
chmod 700 /usr/local/bin/backup_infra.sh
chown root:root /usr/local/bin/backup_infra.sh
```

### 3.4. Automatisation avec `cron`
J'ai ajouté la tâche dans le `crontab` de `root` sur `SRV-DNS` pour que le script tourne tous les jours à **2h00 du matin** :

```bash
(crontab -l 2>/dev/null || true; echo "0 2 * * * /usr/local/bin/backup_infra.sh") | crontab -
```

---

## 4. Tests et vérifications

### 4.1. Test manuel du script sur `SRV-DNS`
J'ai lancé `/usr/local/bin/backup_infra.sh` à la main : la connexion SSH fonctionne sans mot de passe et la sauvegarde se termine sans erreur.

![Exécution du script backup_infra.sh sur SRV-DNS](captures/01_execution_script_srv_dns.png)

### 4.2. Vérification du fichier sur `SRV-BACKUP`
J'ai vérifié que l'archive est bien arrivée dans `/srv/backups/files/` avec une taille valide :

```bash
ls -lh /srv/backups/files
# Résultat : -rw-r--r-- 1 root root 902 9 déc. 10:18 bind_2026-12-09_10-18.tar.gz
```

![Vérification de l'archive sur SRV-BACKUP](captures/02_verification_archive_srv_backup.png)

### 4.3. Vérification du `cron` et des logs sur `SRV-DNS`
J'ai contrôlé que la tâche est bien enregistrée dans `crontab -l` et que les logs s'écrivent correctement dans `/var/log/backup_infra.log` :

![Planification cron et journalisation sur SRV-DNS](captures/03_cron_et_logs_srv_dns.png)

---

## 5. Restauration en cas de problème
Si la configuration DNS est perdue sur `SRV-DNS`, on peut la récupérer depuis `SRV-BACKUP` avec ces commandes :

```bash
scp /srv/backups/files/bind_2026-12-09_10-18.tar.gz root@192.168.40.10:/tmp/
# Sur SRV-DNS :
tar -xzf /tmp/bind_2026-12-09_10-18.tar.gz -C /
named-checkconf && systemctl restart bind9
```

---

## 6. Test réel de restauration (11 décembre 2026)
Pour valider réellement la sauvegarde conformément au cahier des charges, la restauration a été testée entre `SRV-BACKUP` et `SRV-DNS` :

### 6.1. Etape 1 — Vérification réseau et archive sur `SRV-BACKUP`
```bash
ip -br a
ping -c 3 192.168.40.10
ls -lh /srv/backups/files/
```

![Etape 1 — Vérification réseau et archive sur SRV-BACKUP](captures/Etape-1.png)

### 6.2. Etape 2 — Transfert de l'archive vers `SRV-DNS` via `SCP`
Le transfert vers `/tmp/` sur `SRV-DNS` a été effectué via le compte administrateur `paula` :

```bash
scp /srv/backups/files/bind_2026-12-09_10-18.tar.gz paula@192.168.40.10:/tmp/
```

![Etape 2 — Transfert de l'archive vers SRV-DNS](captures/Etape-2.png)

### 6.3. Etape 3 — Extraction et validation du service `BIND9` sur `SRV-DNS`
```bash
su -
cp -a /etc/bind /tmp/bind_antes_restaurar
tar -xzf /tmp/bind_2026-12-09_10-18.tar.gz -C /
named-checkconf && named-checkzone lab.mediaschool.local /etc/bind/db.lab.mediaschool.local
systemctl restart bind9 && systemctl is-active bind9
dig @127.0.0.1 srv-dns.lab.mediaschool.local +short
dig @127.0.0.1 srv-backup.lab.mediaschool.local +short
```

![Etape 3 — Validation de la restauration et du service BIND9 sur SRV-DNS](captures/Etape-3.png)
