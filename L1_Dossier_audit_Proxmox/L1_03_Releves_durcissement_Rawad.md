# L1 – Relevés de sécurité Proxmox pve1 (état « avant »)

**Auteur :** Rawad (Stagiaire 3) – **Date :** 30/11/2026
**Périmètre :** relevés en **lecture seule** dans le Shell du nœud pve1, autorisés par le tuteur. Aucune modification de configuration.
**Complète :** l'état initial (Paula) et l'audit des comptes (Liam).

---

## 1. Résultats des relevés

### 1.1 Version et mises à jour

| Élément | Constat |
|---|---|
| Version | pve-manager 9.2.28, noyau 7.0.14-29-pve |
| Mises à jour en attente | **70 paquets** |
| Dont paquets sensibles | pve-manager 9.2.28 → 9.3.1, proxmox-kernel 7.0.14-29 → 7.0.14-31, qemu-server 9.2.15 → 9.2.24, libc6 (correctif sécurité Debian) |
| Dépôts | `pve-no-subscription` actif ; `pve-enterprise` et `ceph enterprise` désactivés ; Debian trixie + trixie-security ; dépôt Tailscale |

### 1.2 Pare-feu et services exposés

| Élément | Constat |
|---|---|
| Pare-feu Proxmox | `Status: disabled/running` – aucun fichier `cluster.fw`, aucune règle |
| Restriction de l'interface web | Pas de `/etc/default/pveproxy` → aucune restriction `ALLOW_FROM` |
| fail2ban | **Inactif** (aucune protection contre le brute force) |

Ports en écoute :

| Port | Service | Écoute | Commentaire |
|---|---|---|---|
| 8006/tcp | pveproxy (interface web) | toutes les interfaces | joignable depuis vmbr0, Tailscale **et les bridges des étudiants** |
| 3128/tcp | spiceproxy | toutes les interfaces | console SPICE, idem |
| 22/tcp | sshd | toutes les interfaces | idem |
| 111/tcp+udp | rpcbind | toutes les interfaces | **inutile** (pas de NFS) – à désactiver |
| 85/tcp | pvedaemon | 127.0.0.1 | local uniquement, OK |
| 25/tcp | postfix | 127.0.0.1 | local uniquement, OK |
| 323/udp | chronyd | 127.0.0.1 | local uniquement, OK |
| 41641/udp | tailscaled | toutes | nécessaire au tunnel Tailscale |

### 1.3 SSH

| Paramètre | Valeur | Commentaire |
|---|---|---|
| Port | 22 | |
| PermitRootLogin | **yes** | root peut se connecter par mot de passe |
| PasswordAuthentication | **yes** | |
| PubkeyAuthentication | yes | 2 clés dans `/root/.ssh/authorized_keys` (à identifier) |
| MaxAuthTries | 6 | |

Le Shell du nœud dans l'interface web demande un **compte Linux (PAM)** : en pratique, l'accès se fait avec le **mot de passe root partagé**.

### 1.4 Heure et journaux

| Élément | Constat |
|---|---|
| Fuseau | Europe/Paris |
| NTP | chrony actif, horloge synchronisée (écart ≈ 0,1 ms) – **conforme** |
| Journal systemd | persistant (`/var/log/journal`), 40 Mo, conservation depuis le 16/11/2026 – **conforme**, rétention à définir |
| 2FA | fichier `tfa.cfg` présent, mais l'audit de Liam indique qu'aucun compte n'a de double authentification → à vérifier dans l'interface |

### 1.5 Réseau, routage et NAT des bridges

| Élément | Constat |
|---|---|
| vmbr0 | 10.31.0.10/24, passerelle 10.31.0.1, sur nic0 |
| Routage IPv4 | `ip_forward = 1` |
| Chaîne FORWARD | **politique par défaut ACCEPT** |
| NAT (MASQUERADE vers vmbr0) | 172.16.0.0/24 (vmbr20), 192.168.30.0/24 (vmbr30), 172.16.1.0/24 (vmbr50), 10.20.50.0/24 (vmbr70), 10.10.90.0/24 (vmbr90) |
| Configuration | règles `post-up iptables` dans `/etc/network/interfaces` |
| Sauvegardes | `/etc/pve/jobs.cfg` absent → **aucune tâche de sauvegarde planifiée** |

