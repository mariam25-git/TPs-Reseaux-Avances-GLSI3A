# TP DHCP — Serveur DHCP avec ISC Kea

Services Réseaux Avancés — L3 GLSI A — ESP Dakar (Dr GUEYE)
Étudiante : Mariem Mato TOURAKI
Date du TP : 9 décembre 2026

Le rapport complet au format PDF est dans ce dossier : [Rapport_TP_DHCP_Kea.pdf](Rapport_TP_DHCP_Kea.pdf)
La configuration finale de Kea est dans : [config/kea-dhcp4.conf](config/kea-dhcp4.conf)

## Objectif

Déployer un serveur DHCP avec Kea (successeur d'isc-dhcp-server), puis le piloter par son API REST :

1. Installer kea-dhcp4-server et configurer un sous-réseau, un pool d'adresses et une réservation par adresse MAC.
2. Valider la syntaxe (kea-dhcp4 -t) puis redémarrer le service.
3. Provoquer une demande d'adresse depuis un client et observer le cycle DORA avec Wireshark.
4. Vérifier que le client dont le MAC est réservé reçoit toujours la même adresse.
5. Basculer le stockage des baux vers MySQL (kea-admin db-init) et interroger les baux avec l'API REST (lease4-get-all).

## Environnement

| Élément | Détail |
|---|---|
| Hyperviseur | VirtualBox sur Windows |
| Serveur | VM Ubuntu_maryam (Ubuntu 24.04), Kea 2.4.1, MySQL 8.0.46 |
| Client | VM client-dhcp (clone du serveur, nouvelles adresses MAC) |
| Réseau du TP | Réseau interne VirtualBox « reseau-tp-dhcp », 192.168.10.0/24 |
| Carte 1 du serveur (enp0s3) | Accès par pont : Internet et SSH |
| Carte 2 du serveur (enp0s8) | Réseau interne, adresse fixe 192.168.10.1/24, MAC 08:00:27:cf:91:68 |
| Carte du client (enp0s8) | Réseau interne, MAC 08:00:27:60:3f:d3 |
| Pool dynamique | 192.168.10.100 à 192.168.10.200 |
| Adresse réservée au client | 192.168.10.50 |
| DNS distribués | 1.1.1.1 et 8.8.8.8 |
| Domaine | lab.local |
| Durée de bail | 3600 s (renew 900 s, rebind 1800 s) |

Le réseau du TP est isolé dans un réseau interne pour que Kea ne réponde pas aux appareils du réseau de la maison.

## 1. Création du client par clonage

Clone intégral de la VM serveur, avec génération de nouvelles adresses MAC.

![Clonage de la VM](captures/01-clone-client-dhcp.png)
![Liste des VM](captures/02-liste-vm.png)

Adresses avant configuration : sur le serveur, enp0s8 n'a pas encore d'adresse IP. Sur le client, enp0s8 a la MAC 08:00:27:60:3f:d3, qui sera réservée.

![Serveur : interfaces](captures/03-serveur-interfaces-avant.png)
![Client : interfaces](captures/04-client-interfaces-avant.png)
![Client : adaptateur 2 en réseau interne](captures/05-client-adaptateur2-reseau-interne.png)

## 2. Installation de Kea et adresse du serveur

```bash
sudo apt update
sudo apt install kea-dhcp4-server -y
kea-dhcp4 -V

sudo nmcli con add type ethernet ifname enp0s8 con-name tp-dhcp ipv4.method manual ipv4.addresses 192.168.10.1/24
sudo nmcli con up tp-dhcp
ip -br address show enp0s8
```

![enp0s8 avec 192.168.10.1/24](captures/06-serveur-enp0s8-192-168-10-1.png)

## 3. Configuration de Kea (backend memfile)

```bash
sudo cp /etc/kea/kea-dhcp4.conf /etc/kea/kea-dhcp4.conf.bak
sudo nano /etc/kea/kea-dhcp4.conf
sudo kea-dhcp4 -t /etc/kea/kea-dhcp4.conf
sudo systemctl restart kea-dhcp4-server
sudo systemctl status kea-dhcp4-server
```

Le sous-réseau, le pool, les options (passerelle, DNS, domaine) et la réservation sont ceux du tableau ci-dessus. La configuration finale complète est dans [config/kea-dhcp4.conf](config/kea-dhcp4.conf).

## 4. Cycle DORA

Capture sur le serveur, puis nouvelle demande sur le client :

```bash
# Serveur
sudo tcpdump -i enp0s8 -n -Z root -w ~/dora.pcap port 67 or port 68

# Client
sudo nmcli con down tp-client
sudo rm -f /var/lib/NetworkManager/internal-*-enp0s8.lease
sudo nmcli con up tp-client
ip -br address show enp0s8
```

Le client reçoit 192.168.10.50.

![Client : 192.168.10.50](captures/13-client-adresse-reservee.png)

Le fichier dora.pcap est copié sur Windows (scp maryam@192.168.1.16:dora.pcap .) puis ouvert dans Wireshark avec le filtre bootp.

![Wireshark : cycle DORA](captures/14-wireshark-cycle-dora.png)

| Paquets | Message |
|---|---|
| 3 | Discover (client vers broadcast) |
| 4 | Offer (192.168.10.1 vers 192.168.10.50) |
| 5 | Request (client) |
| 6 | ACK (192.168.10.1 vers 192.168.10.50) |
| 1 et 2 | Le client redemande son ancienne adresse, le serveur répond NAK, le client repart par un Discover |
| 7 et 8 | Renouvellement du bail (Request puis ACK) |

## 5. Réservation par adresse MAC

Après plusieurs coupures et réactivations de la connexion, le client reçoit toujours 192.168.10.50 :

```bash
for i in 1 2 3; do sudo nmcli con down tp-client; sudo nmcli con up tp-client; ip -br address show enp0s8; done
```

## 6. Bascule vers MySQL

```bash
sudo apt install kea-admin mysql-server -y
sudo mysql -e "CREATE DATABASE kea;"
sudo mysql -e "CREATE USER 'kea'@'localhost' IDENTIFIED BY 'Passer123';"
sudo mysql -e "GRANT ALL PRIVILEGES ON kea.* TO 'kea'@'localhost';"
sudo mysql -e "SET GLOBAL log_bin_trust_function_creators = 1;"
sudo kea-admin db-init mysql -u kea -p 'Passer123' -n kea
```

![MySQL : création et db-init](captures/15-mysql-creation-et-db-init.png)

Dans kea-dhcp4.conf, le bloc lease-database de type memfile est remplacé par un bloc de type mysql, et on ajoute un control-socket et le hook lease_cmds (voir [config/kea-dhcp4.conf](config/kea-dhcp4.conf)).

![Kea actif avec MySQL](captures/18-kea-actif-avec-mysql.png)

Vérification que le bail est dans la base :

```bash
sudo mysql -e "USE kea; SELECT INET_NTOA(address) AS ip, HEX(hwaddr) AS mac, hostname FROM lease4;"
```

Résultat : 192.168.10.50, 080027603FD3, client-dhcp.

## 7. API REST (kea-ctrl-agent)

```bash
sudo apt install kea-ctrl-agent -y
sudo systemctl enable --now kea-ctrl-agent
sudo apt install curl -y
curl -s -X POST -u kea-api:Passer123 -H "Content-Type: application/json" -d '{ "command": "lease4-get-all", "service": ["dhcp4"] }' http://127.0.0.1:8000
```

À l'installation, l'agent exige une authentification (utilisateur kea-api). On choisit l'option configured_password pour définir le mot de passe.

![kea-ctrl-agent actif](captures/19-kea-ctrl-agent-actif.png)

Réponse de l'API : result 0, « 1 IPv4 lease(s) found. », avec 192.168.10.50, la MAC 08:00:27:60:3f:d3 et le hostname client-dhcp.

![Réponse de lease4-get-all](captures/20-api-lease4-get-all.png)

Point de vérification du TP : le client réservé reçoit la même adresse à chaque renouvellement, et lease4-get-all renvoie ce bail alors que les baux sont stockés dans MySQL.

## Difficultés rencontrées

### 1. Le client ne reçoit aucune adresse

Le client affichait « La configuration IP n'a pas pu être réservée ». Avec tcpdump sur le serveur, on voyait les Request du client arriver, mais aucune réponse.

![Erreur sur le client](captures/07-client-erreur-pas-adresse.png)
![tcpdump : requêtes sans réponse](captures/08-tcpdump-requetes-sans-reponse.png)

Le journal de Kea donnait la cause : OPEN_SOCKET_FAIL, « Address already in use ».

![Journal de Kea](captures/09-kea-open-socket-fail.png)

La commande ss -lunp montrait que dhcpd, l'ancien serveur isc-dhcp-server, occupait déjà le port UDP 67.

![dhcpd sur le port 67](captures/10-dhcpd-occupe-port-67.png)

Solution : arrêter et désactiver l'ancien serveur, puis redémarrer Kea.

```bash
sudo systemctl stop isc-dhcp-server
sudo systemctl disable isc-dhcp-server
sudo systemctl restart kea-dhcp4-server
```

Kea démarre alors correctement (DHCP4_STARTED).

![Kea démarré](captures/11-kea-demarre-correctement.png)

### 2. tcpdump : Permission denied

tcpdump abandonne ses droits root pendant la capture et ne peut pas écrire dans /tmp.

![Permission denied](captures/12-tcpdump-permission-denied.png)

Solution : l'option -Z root et un fichier dans le dossier personnel.

```bash
sudo tcpdump -i enp0s8 -n -Z root -w ~/dora.pcap port 67 or port 68
```

### 3. Kea ne démarre pas avec le hook lease_cmds

Avec "library": "libdhcp_lease_cmds.so" (nom seul), Kea s'arrêtait avec HOOKS_OPEN_ERROR.

![Erreur du hook](captures/16-erreur-hook-lease-cmds.png)

La commande find a donné l'emplacement réel du fichier.

![Chemin du hook](captures/17-chemin-du-hook-find.png)

Solution : mettre le chemin complet dans hooks-libraries.

```
/usr/lib/x86_64-linux-gnu/kea/hooks/libdhcp_lease_cmds.so
```

### 4. Autres points

| Point | Solution |
|---|---|
| apt bloqué (« Waiting for cache lock ») | Les mises à jour automatiques d'Ubuntu tournent : attendre la fin |
| curl absent | sudo apt install curl -y |
| kea-ctrl-agent exige un mot de passe | Option configured_password à l'installation, puis curl -u kea-api:motdepasse |

## Remarque de sécurité

Le mot de passe Passer123 est celui du TP (donné dans le cours). Dans un vrai déploiement, il faut un mot de passe solide et un fichier de configuration protégé.
