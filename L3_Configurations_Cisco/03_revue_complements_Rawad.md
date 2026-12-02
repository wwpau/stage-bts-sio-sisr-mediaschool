# L3 – Revue des configurations et compléments de Rawad (NAT/WAN, SSH + ACL, SPAN)

**Auteur :** Rawad (Stagiaire 3) – **Date :** 02/12/2026
**Sources relues sur GitHub :** `R1-running-config.cfg` et `SW1-running-config.cfg` (Paula), `L3_Configurations_SW2_R2.md` (Liam)

> Mots de passe : jamais en clair ici ni sur GitHub (`<MOT_DE_PASSE>`).

---

## 1. Ce qui est déjà fait

| Thème (mon périmètre) | R1 (Paula) | SW1 (Paula) | R2 (Liam) | SW2 (Liam) |
|---|---|---|---|---|
| SSH v2, Telnet coupé | ✅ | ✅ | ✅ | ✅ |
| ACL SSH réservée au VLAN 30 sur les VTY | ❌ **absente** | ⚠️ autorise aussi 192.168.99.0 (VLAN de test) | ✅ `SSH-ADMIN` | ✅ `SSH-ADMIN` |
| NAT/PAT | ✅ Gi0/1 en DHCP, `access-list 1`, overload | – | ❌ en attente | – |
| Route par défaut | ✅ vers 10.0.246.1 | – | ❌ en attente | – |
| Bascule HSRP si le WAN de R1 tombe (track) | ❌ absente | – | ⚠️ pas de `preempt` | – |
| SPAN | – | ✅ source Gi1/0/40 → destination **Gi1/0/48** | – | ✅ source VLAN 40 → destination **Gi1/0/12** |

**Interfaces relevées :**

| Équipement | LAN (sous-interfaces .10/.20/.30/.40) | WAN / autre |
|---|---|---|
| R1 (Cisco 1941) | Gi0/0 ↔ SW1 Gi1/0/1 | Gi0/1 = `WAN_CAMPUS` (IP par DHCP) |
| R2 (Cisco 1900) | Gi0/0 ↔ SW2 Gi1/0/1 | Gi0/1 = prévu « LIAISON-R1-R2 / WAN » (shutdown) |
| SW1 ↔ SW2 | Gi1/0/45-46 ↔ Gi1/0/3-4, Port-channel 1, LACP active | |

Groupes HSRP = numéro du VLAN (10, 20, 30, 40). ✅

---

## 2. Problèmes relevés (à discuter avec Paula et Liam)

