# TP DNS avec BIND9 – domaine groupe10.lab

TP de Services Réseaux Avancés (L3 GLSI, ESP/UCAD) : mise en place d'une infrastructure DNS
avec BIND9, intégrée à un serveur DHCP Kea, sur le réseau 192.168.10.0/24.

Travail réalisé individuellement par Mariem Mato Touraki (L3 GLSIA, ESP).

## Architecture

| Machine | Rôle | Adresse IP |
|---|---|---|
| ns1 | DNS primaire et cache récursif | 192.168.10.10 |
| ns2 | DNS secondaire | 192.168.10.11 |
| dhcp | Serveur DHCP Kea | 192.168.10.5 |
| srv-web | Serveurs SSH et noVNC | 192.168.10.20 |
| client1 | Poste client (adresse reçue par DHCP) | 192.168.10.50 |

## Contenu du dossier

| Fichier ou dossier | Contenu |
|---|---|
| `ns1/named.conf.options` | Cache récursif : ACL `lan`, redirecteurs, version masquée |
| `ns1/named.conf.local` | Zones primaires, transfert protégé par clé TSIG |
| `ns1/zones/` | Zone directe `groupe10.lab` et zone inverse `10.168.192.in-addr.arpa` |
| `ns2/` | Configuration du serveur secondaire |
| `dhcp/` | Configuration Kea (voir `LISEZ-MOI.txt`) |
| `pare-feu/regles-ufw.sh` | Règles ufw : SSH et port 53 limité au réseau du TP |
| `tests.sh` | Tests automatiques à lancer depuis client1 |
| `transfer.key.example` | Modèle de la clé TSIG (la vraie clé n'est pas versionnée) |
| `rapport/` | Rapport de TP en PDF (déposé à la fin du TP) |
| `captures/` | Captures d’écran du TP, numérotées dans l’ordre de réalisation |

## Déploiement

Sur ns1 :

```bash
sudo cp ns1/named.conf.options ns1/named.conf.local /etc/bind/
sudo mkdir -p /etc/bind/zones && sudo cp ns1/zones/* /etc/bind/zones/
# créer /etc/bind/transfer.key (voir transfer.key.example), droits root:bind 640
sudo named-checkconf
sudo named-checkzone groupe10.lab /etc/bind/zones/db.groupe10.lab
sudo named-checkzone 10.168.192.in-addr.arpa /etc/bind/zones/db.192.168.10
sudo systemctl restart named
```

Sur ns2 : copier `ns2/named.conf.options` et `ns2/named.conf.local` dans `/etc/bind/`,
copier la même clé `transfer.key` (avec `scp`), puis `sudo named-checkconf && sudo systemctl restart named`.

## Tests

Depuis client1 :

```bash
./tests.sh
```

## Sécurité

- Le transfert de zone est protégé par une clé TSIG (`transfer-key`) : un AXFR sans clé est refusé.
- La version de BIND est masquée (`version "non communiquee"`).
- Le port 53 n'est ouvert qu'au réseau 192.168.10.0/24 (ufw).
- Aucun mot de passe ni secret n'est versionné dans ce dépôt.
