# L3 – Commandes de Configuration du Routeur R1 (Cisco 1941)

**Projet :** Sécurisation et mise en œuvre d'une infrastructure systèmes et réseaux (Mission 2)
**Organisme d'accueil :** Campus Mediaschool Toulouse
**Auteur :** Paula Contreras
**Date :** 26 novembre 2026

> **Note de sécurité :** Conformément à la règle *Zéro secret sur Git*, les mots de passe sont remplacés par des variables génériques (`<MOT_DE_PASSE_ENABLE>`, `<MOT_DE_PASSE_ADMIN>`).

---

## 1. Réinitialisation d'usine via ROMMON (si configuration résiduelle)

! Interrompre le démarrage (Ctrl+Break) pour accéder au mode ROMMON
rommon 1 > confreg 0x2142
rommon 2 > reset

! Après redémarrage sans charger la NVRAM
Router> enable
Router# erase startup-config
Router# configure terminal
Router(config)# config-register 0x2102
Router(config)# end
Router# write memory

---

## 2. Identité, durcissement et accès SSH v2

configure terminal
hostname R1
ip domain-name lab.mediaschool.local
no ip domain-lookup
service password-encryption

enable secret <MOT_DE_PASSE_ENABLE>
username admin privilege 15 secret <MOT_DE_PASSE_ADMIN>

crypto key generate rsa modulus 2048
ip ssh version 2

line console 0
 logging synchronous
 login local
exit

line vty 0 4
 transport input ssh
 login local
exit

---

## 3. Router-on-a-Stick (802.1Q) et HSRP v2 (Actif)

interface GigabitEthernet0/0
 no ip address
 no shutdown
exit

! VLAN 10 - DIRECTION
interface GigabitEthernet0/0.10
 description VLAN_10_DIRECTION
 encapsulation dot1Q 10
 ip address 192.168.10.2 255.255.255.0
 ip nat inside
 standby version 2
 standby 10 ip 192.168.10.1
 standby 10 priority 110
 standby 10 preempt
exit

! VLAN 20 - RH
interface GigabitEthernet0/0.20
 description VLAN_20_RH
 encapsulation dot1Q 20
 ip address 192.168.20.2 255.255.255.0
 ip nat inside
 standby version 2
 standby 20 ip 192.168.20.1
 standby 20 priority 110
 standby 20 preempt
exit

! VLAN 30 - ADMIN
interface GigabitEthernet0/0.30
 description VLAN_30_ADMIN
 encapsulation dot1Q 30
 ip address 192.168.30.2 255.255.255.0
 ip nat inside
 standby version 2
 standby 30 ip 192.168.30.1
 standby 30 priority 110
 standby 30 preempt
exit

! VLAN 40 - SERVEURS
interface GigabitEthernet0/0.40
 description VLAN_40_SERVEURS
 encapsulation dot1Q 40
 ip address 192.168.40.2 255.255.255.0
 ip nat inside
 standby version 2
 standby 40 ip 192.168.40.1
 standby 40 priority 110
 standby 40 preempt
exit

---

## 4. Interface WAN Campus, routage par défaut et NAT Overload

interface GigabitEthernet0/1
 description WAN_CAMPUS
 ip address dhcp
 ip nat outside
 no shutdown
exit

ip route 0.0.0.0 0.0.0.0 10.0.246.1

access-list 1 permit 192.168.10.0 0.0.0.255
access-list 1 permit 192.168.20.0 0.0.0.255
access-list 1 permit 192.168.30.0 0.0.0.255
access-list 1 permit 192.168.40.0 0.0.0.255
ip nat inside source list 1 interface GigabitEthernet0/1 overload

---

## 5. Serveur DHCP interne (VLANs 10, 20, 30 et 40)

! VLAN 10
ip dhcp excluded-address 192.168.10.1 192.168.10.19
ip dhcp excluded-address 192.168.10.201 192.168.10.254
ip dhcp pool POOL_VLAN10
 network 192.168.10.0 255.255.255.0
 default-router 192.168.10.1
 dns-server 192.168.40.10 1.1.1.1
exit

! VLAN 20
ip dhcp excluded-address 192.168.20.1 192.168.20.19
ip dhcp excluded-address 192.168.20.201 192.168.20.254
ip dhcp pool POOL_VLAN20
 network 192.168.20.0 255.255.255.0
 default-router 192.168.20.1
 dns-server 192.168.40.10 1.1.1.1
exit

! VLAN 30
ip dhcp excluded-address 192.168.30.1 192.168.30.19
ip dhcp excluded-address 192.168.30.201 192.168.30.254
ip dhcp pool POOL_VLAN30
 network 192.168.30.0 255.255.255.0
 default-router 192.168.30.1
 dns-server 192.168.40.10 1.1.1.1
exit

! VLAN 40
ip dhcp excluded-address 192.168.40.1 192.168.40.49
ip dhcp excluded-address 192.168.40.201 192.168.40.254
ip dhcp pool POOL_VLAN40
 network 192.168.40.0 255.255.255.0
 default-router 192.168.40.1
 dns-server 192.168.40.10 1.1.1.1
exit

end
write memory

---

## 6. Commandes de vérification et de diagnostic

show ip interface brief
show standby brief
show running-config | section ip dhcp pool
show ip route static
ping 8.8.8.8