| # | Équipement | Problème | Risque | Correction |
|---|---|---|---|---|
| P1 | R1 | Pas d'`access-class` sur `line vty` | SSH vers R1 possible depuis tous les VLANs | §3.1 |
| P2 | R1 | Plages DHCP pas encore réduites (R1 distribue .20-.200, comme R2 .111-.200) | **Deux routeurs donnent la même adresse à deux postes** | §3.2 |
| P3 | R1 / R2 | Pas de `track` du WAN sur R1, pas de `preempt` sur R2 | Si le WAN de R1 tombe, R1 reste actif → **plus d'Internet** | §3.3 |
| P4 | R1 / R2 | Un 1941 n'a que 2 ports (Gi0/0 LAN, Gi0/1 WAN) : **aucun port libre pour la liaison R1-R2 10.0.250.0/23**. Côté R2, Gi0/1 est prévu à la fois pour R1-R2 et pour le WAN | Liaison R1-R2 et NAT de R2 impossibles tels quels | §4 (décision d'équipe) |
| P5 | SW1 | `username paula password 0` (mot de passe **en clair**), `no service password-encryption` | Mot de passe lisible dans `show run` | §3.4 |
| P6 | SW1 | `ip http server` et `ip http secure-server` actifs | Interface web non nécessaire exposée | §3.4 |
| P7 | SW1 | VLAN 99 de test encore présent (Gi1/0/2, SVI 192.168.99.1, ligne dans l'ACL) | Accès d'administration en dehors du VLAN 30 | §3.4 |
| P8 | SW1 | `hostname SW-PAULA` et domaine `mediashcool.local` (faute de frappe) | Incohérent avec le plan (`SW1`, `lab.mediaschool.local`) | §3.4 |
| P9 | SW1 / SW2 | SW1 en `pvst`, SW2 en `rapid-pvst` | Convergence lente, fonctionne mais pas homogène | §3.4 |
| P10 | SW1 / SW2 | DAI actif sur le VLAN 40 + serveurs en IP fixe | **SRV-WEB, SRV-DNS… bloqués** sans binding statique | §3.5 |

---

## 3. Commandes de correction

### 3.1 R1 – ACL SSH sur les VTY (P1)

```
configure terminal
ip access-list standard SSH-ADMIN
 permit 192.168.30.0 0.0.0.255
 deny any log
 exit
ip ssh time-out 60
ip ssh authentication-retries 3
login block-for 120 attempts 3 within 60
line vty 0 4
 access-class SSH-ADMIN in
 exec-timeout 10 0
 exit
line con 0
 exec-timeout 10 0
end
write memory
```
Même nom d'ACL que R2 et SW2 (`SSH-ADMIN`), pour une configuration homogène.

### 3.2 R1 – Plages DHCP convenues avec Liam (P2)

R1 : .20 à .110 (VLAN 10, 20, 30) et .50 à .125 (VLAN 40). On exclut donc la moitié de R2 :

```
configure terminal
no ip dhcp excluded-address 192.168.10.201 192.168.10.254
no ip dhcp excluded-address 192.168.20.201 192.168.20.254
no ip dhcp excluded-address 192.168.30.201 192.168.30.254
no ip dhcp excluded-address 192.168.40.201 192.168.40.254
ip dhcp excluded-address 192.168.10.111 192.168.10.254
ip dhcp excluded-address 192.168.20.111 192.168.20.254
ip dhcp excluded-address 192.168.30.111 192.168.30.254
ip dhcp excluded-address 192.168.40.126 192.168.40.254
end
show running-config | include excluded
```

### 3.3 Bascule HSRP sur panne du WAN de R1 (P3)

**Sur R1** (priorité 110 → 90 si Gi0/1 tombe) :

```
configure terminal
track 1 interface GigabitEthernet0/1 line-protocol
 exit
interface GigabitEthernet0/0.10
 standby 10 track 1 decrement 20
interface GigabitEthernet0/0.20
 standby 20 track 1 decrement 20
interface GigabitEthernet0/0.30
 standby 30 track 1 decrement 20
interface GigabitEthernet0/0.40
 standby 40 track 1 decrement 20
end
```

**Sur R2** (sans `preempt`, R2 ne prend **pas** la main quand R1 descend à 90, il attend que R1 tombe complètement) :

```
configure terminal
interface GigabitEthernet0/0.10
 standby 10 preempt
interface GigabitEthernet0/0.20
 standby 20 preempt
interface GigabitEthernet0/0.30
 standby 30 preempt
interface GigabitEthernet0/0.40
 standby 40 preempt
end
```
R1 garde la priorité 110 + preempt : il redevient actif dès que son WAN revient. ✅

> Ce mécanisme n'a de sens que si **R2 a aussi un accès Internet** (voir §4).

### 3.4 SW1 – Nettoyage (P5 à P9)

```
configure terminal
hostname SW1
ip domain-name lab.mediaschool.local
service password-encryption
username paula secret <MOT_DE_PASSE>
no ip http server
no ip http secure-server
! --- suppression du VLAN 99 de test ---
ip access-list standard ACL_SSH_ADMIN
 no permit 192.168.99.0 0.0.0.255
 exit
interface GigabitEthernet1/0/2
 no switchport access vlan 99
 shutdown
 exit
no interface Vlan99
no vlan 99
! --- STP homogene avec SW2 ---
spanning-tree mode rapid-pvst
! --- console protegee ---
line con 0
 login local
 exec-timeout 10 0
end
crypto key generate rsa general-keys modulus 2048
write memory
```
> **Avant** de supprimer le VLAN 99, vérifier que Paula n'administre pas SW1 par ce VLAN, sinon elle perd la session : faire ce bloc **en console**.
> Les clés RSA sont régénérées car le nom d'hôte et le domaine changent.

### 3.5 DAI – Bindings statiques des serveurs du VLAN 40 (P10)

Sans ces lignes, le DAI rejette les ARP des serveurs à IP fixe et ils ne sont plus joignables.

**SRV-WEB (Rawad)** – MAC de la VM : `0800.2761.bb18`. Sur le switch où le PC de Rawad est branché :

```
! Si branche sur SW1 Gi1/0/40 :
ip source binding 0800.2761.bb18 vlan 40 192.168.40.20 interface GigabitEthernet1/0/40
! Si branche sur SW2 Gi1/0/5 :
ip source binding 0800.2761.bb18 vlan 40 192.168.40.20 interface GigabitEthernet1/0/5
```
Même chose pour SRV-DNS (.10), SRV-DB (.30) et SRV-BACKUP (.40) avec leur MAC (`ip link` dans chaque VM).

> Port-security : SW1 Gi1/0/40 accepte 2 MAC (PC hôte + 1 VM) ; SW2 Gi1/0/5 en accepte 6 (hôte + 4 VM). Choisir le port en fonction du nombre de VM sur le PC.

---

## 4. Décision d'équipe : WAN de R2 et liaison R1-R2 (P4)

Chaque routeur n'a que **2 ports** : Gi0/0 (trunk LAN) et Gi0/1. Trois solutions possibles :

| Option | Principe | + | − |
|---|---|---|---|
| **A (recommandée)** | Gi0/1 de R1 **et** de R2 vers la prise campus (via un petit switch ou 2 prises), IP par DHCP dans 10.0.246.0/23. NAT identique sur les deux routeurs. Liaison R1-R2 en **VLAN 250** sur le trunk existant (sous-interface Gi0/0.250) | Vraie redondance Internet, aucun matériel en plus si 2 prises campus | Ajouter le VLAN 250 sur SW1, SW2 et le Po1 |
| B | Gi0/1 = liaison R1-R2 (10.0.250.0/23), R1 seul sort sur le WAN | Respecte le plan | Pas de port WAN sur R1 non plus → impossible avec un 1941 sans carte EHWIC |
| C | Ajouter une carte EHWIC (port supplémentaire) dans chaque routeur | Liaison physique dédiée | Matériel à trouver |

**Commandes de l'option A :**

R2 – WAN + NAT (identique à R1) :

```
configure terminal
interface GigabitEthernet0/1
 description WAN_CAMPUS
 ip address dhcp
 ip nat outside
 no shutdown
 exit
interface GigabitEthernet0/0.10
 ip nat inside
interface GigabitEthernet0/0.20
 ip nat inside
interface GigabitEthernet0/0.30
 ip nat inside
interface GigabitEthernet0/0.40
 ip nat inside
 exit
ip access-list standard NAT-VLANS
 permit 192.168.10.0 0.0.0.255
 permit 192.168.20.0 0.0.0.255
 permit 192.168.30.0 0.0.0.255
 permit 192.168.40.0 0.0.0.255
 exit
ip nat inside source list NAT-VLANS interface GigabitEthernet0/1 overload
ip route 0.0.0.0 0.0.0.0 10.0.246.1
end
```

Liaison R1-R2 en VLAN 250 :

```
! SW1 et SW2
vlan 250
 name INTERCO-R1-R2
interface GigabitEthernet1/0/1
 switchport trunk allowed vlan add 250
interface Port-channel1
 switchport trunk allowed vlan add 250
! (SW1 : aussi Gi1/0/45-46 ; SW2 : Gi1/0/3-4)

! R1
interface GigabitEthernet0/0.250
 description INTERCO-R2
 encapsulation dot1Q 250
 ip address 10.0.250.1 255.255.254.0

! R2
interface GigabitEthernet0/0.250
 description INTERCO-R1
 encapsulation dot1Q 250
 ip address 10.0.250.2 255.255.254.0
```

> **À valider avec le tuteur** : branchement de 2 routeurs sur le réseau du campus (2 prises ou 1 switch) et accord pour sortir sur Internet.

---

## 5. SPAN – état et captures à réaliser

| Switch | Source | Destination (PC Wireshark, sans IP) |
|---|---|---|
| SW1 | Gi1/0/40 (port serveurs) | **Gi1/0/48** |
| SW2 | VLAN 40 (both) | **Gi1/0/12** |

Rien à reconfigurer. Option : sur SW1, mettre le trunk vers R1 en source pour voir tout le trafic routé :

```
no monitor session 1
monitor session 1 source interface GigabitEthernet1/0/1 both
monitor session 1 destination interface GigabitEthernet1/0/48
```

Captures pour L7 (T23 à T25), enregistrées en `.pcapng` dans `L7_Dossier_de_tests/` :
- `icmp` : ping VLAN 10 → 192.168.40.20 ;
- `tls` : ouverture de https://srv-web.lab.mediaschool.local ;
- `ssh` : tentative depuis le VLAN 10 (refusée par l'ACL).

---

## 6. Vérifications après corrections

```
show access-lists                 ! compteurs permit/deny de SSH-ADMIN
show running-config | include vty|access-class
show track 1
show standby brief                ! R1 Active 110, R2 Standby 100 (P = preempt)
show ip nat translations
show ip dhcp binding              ! aucune adresse en double entre R1 et R2
show ip source binding            ! bindings des serveurs VLAN 40
show ip arp inspection statistics vlan 40
show monitor session 1
show spanning-tree vlan 30        ! SW1 root
```

## 7. Retour arrière

| Élément | Commande |
|---|---|
| ACL VTY | `line vty 0 4` → `no access-class SSH-ADMIN in` |
| Track HSRP | `no standby <groupe> track 1` |
| Preempt R2 | `no standby <groupe> preempt` |
| NAT R2 | `no ip nat inside source list NAT-VLANS interface GigabitEthernet0/1 overload` |
| Binding DAI | `no ip source binding <MAC> vlan 40 <IP> interface <port>` |
| Tout (avant `write memory`) | `reload` sans sauvegarder, ou `copy startup-config running-config` |

> **Câble console branché en permanence** pendant les changements SSH/ACL.
