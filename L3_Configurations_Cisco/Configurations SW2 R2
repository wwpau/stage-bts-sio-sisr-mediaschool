# L3 - Configurations Cisco : SW2 et R2

| | |
|---|---|
| Projet | Stage BTS SIO SISR, Mediaschool Toulouse, Mission 2 |
| Auteur | Liam |
| Équipements | Switch SW2 (WS-C2960S-48FPS-L), routeur R2 (Cisco 1900) |
| Date de relevé | 01/12/2026 |
| Statut | SW2 : configuration terminée. R2 : routage inter-VLAN, HSRP, DHCP, SSH et ACL terminés, NAT et liaison R1-R2 en attente |

> Les mots de passe sont masqués (`********`) conformément à la règle du cahier des charges (section 8). Les blocs de configuration ci-dessous sont reconstitués à partir des commandes appliquées. Ils doivent être comparés au `show running-config` final de chaque équipement avant remise.

---

## 1. Matériel et versions

| Équipement | Modèle | Système | Rôle |
|---|---|---|---|
| SW2 | Cisco WS-C2960S-48FPS-L (LAN Base) | IOS 12.2(55)SE5 (C2960S-UNIVERSALK9-M) | Switch L2, 48 ports Gigabit + 4 SFP |
| R2 | Cisco 1900 (C1900-UNIVERSALK9-M) | IOS 15.0(1)M1 | Routeur inter-VLAN, HSRP standby, DHCP |

Compatibilité vérifiée (cahier des charges, section 8) : VLAN, trunk 802.1Q, LACP, Port Security, DHCP Snooping, DAI, SPAN, SSH et ACL de gestion sont disponibles sur SW2. HSRP v2, DHCP, sous-interfaces 802.1Q et NAT sont disponibles sur R2. Le 2960-S ne gère que le 802.1Q : la commande `switchport trunk encapsulation` n'existe pas. La commande `show running-config | section` n'existe pas sur l'IOS 12.2 du switch (utiliser `| begin`).

## 2. Plan d'adressage (document d'équipe)

| VLAN | Nom | Réseau | VIP HSRP | R1 | R2 | Plage DHCP globale |
|---|---|---|---|---|---|---|
| 10 | DIRECTION | 192.168.10.0/24 | .1 | .2 | .3 | .20 à .200 |
| 20 | RH | 192.168.20.0/24 | .1 | .2 | .3 | .20 à .200 |
| 30 | ADMIN | 192.168.30.0/24 | .1 | .2 | .3 | .20 à .200 |
| 40 | SERVEURS | 192.168.40.0/24 | .1 | .2 | .3 | .50 à .200 |

- Management : SW1 = 192.168.30.11, SW2 = 192.168.30.12 (passerelle 192.168.30.1)
- Liaison dédiée R1-R2 : 10.0.250.0/23 (R1 = 10.0.250.1, R2 = 10.0.250.2)
- HSRP v2 : R1 actif (priorité 110 + preempt), R2 standby (priorité 100)
- SW1-SW2 : trunk 802.1Q + LACP, VLAN autorisés 10, 20, 30, 40. Câblage : SW1 Gi1/0/45 et Gi1/0/46 vers SW2 Gi1/0/3 et Gi1/0/4, Port-channel 1 des deux côtés, LACP `active` des deux côtés, VLAN natif 1, Po1 en trusted pour DHCP Snooping et DAI des deux côtés (confirmé par Paula le 01/12/2026)
- SW1 (Paula) : Vlan30 = 192.168.30.11/24, trunk vers R1 sur Gi1/0/1 (802.1Q, VLAN 10, 20, 30, 40, natif 1)
- Domaine : lab.mediaschool.local, DNS : 192.168.40.10 (SRV-DNS)
- Poste d'admin (SW2 Gi1/0/2) : 192.168.30.10/24

## 3. Plan de ports de SW2

| Port | Rôle | Mode / VLAN |
|---|---|---|
| Gi1/0/1 | Trunk vers R2 (Gi0/0) | Trunk 802.1Q, VLAN 10, 20, 30, 40 |
| Gi1/0/2 | Poste d'administration | Access VLAN 30 |
| Gi1/0/3 - 4 | LACP vers SW1 Gi1/0/45 - 46 (Port-channel 1 des deux côtés) | Trunk 802.1Q, VLAN 10, 20, 30, 40 |
| Gi1/0/5 | Hôte VirtualBox (VM Debian en mode ponté) | Access VLAN 40 |
| Gi1/0/10 | Poste de test Direction | Access VLAN 10 |
| Gi1/0/11 | Poste de test RH | Access VLAN 20 |
| Gi1/0/12 | Poste Wireshark (destination SPAN) | Port miroir |

