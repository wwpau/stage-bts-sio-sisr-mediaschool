# Commandes de configuration et de vérification — SW1 (SW-PAULA)

- **Projet :** Sécurisation et mise en œuvre d'une infrastructure systèmes et réseaux
- **Équipement :** Switch Cisco Catalyst (SW1 / SW-PAULA)
- **Auteur :** Paula Contreras
- **Date :** 1 décembre 2026

---

## 1. VLANs et liaison Trunk vers R1

```cisco
configure terminal
no ip domain-lookup

vlan 10
 name DIRECTION
vlan 20
 name RH
vlan 30
 name ADMIN
vlan 40
 name SERVEURS
exit

interface GigabitEthernet1/0/1
 description Lien Trunk vers R1 (Gi0/0)
 switchport mode trunk
 switchport trunk allowed vlan 10,20,30,40
 no shutdown
exit
```

---

## 2. Interface de gestion (VLAN 30) et passerelle par défaut

```cisco
interface Vlan30
 description Management SW1 - VLAN 30 (ADMIN)
 ip address 192.168.30.11 255.255.255.0
 no shutdown
exit

ip default-gateway 192.168.30.1
```

---

## 3. Accès SSH temporaire (Vlan99 — incident port console)

```cisco
vlan 99
 name VLAN0099
exit

interface GigabitEthernet1/0/2
 description Acces SSH secours (port console HS)
 switchport mode access
 switchport access vlan 99
 no shutdown
exit

interface Vlan99
 description Management temporaire secours
 ip address 192.168.99.1 255.255.255.0
 no shutdown
exit
```

---

## 4. Ports d'accès et PortFast

```cisco
interface GigabitEthernet1/0/10
 description Acces VLAN 10 - DIRECTION
 switchport mode access
 switchport access vlan 10
 spanning-tree portfast
 no shutdown
exit

interface GigabitEthernet1/0/20
 description Acces VLAN 20 - RH
 switchport mode access
 switchport access vlan 20
 spanning-tree portfast
 no shutdown
exit

interface GigabitEthernet1/0/30
 description Acces VLAN 30 - ADMIN
 switchport mode access
 switchport access vlan 30
 spanning-tree portfast
 no shutdown
exit

interface GigabitEthernet1/0/40
 description Acces VLAN 40 - SERVEURS
 switchport mode access
 switchport access vlan 40
 spanning-tree portfast
 no shutdown
exit
```

---

## 5. Restriction SSH par ACL (VTY)

```cisco
ip access-list standard ACL_SSH_ADMIN
 permit 192.168.30.0 0.0.0.255
 permit 192.168.99.0 0.0.0.255
 deny any log
exit

line vty 0 15
 access-class ACL_SSH_ADMIN in
 transport input ssh
 login local
exit
```

---

## 6. Sécurité niveau 2 (DHCP Snooping, DAI, Port Security) et SPAN

```cisco
ip dhcp snooping
ip dhcp snooping vlan 10,20,30,40
no ip dhcp snooping information option
ip arp inspection vlan 10,20,30,40

interface GigabitEthernet1/0/1
 ip dhcp snooping trust
 ip arp inspection trust
exit

! Exemple de sécurité sur port d'accès (à appliquer sur les ports actifs)
interface GigabitEthernet1/0/10
 switchport port-security
 switchport port-security maximum 2
 switchport port-security mac-address sticky
 switchport port-security violation restrict
exit

monitor session 1 source vlan 40
monitor session 1 destination interface GigabitEthernet1/0/12
exit
```

---

## 7. Agrégation de liens LACP (Port-channel 1) et Spanning-Tree Root Bridge

```cisco
interface range GigabitEthernet1/0/45-46
 description Lien LACP vers SW2 (Gi1/0/3-4)
 switchport mode trunk
 switchport trunk allowed vlan 10,20,30,40
 channel-group 1 mode active
 ip dhcp snooping trust
 ip arp inspection trust
 no shutdown
exit

interface Port-channel1
 description Port-channel 1 - Trunk LACP vers SW2
 switchport mode trunk
 switchport trunk allowed vlan 10,20,30,40
 ip dhcp snooping trust
 ip arp inspection trust
exit

spanning-tree vlan 10,20,30,40 priority 4096
end

write memory
```

---

## 8. Commandes de vérification

```cisco
show vlan brief
show interfaces trunk
show etherchannel summary
show spanning-tree vlan 10,20,30,40 root
show ip dhcp snooping
show ip arp inspection vlan 10,20,30,40
ping 192.168.30.1
ping 192.168.30.12
```
