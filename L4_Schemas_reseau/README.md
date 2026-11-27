# L4 — Plan d'adressage réseau

Ce dossier contient le plan d'adressage de l'infrastructure (`Plan_Adressage-Stage.xlsx`), validé avec l'encadrement et mis à jour suite au relevé terrain sur le réseau du campus (`ipconfig /all`).

## Paramètres clés intégrés
- **VLANs internes :** VLAN 10 (`DIRECTION`), VLAN 20 (`RH`), VLAN 30 (`ADMIN`) et VLAN 40 (`SERVEURS`) avec passerelles virtuelles HSRP (`.1`).
- **Liaison dédiée R1–R2 :** `10.0.250.0/23`.
- **Réseau WAN du campus (école) :** `10.0.246.0/23` (passerelle `10.0.246.1`, DNS `1.1.1.1` / `8.8.8.8`).