---

## 4. Configuration de SW2 (commentée)

### 4.1 Base et accès sécurisé

```
hostname SW-2
ip domain-name lab.mediaschool.local
no ip domain-lookup
service password-encryption
enable secret ********
username liam secret ********
crypto key generate rsa general-keys modulus 2048
ip ssh version 2
ip ssh time-out 60
ip ssh authentication-retries 3
no ip http server
no ip http secure-server
```
- Mots de passe hachés (`secret`) et chiffrés (`service password-encryption`).
- SSH v2 avec clé RSA 2048 bits. Les clés ont été régénérées après le changement de nom de domaine.

### 4.2 VLAN et Spanning Tree

```
vlan 10
 name DIRECTION
vlan 20
 name RH
vlan 30
 name ADMIN
vlan 40
 name SERVEURS
spanning-tree mode rapid-pvst
spanning-tree vlan 10,20,30,40 priority 8192
```
- Rapid-PVST pour une convergence rapide.
- SW2 en priorité 8192 : SW1 est configuré en priorité 4096 pour être root (confirmé par Paula), car R1 (HSRP actif) est de son côté. SW2 est donc root secondaire.

### 4.3 Management en VLAN 30

```
interface Vlan30
 ip address 192.168.30.12 255.255.255.0
 no shutdown
ip default-gateway 192.168.30.1
```
- Switch L2 : pas de `ip routing`, la passerelle est déclarée par `ip default-gateway` (VIP HSRP).
- Le VLAN 99 utilisé pour les premiers tests SSH a été supprimé.

### 4.4 Trunks et ports access

```
interface GigabitEthernet1/0/1
 description TRUNK-VERS-R2
 switchport mode trunk
 switchport trunk allowed vlan 10,20,30,40
 switchport nonegotiate
!
interface range GigabitEthernet1/0/3 - 4
 description LACP-VERS-SW1
 switchport mode trunk
 switchport trunk allowed vlan 10,20,30,40
 channel-group 1 mode active
!
interface Port-channel1
 description PO1-VERS-SW1
 switchport mode trunk
 switchport trunk allowed vlan 10,20,30,40
!
interface GigabitEthernet1/0/2
 description ADMIN-PC
 switchport mode access
 switchport access vlan 30
!
interface GigabitEthernet1/0/5
 description HOTE-VIRTUALBOX
 switchport mode access
 switchport access vlan 40
 spanning-tree portfast
!
interface GigabitEthernet1/0/10
 description TEST-DIRECTION
 switchport mode access
 switchport access vlan 10
 spanning-tree portfast
!
interface GigabitEthernet1/0/11
 description TEST-RH
 switchport mode access
 switchport access vlan 20
 spanning-tree portfast
```
- Les trunks n'autorisent que les VLAN utiles (10, 20, 30, 40). `nonegotiate` désactive DTP sur le trunk vers le routeur.
- LACP en mode `active`. L'autre côté (SW1) doit être en `active` ou `passive`.
- VLAN natif conservé par défaut (VLAN 1), identique des deux côtés (confirmé par Paula pour SW1).

### 4.5 Port Security

```
interface GigabitEthernet1/0/2
 switchport port-security
 switchport port-security maximum 2
 switchport port-security mac-address sticky
 switchport port-security violation restrict
!
interface GigabitEthernet1/0/5
 switchport port-security
 switchport port-security maximum 6
 switchport port-security mac-address sticky
 switchport port-security violation restrict
!
interface range GigabitEthernet1/0/10 - 11
 switchport port-security
 switchport port-security maximum 1
 switchport port-security mac-address sticky
 switchport port-security violation shutdown
!
errdisable recovery cause psecure-violation
errdisable recovery interval 120
```

| Port | Max MAC | Violation | Justification |
|---|---|---|---|
| Gi1/0/2 | 2 | restrict | Port d'administration : ne doit pas se couper en cas de changement de poste, sinon perte de la gestion |
| Gi1/0/5 | 6 | restrict | En mode ponté VirtualBox, chaque VM présente sa propre MAC (hôte + 4 VM Debian) |
| Gi1/0/10, 11 | 1 | shutdown | Ports utilisateurs : violation visible (err-disabled), récupération automatique au bout de 120 s |

### 4.6 DHCP Snooping