---

## 2. Analyse des risques

| # | Risque | Gravité | Preuve |
|---|---|---|---|
| R1 | Interface web 8006, SPICE 3128 et SSH 22 joignables depuis tous les réseaux, y compris les VMs des étudiants (l'hôte a une IP sur chaque bridge) | 🔴 Critique | pare-feu désactivé, écoute sur `*` |
| R2 | Connexion root par mot de passe en SSH, sans fail2ban ; mot de passe root partagé (Shell web) | 🔴 Critique | `PermitRootLogin yes`, fail2ban inactif |
| R3 | Aucune isolation entre les bridges : avec `ip_forward=1` et FORWARD en ACCEPT, une VM d'un étudiant peut joindre les réseaux des autres | 🔴 Critique | `iptables -S FORWARD` |
| R4 | Aucune sauvegarde planifiée des VMs | 🔴 Critique | pas de `jobs.cfg` |
| R5 | 70 mises à jour en attente, dont pve-manager, noyau, qemu-server et libc6 | 🟠 Moyen | `apt list --upgradable` |
| R6 | rpcbind (111) exposé sans utilité | 🟠 Moyen | `ss -tulpn` |
| R7 | 2 clés SSH root non identifiées | 🟠 Moyen | `authorized_keys` |
| R8 | Règles NAT gérées à la main dans `/etc/network/interfaces` (fragile, non documenté) | 🟢 Faible | fichier interfaces |
| — | NTP et journalisation | ✅ Conforme | chrony synchronisé, journal persistant |

---

## 3. Mesures proposées (à valider par le tuteur – non appliquées)

| # | Mesure | Traite | Retour arrière |
|---|---|---|---|
| M1 | Sauvegarde préalable de `/etc/pve`, `/etc/network/interfaces`, `/etc/ssh/sshd_config` | toutes | restauration des fichiers |
| M2 | Pare-feu Proxmox : IPSet `management` = postes admin de 10.31.0.0/24 + Tailscale 100.64.0.0/10 ; entrée autorisée sur 8006/22/3128 depuis `management` uniquement ; politique d'entrée DROP ; activation au niveau nœud puis Datacenter, avec une session SSH ouverte | R1 | `pve-firewall stop` (console/iDRAC) |
| M3 | Isolation des bridges : bloquer le FORWARD entre bridges étudiants, ne garder que bridge → vmbr0 (Internet) | R3 | suppression de la règle |
| M4 | SSH : `PermitRootLogin prohibit-password` après vérification des clés, installation de fail2ban (sshd + interface Proxmox) | R2, R7 | restauration de `sshd_config`, `systemctl stop fail2ban` |
| M5 | Nouveau mot de passe root réservé au professeur, 2FA TOTP sur root@pam et les comptes administrateurs | R2 | désactivation de la 2FA par root en console |
| M6 | Désactiver rpcbind (`systemctl disable --now rpcbind rpcbind.socket`) | R6 | `systemctl enable --now rpcbind` |
| M7 | Procédure de mise à jour : sauvegarde des VMs critiques → fenêtre de maintenance (VMs arrêtées) → `apt full-upgrade` → reboot (nouveau noyau) → vérification | R5 | démarrage sur l'ancien noyau (menu GRUB) |
| M8 | Sauvegardes : tâche vzdump planifiée vers une cible externe (PBS ou NFS) ; à défaut, stockage Directory dédié sur raid6-vm (même serveur – risque à signaler) | R4 | suppression de la tâche |

**Ordre conseillé :** M1 → M5 → M2 → M3 → M4 → M6 → M7 → M8, puis retrait du rôle Administrator au groupe IRIS-2 (Liam), en dernier.

**Points de coordination :**
- **Paula (Tailscale)** : M2 doit autoriser `tailscale0` / 100.64.0.0/10, sinon l'accès à distance est perdu alors que son script considère le tunnel comme opérationnel.
- **Liam (droits)** : le pare-feu n'est efficace que si les étudiants ne sont plus Administrator.
- **Mission 2** : vmbr30 utilise 192.168.30.0/24, la même plage que le VLAN 30 de la maquette → conflit de routes possible si un poste de la maquette est aussi sur Tailscale.
