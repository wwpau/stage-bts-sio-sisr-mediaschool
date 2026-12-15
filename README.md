# Sécurisation et mise en œuvre d'une infrastructure systèmes et réseaux

![BTS SIO](https://img.shields.io/badge/Formation-BTS%20SIO%20Option%20SISR-blue)
![Structure](https://img.shields.io/badge/Structure-Mediaschool%20Toulouse-purple)
![Statut](https://img.shields.io/badge/Statut-En%20cours-orange)

**Organisme d'accueil :** Campus Mediaschool Toulouse  
**Tuteur entreprise / pédagogique :** Mohamed Ledjiar  
**Période :** Novembre – Décembre 2026  

---

## 1. Présentation générale et objectifs du projet

Ce dépôt centralise l'ensemble de la documentation technique, des schémas d'architecture, des configurations, des scripts d'automatisation et des preuves de tests réalisés dans le cadre du stage de 2ᵉ année de **BTS Services Informatiques aux Organisations (option SISR)**.

Le projet s'articule autour de deux missions complémentaires :
* **Mission 1 — Administration et sécurisation de Proxmox (Distanciel) :** Réalisation d'un état des lieux de l'hyperviseur existant, application du principe du moindre privilège sur les comptes et rôles, durcissement de la sécurité (pare-feu, mises à jour, NTP, journalisation) et mise en place d'un script automatisé (`cron`) de surveillance et de relance du tunnel **Tailscale**.
* **Mission 2 — Infrastructure réseau redondante et services Debian (Présentiel) :** Conception et déploiement d'une maquette physique segmentée en 4 VLANs avec routage inter-VLAN, haute disponibilité de passerelle via **HSRP**, sécurisation niveau 2 (**Port Security**, **DHCP Snooping**, **DAI**, **SPAN/Wireshark**), filtrage **SSH par ACL**, accès Internet **NAT/PAT** et déploiement de services d'infrastructure sous **Debian** (DNS BIND9, Web, Base de données et VM de sauvegarde `rsync`).

---

## 2. Équipe projet et répartition des responsabilités

| Stagiaire | Compte GitHub | Mission 1 : Proxmox | Mission 2 : Réseau Cisco & Services Debian |
| :--- | :--- | :--- | :--- |
| **Paula** | `@wwpau` | État des lieux initial, script de surveillance/relance **Tailscale + cron** (logs et tests) | **R1 + SW1** (VLANs, routage inter-VLAN, DHCP, HSRP Actif, sécurité L2), **DNS (BIND9)**, **VM Backup (`rsync`)** |
| **Liam** | `@Liam-hub35` | Audit des comptes, groupes, rôles et matrice des droits (moindre privilège) | **R2 + SW2** (VLANs, DHCP, HSRP Standby, sécurité L2, liaisons R1-R2 / Trunk-LACP), **Base de données** |
| **Rawad** | `@rawado2003-ux` | Durcissement Proxmox (pare-feu, ports exposés, politique de mises à jour, NTP et logs) | **NAT/WAN, SSH + ACLs (VLAN 30), SPAN/Wireshark**, **Serveur Web**, Cahier de recette |

> *Note : Des revues croisées sont effectuées sur chaque module afin de garantir la cohérence technique et la maîtrise globale de l'architecture par l'ensemble de l'équipe.*

---

## 3. Architecture logique et plan d'adressage

L'infrastructure réseau repose sur quatre VLANs isolés avec passerelles virtuelles redondantes (HSRP) :

| VLAN ID | Nom / Service | Réseau proposé | Passerelle virtuelle HSRP | Usage attendu |
| :---: | :--- | :--- | :--- | :--- |
| **10** | `DIRECTION` | `192.168.10.0/24` | `192.168.10.1` | Postes et équipements du service Direction |
| **20** | `RH` | `192.168.20.0/24` | `192.168.20.1` | Postes et équipements des Ressources Humaines |
| **30** | `ADMIN` | `192.168.30.0/24` | `192.168.30.1` | Administration des équipements réseau et accès SSH exclusif |
| **40** | `SERVEURS` | `192.168.40.0/24` | `192.168.40.1` | Machines virtuelles Debian et services d'infrastructure (VirtualBox Bridged) |

*(Le plan d'adressage détaillé incluant les adresses physiques de R1, R2, SW1, SW2, les plages DHCP exclues et les VMs est documenté dans le dossier `L4_Schemas_reseau/`).*

---

## 4. Structure du dépôt et suivi des livrables (L1 à L9)

Chaque dossier à la racine du dépôt correspond directement aux livrables définis dans le cahier des charges :

| Dossier | N° | Livrable attendu | Contenu minimal | Responsable(s) | Statut |
| :--- | :---: | :--- | :--- | :--- | :---: |
| [`L1_Dossier_audit_Proxmox/`](./L1_Dossier_audit_Proxmox) | **L1** | Dossier d'audit Proxmox | État initial, comptes/rôles, matrice des droits, risques et mesures appliquées | Paula / Liam / Rawad | 🟡 En cours |
| [`L2_Script_Tailscale_cron/`](./L2_Script_Tailscale_cron) | **L2** | Script Tailscale + cron | Code commenté, procédure d'installation, fréquence, journaux et tests | Paula | 🟢 Terminé |
| [`L3_Configurations_Cisco/`](./L3_Configurations_Cisco) | **L3** | Configurations Cisco | Configurations sauvegardées et commentées de `R1`, `R2`, `SW1` et `SW2` | Paula / Liam / Rawad | 🟡 En cours |
| [`L4_Schemas_reseau/`](./L4_Schemas_reseau) | **L4** | Schémas réseau | Schéma physique et logique, VLAN, trunks, liaisons, passerelles et plan IP (Excel) | Paula (Équipe) | 🟢 Terminé |
| [`L5_Dossier_services_Debian/`](./L5_Dossier_services_Debian) | **L5** | Dossier services Debian | Installation et configuration DNS (BIND9), Web, Base de données et VM Backup | Paula / Liam / Rawad | 🟡 En cours |
| [`L6_Script_de_sauvegarde/`](./L6_Script_de_sauvegarde) | **L6** | Script de sauvegarde | Script `tar` + SSH (clé Ed25519), planification cron, logs et restauration | Paula | 🟢 Terminé |
| [`L7_Dossier_de_tests/`](./L7_Dossier_de_tests) | **L7** | Dossier de tests | Scénarios de recette, résultats, captures et anomalies | Paula / Rawad / Équipe | 🟡 En cours |
| [`L8_Guide_exploitation/`](./L8_Guide_exploitation) | **L8** | Guide d'exploitation | Procédures courantes, montage maquette, récupération ROMMON, sauvegarde/restauration et dépannage | Paula / Équipe | 🟡 En cours |
| [`L9_Soutenance_demonstration/`](./L9_Soutenance_demonstration) | **L9** | Soutenance / démonstration | Support de présentation de l'architecture, démonstration et bilan | Équipe | ⚪ À faire |

> **Suivi d'avancement :** Les livrables individuels `L2`, `L4` et `L6` sont finalisés. Pour les livrables partagés marqués `🟡 En cours`, l'ensemble du périmètre attribué à Paula est également terminé et validé (`L1` état initial Proxmox, `L3` configurations `R1`/`SW1`, `L5` DNS BIND9 et préparation `SRV-BACKUP`, `L7` recette du Bloc 1 et des services VLAN 40, `L8` guides de montage maquette et récupération ROMMON).

---

## 5. Planning prévisionnel

| Phase | Intitulé | Travaux principaux | Jalon de validation |
| :---: | :--- | :--- | :--- |
| **1** | **Cadrage** | Prise de connaissance, inventaire, règles de sécurité, validation du plan IP | Architecture et périmètre validés |
| **2** | **Proxmox** | Audit des comptes et droits, sécurisation, script Tailscale et tâche cron | Droits vérifiés et relance testée |
| **3** | **Réseau L2** | VLAN, ports access, trunks, interconnexion SW1-SW2, Port Security, DHCP Snooping, DAI, SPAN | Segmentation et protections L2 testées |
| **4** | **Routage / HA** | DHCP, routage inter-VLAN, HSRP, ACL SSH, NAT et accès Internet | Connectivité et bascule HSRP validées |
| **5** | **Services** | VMs Debian, DNS BIND9, Web, Base de données, VM Backup et script `rsync` | Services joignables et restauration réussie |
| **6** | **Recette** | Tests de sécurité, tests de panne, corrections, documentation et soutenance | Livrables remis |

---

## 6. Règles de sécurité et de contribution

1. **Aucune intervention sur la production sans accord :** Toute modification sur l'environnement Proxmox du campus est précédée d'une sauvegarde datée et validée par le tuteur.
2. **Confidentialité stricte (Zéro secret sur Git) :** Aucun mot de passe, clé privée SSH, token d'authentification Tailscale ou donnée sensible ne doit être poussé dans ce dépôt. Utiliser systématiquement des variables ou valeurs génériques (`<MOT_DE_PASSE>`, `<IP_PUBLIQUE>`).
3. **Organisation des fichiers :** Déposer chaque fichier dans son dossier `L1` à `L9` dédié avec un nom explicite et numéroté (ex. `01_etat_initial.md`, `02_matrice_droits.md`) afin d'éviter les conflits d'édition entre membres de l'équipe.
4. **Traçabilité :** Rédiger des messages de commit clairs décrivant l'action réalisée (ex. `docs(L1): ajout etat des lieux initial Proxmox`).