```
ip dhcp snooping
ip dhcp snooping vlan 10,20,30,40
no ip dhcp snooping information option
ip dhcp snooping database flash:dhcp-snooping.db
!
interface GigabitEthernet1/0/1
 ip dhcp snooping trust
interface Port-channel1
 ip dhcp snooping trust
!
interface range GigabitEthernet1/0/2 , GigabitEthernet1/0/5 , GigabitEthernet1/0/10 - 11
 ip dhcp snooping limit rate 15
!
ip source binding 84BA.59B1.09D0 vlan 30 192.168.30.10 interface GigabitEthernet1/0/2
```
- Ports trusted : Gi1/0/1 (vers R2, serveur DHCP) et Po1 (vers SW1 et R1). Tous les autres sont untrusted.
- `no ip dhcp snooping information option` est indispensable : sans lui le switch ajoute l'option 82 et le routeur Cisco rejette les requêtes DHCP.
- Binding statique du poste d'administration (IP fixe), sinon DAI le bloquerait.
- Base de liaison sauvegardée en flash pour survivre à un redémarrage.

### 4.7 Dynamic ARP Inspection (DAI)

```
ip arp inspection vlan 10,20,30,40
ip arp inspection validate src-mac dst-mac ip
errdisable recovery cause arp-inspection
errdisable recovery interval 120
!
interface GigabitEthernet1/0/1
 ip arp inspection trust
interface Port-channel1
 ip arp inspection trust
```
- DAI s'appuie sur la base DHCP Snooping et sur les bindings statiques.
- Validations source MAC, destination MAC et IP activées.
- Les VM Debian du VLAN 40 ont des IP fixes derrière Gi1/0/5 (untrusted) : un binding statique par VM sera à ajouter une fois leurs MAC connues (`ip source binding <MAC> vlan 40 <IP> interface Gi1/0/5`).

### 4.8 SPAN (port mirroring)

```
monitor session 1 source vlan 40 both
monitor session 1 destination interface GigabitEthernet1/0/12
```
- Copie le trafic du VLAN 40 vers Gi1/0/12, où la carte réseau du poste Wireshark (sans adresse IP) capture le trafic de test.

### 4.9 Administration SSH restreinte au VLAN 30

```
ip access-list standard SSH-ADMIN
 permit 192.168.30.0 0.0.0.255
 deny any log
!
line vty 0 15
 access-class SSH-ADMIN in
 logging synchronous
 login local
 transport input ssh
```
- Seul le VLAN 30 peut ouvrir une session SSH. Telnet est désactivé (`transport input ssh`).
- Le délai d'inactivité `exec-timeout 10 0` est la valeur par défaut d'IOS : elle n'est donc pas affichée dans la configuration.

---

## 5. Configuration de R2 (commentée)

### 5.1 Base et accès sécurisé

```
hostname R2
no ip domain-lookup
ip domain-name lab.mediaschool.local
service password-encryption
enable secret ********
username liam secret ********
crypto key generate rsa general-keys modulus 2048
ip ssh version 2
ip ssh time-out 60
ip ssh authentication-retries 3
no ip http server
no ip http secure-server
!
ip access-list standard SSH-ADMIN
 permit 192.168.30.0 0.0.0.255
 deny any log
!
line console 0
 logging synchronous
line vty 0 4
 access-class SSH-ADMIN in
 logging synchronous
 login local
 transport input ssh
```

### 5.2 Routage inter-VLAN et HSRP v2

```
interface GigabitEthernet0/0
 description TRUNK-VERS-SW2
 no ip address
 no shutdown
!
interface GigabitEthernet0/0.10
 description DIRECTION
 encapsulation dot1Q 10
 ip address 192.168.10.3 255.255.255.0
 standby version 2
 standby 10 ip 192.168.10.1
 standby 10 priority 100
!
interface GigabitEthernet0/0.20
 description RH
 encapsulation dot1Q 20
 ip address 192.168.20.3 255.255.255.0
 standby version 2
 standby 20 ip 192.168.20.1
 standby 20 priority 100
!
interface GigabitEthernet0/0.30
 description ADMIN
 encapsulation dot1Q 30
 ip address 192.168.30.3 255.255.255.0
 standby version 2
 standby 30 ip 192.168.30.1
 standby 30 priority 100
!
interface GigabitEthernet0/0.40
 description SERVEURS
 encapsulation dot1Q 40
 ip address 192.168.40.3 255.255.255.0
 standby version 2
 standby 40 ip 192.168.40.1
 standby 40 priority 100
```
- Routage inter-VLAN par sous-interfaces 802.1Q sur un seul port physique (Gi0/0, relié à SW2 Gi1/0/1).
- Un groupe HSRP par VLAN, numéroté comme le VLAN. R2 est standby (priorité 100, sans preempt) : R1 (priorité 110 + preempt) reprend le rôle actif après une panne.

