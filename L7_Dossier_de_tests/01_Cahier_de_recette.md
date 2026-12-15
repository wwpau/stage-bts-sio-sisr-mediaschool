# L7 – Cahier de recette de la maquette

**Rédaction :** Rawad (Stagiaire 3) – **Testeurs :** Paula, Liam, Rawad  
**Date de recette :** 15 / 12 / 2026 – **Validé par :** ________________

**Légende :** ✅ OK · ❌ KO · ⏳ non testé. Chaque test doit avoir une preuve (capture ou sortie de commande).

> **État d'avancement :** Les tests marqués `✅ OK` correspondent aux périmètres déjà réceptionnés sur maquette (Services VLAN 40 et Bloc 1 réseau `SW1`/`R1`). Les autres rubriques (`⏳`) seront complétées au fur et à mesure des validations de l'équipe (Bloc 2 `SW2`/`R2`, WAN/NAT, ACL et SPAN).

---

## 1. Couche 2 – Switchs (SW1 Paula, SW2 Liam)

| # | Test | Commande / action | Résultat attendu | Obtenu | Statut | Preuve |
| :--- | :--- | :--- | :--- | :--- | :---: | :--- |
| **T01** | VLANs créés | `show vlan brief` (SW1 et SW2) | VLANs 10, 20, 30, 40 présents | **SW1 :** VLANs 10, 20, 30, 40 et 99 actifs avec ports affectés (`SW2` non testé) | ✅ OK | ![SW1-01](captures/SW1_01_vlans.png) |
| **T02** | Trunk 802.1Q | `show interfaces trunk` | VLANs autorisés : 10,20,30,40 | **SW1 (`Gi1/0/1`) :** mode `trunking` (`802.1q`), VLANs `10, 20, 30, 40` autorisés et en *forwarding* (`SW2` non testé) | ✅ OK | ![SW1-03](captures/SW1_03_trunk.png) |
| **T03** | Agrégat LACP | `show etherchannel summary` | Po en (SU), ports en (P) | **SW1 :** groupe `1` (`Po1`) configuré en protocole `LACP` sur `Gi1/0/45–46` (en attente d'interconnexion avec `SW2`) | ⏳ | ![SW1-04](captures/SW1_04_etherchannel_lacp.png) |
| **T04** | Port-security | brancher un 2e poste sur un port sécurisé | port en err-disabled / restrict | **SW1 :** politique active (`MaxSecureAddr: 2`, action `Restrict`) sur `Gi1/0/10, 20, 30, 40` (test physique 2e poste non réalisé) | ⏳ | ![SW1-05](captures/SW1_05_port_security.png) |
| **T05** | DHCP snooping | `show ip dhcp snooping` | activé sur les VLANs, trunk en trusted | **SW1 :** activé sur les VLANs `10, 20, 30, 40` ; ports Trunk (`Gi1/0/1`) et `Po1` configurés en `Trusted: yes` | ✅ OK | ![SW1-06](captures/SW1_06_dhcp_snooping.png) |
| **T06** | DAI | `show ip arp inspection` | activé, aucune erreur sur le trafic légitime | **SW1 :** Dynamic ARP Inspection `Enabled` et `Active` sur les VLANs `10, 20, 30, 40` | ✅ OK | ![SW1-07](captures/SW1_07_arp_inspection.png) |

---

## 2. Couche 3 – Routeurs (R1 Paula, R2 Liam)

| # | Test | Commande / action | Résultat attendu | Obtenu | Statut | Preuve |
| :--- | :--- | :--- | :--- | :--- | :---: | :--- |
| **T07** | Sous-interfaces | `show ip interface brief` | .2 (R1) / .3 (R2) up/up sur chaque VLAN | **R1 :** `Gi0/0.10` (`.10.2`), `.20` (`.20.2`), `.30` (`.30.2`) et `.40` (`.40.2`) en `up/up` avec encapsulation `802.1Q` (`R2` non testé) | ✅ OK | ![R1-01](captures/R1_01_subinterfaces.png)<br>![R1-02](captures/R1_02_encapsulation_dot1q.png) |
| **T08** | Lien R1–R2 | `ping 10.0.250.2` depuis R1 | succès | Non testé (`R2` indisponible sur site) | ⏳ | — |
| **T09** | DHCP | poste VLAN 10 : `ipconfig /all` | IP entre .20 et .200, passerelle .1, DNS 192.168.40.10 | Non testé sur poste client | ⏳ | — |
| **T10** | Routage inter-VLAN | poste VLAN 10 → `ping 192.168.40.20` | succès | **R1 :** table de routage inter-VLAN active (`C`/`L` pour VLANs 10–40) et ping `R1 → SVI VLAN 30` (`192.168.30.11`) `100% (5/5)` OK (test depuis poste VLAN 10 en attente) | ⏳ | ![R1-04](captures/R1_04_routing_table.png)<br>![R1-06](captures/R1_06_ping_intervlan.png) |
| **T11** | HSRP état | `show standby brief` | R1 Active (110), R2 Standby (100) | **R1 :** groupes HSRP `10, 20, 30, 40` opérationnels en état `Active` (`R2` non testé) | ✅ OK | ![R1-03](captures/R1_03_hsrp.png) |
| **T12** | Bascule HSRP | `ping -t 192.168.10.1`, puis éteindre l'interface de R1 | R2 devient Active, ≤ 3 pertes | Non testé (`R2` indisponible sur site) | ⏳ | — |
| **T13** | Preempt | rallumer R1 | R1 redevient Active | Non testé (`R2` indisponible sur site) | ⏳ | — |

---

## 3. WAN / NAT (Rawad)

| # | Test | Commande / action | Résultat attendu | Obtenu | Statut | Preuve |
| :--- | :--- | :--- | :--- | :--- | :---: | :--- |
| **T14** | Accès Internet | poste VLAN 20 → `ping 1.1.1.1` | succès | | ⏳ | |
| **T15** | Traduction NAT | `show ip nat translations` | entrées 192.168.x.x → IP WAN 10.0.246.x | | ⏳ | |
| **T16** | Résolution externe | `nslookup www.debian.org` | réponse obtenue | | ⏳ | |
| **T17** | Bascule WAN (track) | couper le WAN de R1 | R2 prend la main, Internet toujours OK | | ⏳ | |

---

## 4. Accès d'administration SSH + ACL (Rawad / Paula)

| # | Test | Commande / action | Résultat attendu | Obtenu | Statut | Preuve |
| :--- | :--- | :--- | :--- | :--- | :---: | :--- |
| **T18** | SSH depuis le VLAN 30 | `ssh admin@192.168.30.11` (SW1) | connexion OK | **Paula :** SVI `Vlan30` (`192.168.30.11`) `up/up` et connexion SSH `paula@192.168.99.1` validée depuis poste admin (test ACL depuis VLAN 30 Rawad en attente) | ⏳ | ![SW1-02](captures/SW1_02_svi_interfaces.png)<br>![PC-01](captures/PC_01_acces_ssh.png) |
| **T19** | SSH depuis le VLAN 10 | `ssh admin@192.168.30.11` | refusé | | ⏳ | |
| **T20** | Telnet désactivé | `telnet 192.168.30.11` | refusé | | ⏳ | |
| **T21** | Compteurs ACL | `show access-lists ACL-SSH-ADMIN` | hits sur permit et deny | | ⏳ | |
| **T22** | SSH version 2 | `show ip ssh` | SSH Enabled – version 2.0 | **SW1 & R1 :** `SSH Enabled - version 2.0` vérifié sur le commutateur `SW1` et le routeur `R1` | ✅ OK | ![SW1-08](captures/SW1_08_ssh.png)<br>![R1-05](captures/R1_05_ssh.png) |

---

## 5. Supervision SPAN / Wireshark (Rawad)

| # | Test | Commande / action | Résultat attendu | Obtenu | Statut | Preuve |
| :--- | :--- | :--- | :--- | :--- | :---: | :--- |
| **T23** | Session SPAN | `show monitor session 1` | source et destination correctes | | ⏳ | |
| **T24** | Capture | Wireshark sur le port destination, ping VLAN 10 → 40 | ICMP visible dans la capture | | ⏳ | |
| **T25** | Capture HTTP | filtre http ou tls, accès au site | trafic vers 192.168.40.20 visible | | ⏳ | |

---

## 6. Services (VLAN 40)

| # | Test | Commande / action | Résultat attendu | Obtenu | Statut | Preuve |
| :--- | :--- | :--- | :--- | :--- | :---: | :--- |
| **T26** | DNS (Paula) | `nslookup srv-web.lab.mediaschool.local` | 192.168.40.20 | Zone directe `lab.mediaschool.local` active et vérifiée sous BIND9 (`192.168.40.10`) | ✅ OK | [Config BIND9](../L5_Dossier_services_Debian/01_commandes_SRV-DNS_SRV-BACKUP.md) · [PDF L5](../L5_Dossier_services_Debian/L5_conf_debian_vlan40.pdf) |
| **T27** | Web HTTPS (Rawad) | navigateur → `https://srv-web.lab.mediaschool.local` | page de test affichée | | ⏳ | |
| **T28** | Redirection HTTP (Rawad) | `curl -I http://192.168.40.20` | 301 vers https | | ⏳ | |
| **T29** | Pare-feu SRV-WEB (Rawad) | SSH vers 192.168.40.20 depuis le VLAN 10 | refusé | | ⏳ | |
| **T30** | Base de données (Liam) | connexion au SGBD depuis le client autorisé | OK, refusé depuis les autres | | ⏳ | |
| **T31** | Sauvegarde (Paula) | lancer le script, ls sur SRV-BACKUP | archive datée présente | `bind_2026-12-09_10-18.tar.gz` présent dans `/srv/backups/files/` (902 octets) | ✅ OK | [Voir preuve L6 (Sauvegarde)](../L6_Script_de_sauvegarde/) |
| **T32** | Restauration (Paula) | restaurer un fichier depuis la sauvegarde | fichier identique | Archive extraite vers `/`, `named-checkconf` et `named-checkzone` OK, `bind9` active, résolution `dig` OK | ✅ OK | [Voir preuve L6 (Restauration)](../L6_Script_de_sauvegarde/) |

---

## 7. Bilan

| Domaine | Tests OK | Tests KO | Remarques |
| :--- | :---: | :---: | :--- |
| **Couche 2** | 4 / 6 | 0 | `SW1` validé (`T01, T02, T05, T06`) ; configs LACP et Port-Security prêtes ; `SW2` (Liam) non testé |
| **Couche 3** | 2 / 7 | 0 | `R1` validé (sous-interfaces 802.1Q, routage, HSRP `Active`) ; `R2` (Liam) non testé |
| **WAN / NAT** | 0 / 4 | 0 | Périmètre Rawad — en attente |
| **SSH / ACL** | 1 / 5 | 0 | `SSHv2` (`T22`) validé sur `SW1` et `R1` + accès SSH admin VLAN 99 OK ; ACL VLAN 30 (Rawad) en attente |
| **SPAN** | 0 / 3 | 0 | Périmètre Rawad — en attente |
| **Services** | 3 / 7 | 0 | Tests DNS, sauvegarde et restauration (Paula) validés ; Web (Rawad) et BDD (Liam) en attente |
| **Total** | **10 / 32** | **0** | **100 % du périmètre disponible de Paula (Services VLAN 40 + Bloc 1 réseau `SW1`/`R1`) validé sans anomalie** |

### Anomalies et corrections

| # test | Anomalie | Correction apportée | Retest |
| :--- | :--- | :--- | :--- |
| — | Aucune anomalie bloquante sur le périmètre testé (`SW1`, `R1`, `SRV-DNS`, `SRV-BACKUP`). | — | — |
