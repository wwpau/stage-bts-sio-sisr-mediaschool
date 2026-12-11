# L7 – Cahier de recette de la maquette

**Rédaction :** Rawad (Stagiaire 3) – **Testeurs :** Paula, Liam, Rawad
**Date de recette :** ___ / ___ / 2026 – **Validé par :** ________________

Légende : ✅ OK · ❌ KO · ⏳ non testé. Chaque test doit avoir une preuve (capture ou sortie de commande).

## 1. Couche 2 – Switchs (SW1 Paula, SW2 Liam)

| # | Test | Commande / action | Résultat attendu | Obtenu | Statut | Preuve |
|---|---|---|---|---|---|---|
| T01 | VLANs créés | `show vlan brief` (SW1 et SW2) | VLANs 10, 20, 30, 40 présents | | ⏳ | |
| T02 | Trunk 802.1Q | `show interfaces trunk` | VLANs autorisés : 10,20,30,40 | | ⏳ | |
| T03 | Agrégat LACP | `show etherchannel summary` | Po en (SU), ports en (P) | | ⏳ | |
| T04 | Port-security | brancher un 2e poste sur un port sécurisé | port en err-disabled / restrict | | ⏳ | |
| T05 | DHCP snooping | `show ip dhcp snooping` | activé sur les VLANs, trunk en trusted | | ⏳ | |
| T06 | DAI | `show ip arp inspection` | activé, aucune erreur sur le trafic légitime | | ⏳ | |

## 2. Couche 3 – Routeurs (R1 Paula, R2 Liam)

| # | Test | Commande / action | Résultat attendu | Obtenu | Statut | Preuve |
|---|---|---|---|---|---|---|
| T07 | Sous-interfaces | `show ip interface brief` | .2 (R1) / .3 (R2) up/up sur chaque VLAN | | ⏳ | |
| T08 | Lien R1–R2 | `ping 10.0.250.2` depuis R1 | succès | | ⏳ | |
| T09 | DHCP | poste VLAN 10 : `ipconfig /all` | IP entre .20 et .200, passerelle .1, DNS 192.168.40.10 | | ⏳ | |
| T10 | Routage inter-VLAN | poste VLAN 10 → `ping 192.168.40.20` | succès | | ⏳ | |
| T11 | HSRP état | `show standby brief` | R1 Active (110), R2 Standby (100) | | ⏳ | |
| T12 | Bascule HSRP | `ping -t 192.168.10.1`, puis éteindre l'interface de R1 | R2 devient Active, ≤ 3 pertes | | ⏳ | |
| T13 | Preempt | rallumer R1 | R1 redevient Active | | ⏳ | |

## 3. WAN / NAT (Rawad)

| # | Test | Commande / action | Résultat attendu | Obtenu | Statut | Preuve |
|---|---|---|---|---|---|---|
| T14 | Accès Internet | poste VLAN 20 → `ping 1.1.1.1` | succès | | ⏳ | |
| T15 | Traduction NAT | `show ip nat translations` | entrées 192.168.x.x → IP WAN 10.0.246.x | | ⏳ | |
| T16 | Résolution externe | `nslookup www.debian.org` | réponse obtenue | | ⏳ | |
| T17 | Bascule WAN (track) | couper le WAN de R1 | R2 prend la main, Internet toujours OK | | ⏳ | |

## 4. Accès d'administration SSH + ACL (Rawad)

| # | Test | Commande / action | Résultat attendu | Obtenu | Statut | Preuve |
|---|---|---|---|---|---|---|
| T18 | SSH depuis le VLAN 30 | `ssh admin@192.168.30.11` (SW1) | connexion OK | | ⏳ | |
| T19 | SSH depuis le VLAN 10 | `ssh admin@192.168.30.11` | refusé | | ⏳ | |
| T20 | Telnet désactivé | `telnet 192.168.30.11` | refusé | | ⏳ | |
| T21 | Compteurs ACL | `show access-lists ACL-SSH-ADMIN` | hits sur permit et deny | | ⏳ | |
| T22 | SSH version 2 | `show ip ssh` | SSH Enabled – version 2.0 | | ⏳ | |

## 5. Supervision SPAN / Wireshark (Rawad)

| # | Test | Commande / action | Résultat attendu | Obtenu | Statut | Preuve |
|---|---|---|---|---|---|---|
| T23 | Session SPAN | `show monitor session 1` | source et destination correctes | | ⏳ | |
| T24 | Capture | Wireshark sur le port destination, ping VLAN 10 → 40 | ICMP visible dans la capture | | ⏳ | |
| T25 | Capture HTTP | filtre `http` ou `tls`, accès au site | trafic vers 192.168.40.20 visible | | ⏳ | |

## 6. Services (VLAN 40)

| # | Test | Commande / action | Résultat attendu | Obtenu | Statut | Preuve |
|---|---|---|---|---|---|---|
| T26 | DNS (Paula) | `nslookup srv-web.lab.mediaschool.local` | 192.168.40.20 | Zone directe `lab.mediaschool.local` active et vérifiée sous BIND9 (`192.168.40.10`) | ✅ OK | [L5 — Config Debian VLAN 40](../L5_Dossier_services_Debian/L5_conf_debian_vlan40.pdf) |
| T27 | Web HTTPS (Rawad) | navigateur → `https://srv-web.lab.mediaschool.local` | page de test affichée | | ⏳ | |
| T28 | Redirection HTTP (Rawad) | `curl -I http://192.168.40.20` | 301 vers https | | ⏳ | |
| T29 | Pare-feu SRV-WEB (Rawad) | SSH vers 192.168.40.20 depuis le VLAN 10 | refusé | | ⏳ | |
| T30 | Base de données (Liam) | connexion au SGBD depuis le client autorisé | OK, refusé depuis les autres | | ⏳ | |
| T31 | Sauvegarde (Paula) | lancer le script, `ls` sur SRV-BACKUP | archive datée présente | `bind_2026-12-09_10-18.tar.gz` présent dans `/srv/backups/files/` (902 octets) | ✅ OK | [Exécution](../L6_Script_de_sauvegarde/captures/01_execution_script_srv_dns.png) · [Archive](../L6_Script_de_sauvegarde/captures/02_verification_archive_srv_backup.png) · [Cron/Logs](../L6_Script_de_sauvegarde/captures/03_cron_et_logs_srv_dns.png) |
| T32 | Restauration (Paula) | restaurer un fichier depuis la sauvegarde | fichier identique | Archive extraite vers `/`, `named-checkconf` et `named-checkzone` OK, `bind9` `active`, résolution `dig` OK | ✅ OK | [Étape 1](../L6_Script_de_sauvegarde/captures/Etape-1.png) · [Étape 2](../L6_Script_de_sauvegarde/captures/Etape-2.png) · [Étape 3](../L6_Script_de_sauvegarde/captures/Etape-3.png) |
[cite: 5, 13, 15, 18, 19, 20]

## 7. Bilan

| Domaine | Tests OK | Tests KO | Remarques |
|---|---|---|---|
| Couche 2 | / 6 | | |
| Couche 3 | / 7 | | |
| WAN / NAT | / 4 | | |
| SSH / ACL | / 5 | | |
| SPAN | / 3 | | |
| Services | 3 / 7 | 0 | Tests DNS, sauvegarde et restauration (Paula) validés |
| **Total** | **3 / 32** | **0** | |

**Anomalies et corrections :**

| # test | Anomalie | Correction apportée | Retest |
|---|---|---|---|
| | | | |