### 5.3 DHCP

```
ip dhcp excluded-address 192.168.10.1 192.168.10.110
ip dhcp excluded-address 192.168.10.201 192.168.10.254
ip dhcp excluded-address 192.168.20.1 192.168.20.110
ip dhcp excluded-address 192.168.20.201 192.168.20.254
ip dhcp excluded-address 192.168.30.1 192.168.30.110
ip dhcp excluded-address 192.168.30.201 192.168.30.254
ip dhcp excluded-address 192.168.40.1 192.168.40.125
ip dhcp excluded-address 192.168.40.201 192.168.40.254
!
ip dhcp pool VLAN10
 network 192.168.10.0 255.255.255.0
 default-router 192.168.10.1
 dns-server 192.168.40.10
 domain-name lab.mediaschool.local
ip dhcp pool VLAN20
 network 192.168.20.0 255.255.255.0
 default-router 192.168.20.1
 dns-server 192.168.40.10
 domain-name lab.mediaschool.local
ip dhcp pool VLAN30
 network 192.168.30.0 255.255.255.0
 default-router 192.168.30.1
 dns-server 192.168.40.10
 domain-name lab.mediaschool.local
ip dhcp pool VLAN40
 network 192.168.40.0 255.255.255.0
 default-router 192.168.40.1
 dns-server 192.168.40.10
 domain-name lab.mediaschool.local
```

Répartition des plages entre les deux routeurs (à valider avec le binôme) :

| VLAN | R1 | R2 |
|---|---|---|
| 10, 20, 30 | .20 à .110 | .111 à .200 |
| 40 | .50 à .125 | .126 à .200 |

- La passerelle distribuée est la VIP HSRP (.1). Les adresses .1 (VIP), .2 (R1), .3 (R2) et les serveurs fixes du VLAN 40 (.10, .20, .30, .40) sont hors plage grâce aux exclusions.

### 5.4 À compléter (dépend de l'architecture amont)

```
interface GigabitEthernet0/1
 description LIAISON-R1-R2 / WAN
 ip address 10.0.250.2 255.255.254.0
 ip nat outside
 no shutdown
!
interface GigabitEthernet0/0.10 / .20 / .30 / .40
 ip nat inside
!
ip access-list standard NAT-VLANS
 permit 192.168.10.0 0.0.0.255
 permit 192.168.20.0 0.0.0.255
 permit 192.168.30.0 0.0.0.255
 permit 192.168.40.0 0.0.0.255
ip nat inside source list NAT-VLANS interface GigabitEthernet0/1 overload
ip route 0.0.0.0 0.0.0.0 <next-hop vers le réseau amont>
```
Ce bloc n'est pas encore appliqué : il dépend du switch qui sera placé entre R1 et R2 et de la passerelle amont retenue.

---

## 6. Vérifications relevées

| Équipement | Commande | Résultat |
|---|---|---|
| SW2 | `show ip ssh` | SSH Enabled, version 2.0 |
| SW2 | `show vlan brief` | VLAN 10, 20, 30, 40 présents, VLAN 99 supprimé, ports affectés (Gi1/0/10 en 10, Gi1/0/11 en 20, Gi1/0/2 en 30, Gi1/0/5 en 40) |
| SW2 | `show interfaces trunk` | Gi1/0/1 en trunking 802.1q, VLAN autorisés et actifs 10, 20, 30, 40, en forwarding |
| SW2 | `show interfaces status` | Gi1/0/1 connected (trunk), Gi1/0/2 connected (VLAN 30, 1 Gb/s full duplex) |
| SW2 | `show etherchannel summary` | Po1 (SD) : SW1 pas encore raccordé, comportement attendu |
| SW2 | `show port-security` | Gi1/0/2 (max 2, restrict), Gi1/0/5 (max 6, restrict), Gi1/0/10 et 11 (max 1, shutdown), 0 violation |
| SW2 | `show ip dhcp snooping` | Activé et opérationnel sur VLAN 10, 20, 30, 40, option 82 désactivée, trusted : Gi1/0/1, Po1 |
| SW2 | `show ip source binding` | 1 binding statique : 84BA.59B1.09D0, 192.168.30.10, VLAN 30, Gi1/0/2 |
| SW2 | `show ip arp inspection vlan 30` | DAI Enabled et Active, validations src-mac, dst-mac, ip activées |
| SW2 | `show monitor session 1` | Session locale, source VLAN 40 (both), destination Gi1/0/12 |
| SW2 | `show access-lists SSH-ADMIN` | 10 permit 192.168.30.0 0.0.0.255, 20 deny any log |
| R2 | `show ip interface brief` | Gi0/0 et sous-interfaces .10, .20, .30, .40 up/up (192.168.x.3), Gi0/1 en shutdown |
| R2 | `show ip ssh` | SSH Enabled, version 2.0 |
| R2 | `show standby brief` | Groupes 10, 20, 30, 40 : VIP .1, priorité 100 (R2 Active en l'absence de R1) |
| R2 | `show ip dhcp pool` et `show running-config \| include dhcp` | 4 pools et 8 exclusions présents |
| R2 | `show access-lists SSH-ADMIN` | 10 permit 192.168.30.0 0.0.0.255, 20 deny any log |
| PC admin | `ping 192.168.30.3` et `192.168.30.1` | 0 % de perte (la VIP répond via R2, TTL 255) |
| Client Gi1/0/10 | Test DHCP | Validé : adresse obtenue dans le VLAN 10 |
| SW1 (relevé par Paula) | `show ip interface brief` | Vlan30 192.168.30.11 up/up, Gi1/0/1 up/up (vers R1), Gi1/0/45 et Gi1/0/46 up/up, Port-channel1 up/up. Un Vlan99 (192.168.99.1) de test est encore présent sur SW1 |

---

## 7. Incidents rencontrés et corrections

| Incident | Cause | Correction |
|---|---|---|
| Erreurs "Invalid input" en cascade à la première configuration | Prompts copiés avec les commandes | Coller uniquement les commandes |
| SSH "Connection timed out" | PC sans IP dans le réseau du switch (APIPA 169.254.x.x) | IP fixe sur la carte Ethernet, même sous-réseau |
| Collage tronqué sur la console série | Débit de la liaison console | Coller par petits blocs |
| Session SSH coupée en changeant le VLAN du port d'administration | Le port Gi1/0/2 portait la session elle-même | Finir en console, changer l'IP du PC |
| Connexion refusée après changement d'utilisateur | Le mot de passe avait été redéfini par `username liam secret` | Redéfinition du mot de passe en console |
| SSH Windows vers R2 : "no matching key exchange method" | Client OpenSSH récent, IOS ancien (algorithmes SHA-1) | Options `-oKexAlgorithms=+diffie-hellman-group14-sha1 -oHostKeyAlgorithms=+ssh-rsa -oCiphers=+aes256-cbc` |

---

## 8. Reste à faire et points à valider

- [x] Validé avec le binôme (01/12/2026) : VLAN natif 1, VLAN autorisés 10, 20, 30, 40, LACP `active` des deux côtés, ports SW1 Gi1/0/45-46, Po1 trusted des deux côtés, priorité STP de SW1 à 4096
- [x] Plages DHCP convenues : R1 .20 à .110 (VLAN 10, 20, 30) et .50 à .125 (VLAN 40), R2 .111 à .200 et .126 à .200. Exclusions de R1 en cours de vérification par Paula
- [ ] LACP avec SW1 : vérifier sur SW2 Po1 en (SU) avec Gi1/0/3 et Gi1/0/4 en (P) (côté SW1, Po1 et Gi1/0/45-46 sont up/up)
- [ ] Ping SW2 vers SW1 (192.168.30.11) et inversement, `show spanning-tree vlan 30` : SW1 doit être root
- [ ] R2 : liaison R1-R2 (Gi0/1), NAT/PAT, route par défaut (voir section 5.4)
- [ ] HSRP : test de bascule R1 vers R2 et retour à l'état nominal (R1 actif avec preempt)
- [ ] Bindings statiques DAI pour les VM Debian du VLAN 40
- [ ] Tests de sécurité à consigner dans L7 : Port Security (2e MAC sur Gi1/0/10), serveur DHCP pirate sur un port untrusted, ARP incohérent (DAI), SSH refusé depuis VLAN 10, 20, 40 et accepté depuis le VLAN 30, capture Wireshark sur Gi1/0/12
- [ ] Remplacer les blocs reconstitués par les `show running-config` finaux (mots de passe masqués)
- [ ] Sauvegarde datée des configurations (`copy running-config` vers un serveur TFTP ou export de la sortie) avant la remise
