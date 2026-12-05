<p align="center">
  <img src="images/logo_esp.png" alt="École Supérieure Polytechnique" width="320">
</p>

<h3 align="center">École Supérieure Polytechnique de Dakar</h3>
<p align="center">Département Génie Informatique</p>

<br>

<p align="center">Rapport de travaux pratiques — Services Réseaux Avancés</p>

<h1 align="center">TP — Protocole SSH</h1>
<h3 align="center">Mise en place du protocole SSH</h3>
<p align="center"><i>serveur OpenSSH, connexion distante, authentification par clés, tunnel SSH</i></p>

<br>

<p align="center">
  Réalisé en binôme par :<br>
  <b>Manzidath Abèdjè ENIAYEOU</b><br>
  <b>Mariem Mato TOURAKI</b><br><br>
  Classe : <b>L3 GLSI A</b><br>
  Enseignant : Dr GUEYE<br><br>
  Année universitaire 2026-2027
</p>

<p align="center"><a href="Rapport_TP_SSH_ENIAYEOU_TOURAKI.pdf">Version PDF du rapport</a></p>

---

## Introduction

**Objectif du TP** : comprendre comment utiliser SSH (*Secure Shell*) pour sécuriser l'accès à une machine distante. SSH permet d'ouvrir un terminal sur une autre machine à travers une connexion **chiffrée**. Il repose sur un modèle client/serveur : le **serveur** fait tourner le programme `sshd`, qui attend les connexions sur le **port TCP 22**, et le **client** s'y connecte avec la commande `ssh`.

Le TP comporte quatre parties : l'installation du serveur SSH, la connexion depuis un client, la configuration des clés SSH pour se connecter sans mot de passe, et la création d'un tunnel SSH.

### Environnement de travail

Le TP a été réalisé en binôme avec trois machines reliées au même réseau (172.20.10.0/28, passerelle 172.20.10.1) :

- le **serveur SSH** est le PC de Manzidath, **manzi-book**, sous Ubuntu 26.04.1 LTS, à l'adresse **172.20.10.3** ; un compte `maryam` y a été créé pour la binôme ;

- le **client Windows**, utilisé pour la connexion et pour le tunnel, est le PC de Mariem, à l'adresse **172.20.10.4** ;

- le **client Linux**, utilisé pour la configuration des clés, est une machine virtuelle Ubuntu 24.04.3 (**maryam-VirtualBox**) sur le PC de Mariem, dont la carte réseau est en accès par pont, à l'adresse **172.20.10.6**.

### Vérification de la liaison réseau

Avant d'utiliser SSH, on relève l'adresse IP de chaque machine, puis on vérifie avec **ping** que le client joint le serveur.

```
$ hostname -I            # sur le serveur (Linux)
C:\> ipconfig            # sur le client Windows
C:\> ping 172.20.10.3
```

![Figure 1 : adresses IP du serveur](captures/01_hostname_serveur.png)

*Figure 1 : adresses IP du serveur*

L'adresse du serveur est **172.20.10.3** ; la seconde adresse (172.17.0.1) est l'interface `docker0` créée par Docker, qui n'est pas utilisée ici.

![Figure 2 : adresse IP du client Windows](captures/03_ipconfig_client_wifi.png)

*Figure 2 : adresse IP du client Windows*

![Figure 3 : ping du client Windows vers le serveur](captures/04_ping_client_vers_serveur.png)

*Figure 3 : ping du client Windows vers le serveur*

Les 4 paquets reviennent sans perte : les deux machines communiquent. Le TTL de 64 indique que la réponse vient d'une machine Linux.

## 1. Installation de SSH sur le serveur

### 1.1 Installation du paquet openssh-server

```
$ sudo apt update
$ sudo apt install openssh-server
$ apt policy openssh-server
```

![Figure 4 : installation et version d'openssh-server](captures/05_install_policy_openssh.png)

*Figure 4 : installation et version d'openssh-server*

`apt update` met à jour la liste des paquets, `apt install` installe le serveur SSH. `apt policy` affiche la version installée (**1:10.2p1-2ubuntu3.8**), identique à la version disponible : le serveur est à jour.

### 1.2 Activation et démarrage du service

```
$ sudo systemctl enable ssh
$ sudo systemctl start ssh
$ systemctl status ssh
```

![Figure 5 : activation du service au démarrage](captures/06_systemctl_enable_ssh.png)

*Figure 5 : activation du service au démarrage*

`enable` programme le lancement **automatique au démarrage** du système (création de liens dans systemd) ; `start` démarre le service **immédiatement**.

![Figure 6 : état du service ssh](captures/07_systemctl_start_status_ssh.png)

*Figure 6 : état du service ssh*

Le service est **enabled** et **active (running)**. Le journal indique « Server listening on 0.0.0.0 port 22 » et « :: port 22 » : sshd écoute sur toutes les adresses IPv4 et IPv6.

![Figure 7 : état de ssh.socket](captures/08_status_ssh_socket.png)

*Figure 7 : état de ssh.socket*

Sur cette version d'Ubuntu, SSH utilise l'**activation par socket** : `ssh.socket` (systemd) écoute le port 22 et démarre `ssh.service` à l'arrivée d'une connexion.

### 1.3 Vérification du port 22

```
$ sudo ss -tlnp | grep -w 22   # -t TCP, -l en écoute, -n numérique, -p programme
$ sudo ufw status
```

![Figure 8 : le port 22 est en écoute](captures/09_ss_port22.png)

*Figure 8 : le port 22 est en écoute*

![Figure 9 : état du pare-feu du serveur](captures/10_ufw_status.png)

*Figure 9 : état du pare-feu du serveur*

Le port 22 est en état **LISTEN** sur 0.0.0.0:22 et [::]:22, tenu par `sshd` et `systemd`. `ss` est le remplaçant moderne de `netstat`. Le pare-feu `ufw` est inactif : le port 22 est donc accessible.

## 2. Connexion SSH depuis le client

### 2.1 Création du compte sur le serveur

```
$ sudo adduser maryam
$ id maryam
$ getent passwd maryam
$ ls -ld /home/maryam
$ ssh-keygen -lf /etc/ssh/ssh_host_ed25519_key.pub   # empreinte du serveur
```

![Figure 10 : création du compte maryam et empreinte du serveur](captures/11_adduser_maryam_empreinte.png)

*Figure 10 : création du compte maryam et empreinte du serveur*

`adduser` crée l'utilisateur `maryam` (uid 1007), son groupe et son dossier `/home/maryam`, puis demande son mot de passe. La dernière commande affiche l'**empreinte** de la clé d'hôte du serveur (`SHA256:OT/hTMFt...qOdI`), qui permettra au client de vérifier qu'il se connecte bien au bon serveur.

### 2.2 Connexion depuis le client Windows

```
C:\Users\HP 840 G6> ssh maryam@172.20.10.3
```

![Figure 11 : connexion du client Windows au serveur SSH](captures/12_connexion_ssh_maryam_windows.png)

*Figure 11 : connexion du client Windows au serveur SSH*

À la première connexion, le client affiche l'empreinte du serveur : elle est identique à celle relevée sur le serveur. Après `yes`, elle est enregistrée dans le fichier `known_hosts` du client, puis le mot de passe est demandé. L'invite `maryam@manzi-book:~$` montre que la binôme travaille sur le serveur depuis son propre PC.

## 3. Configuration des clés SSH

L'authentification par clés remplace le mot de passe par une **paire de clés** : la clé **privée** reste secrète sur la machine qui l'a créée, la clé **publique** est copiée sur la machine à laquelle on veut se connecter.

### 3.1 Génération de la paire de clés sur le serveur

```
$ ssh-keygen -t rsa
$ ls -a
$ cd .ssh/
$ ls
```

![Figure 12 : génération de la paire de clés RSA](captures/14_ssh_keygen_rsa_ls_a.png)

*Figure 12 : génération de la paire de clés RSA*

![Figure 13 : contenu du dossier ~/.ssh](captures/15_contenu_ssh.png)

*Figure 13 : contenu du dossier ~/.ssh*

La clé RSA de **3072 bits** est enregistrée dans `~/.ssh/id_rsa` (clé privée) et `~/.ssh/id_rsa.pub` (clé publique). La passphrase est laissée vide pour que la connexion ne demande rien. `ls -a` montre le dossier caché `.ssh`, qui contient bien les deux fichiers.

### 3.2 Préparation du client Linux

La clé publique est envoyée au client avec `scp`, qui fonctionne à travers SSH : le client Linux doit donc lui aussi faire tourner un serveur SSH. On l'installe avec les mêmes commandes qu'en partie 1, puis on autorise le port 22 dans son pare-feu.

```
$ sudo apt install openssh-server
$ sudo systemctl enable ssh
$ sudo systemctl start ssh
$ sudo ss -tlnp | grep -w 22
$ sudo ufw allow ssh
```

![Figure 14 : activation du serveur SSH sur le client Linux](captures/18_vm_enable_start_ssh.png)

*Figure 14 : activation du serveur SSH sur le client Linux*

![Figure 15 : port 22 en écoute et ouverture du pare-feu sur le client Linux](captures/21_vm_diagnostic_ufw_allow_ssh.webp)

*Figure 15 : port 22 en écoute et ouverture du pare-feu sur le client Linux*

Le client Linux a l'adresse **172.20.10.6** et sshd y écoute sur le port 22. Son pare-feu `ufw` étant actif, la commande `sudo ufw allow ssh` autorise les connexions sur le port 22. Le serveur joint bien le client :

![Figure 16 : ping du serveur vers le client Linux](captures/17_ping_serveur_vers_vm.png)

*Figure 16 : ping du serveur vers le client Linux*

### 3.3 Copie de la clé publique vers le client

```
$ scp id_rsa.pub maryam@172.20.10.6:/home/maryam
```

![Figure 17 : copie de la clé publique du serveur vers le client](captures/22_scp_cle_vers_vm.png)

*Figure 17 : copie de la clé publique du serveur vers le client*

Le fichier id_rsa.pub (570 octets) est copié en entier. On vérifie sa présence dans le répertoire personnel du client :

![Figure 18 : la clé publique est présente dans /home/maryam du client](captures/23_ls_vm_cle_presente.png)

*Figure 18 : la clé publique est présente dans /home/maryam du client*

### 3.4 Autorisation de la clé et test de connexion

Pour qu'une connexion se fasse sans mot de passe, la clé publique doit figurer dans le fichier `~/.ssh/authorized_keys` du compte cible : c'est la liste des clés autorisées à se connecter à ce compte. On l'y ajoute sur le client, et on restreint les droits :

![Figure 19 : ajout de la clé dans authorized_keys et réglage des droits](captures/25_authorized_keys_vm.png)

*Figure 19 : ajout de la clé dans authorized_keys et réglage des droits*

`cat ... >>` **ajoute** la clé à la fin du fichier sans écraser son contenu. Les droits **700** sur `~/.ssh` et **600** sur `authorized_keys` (-rw-------) sont obligatoires : sshd refuse un fichier que d'autres utilisateurs pourraient modifier. La commande `ssh-copy-id` réalise ces opérations en une seule étape.

```
$ ssh maryam@172.20.10.6
```

![Figure 20 : connexion du serveur au client sans mot de passe](captures/26_test_ssh_vm_sans_mot_de_passe.png)

*Figure 20 : connexion du serveur au client sans mot de passe*

La connexion s'ouvre **sans mot de passe** : le client a trouvé la clé dans authorized_keys et a vérifié, par un défi signé avec la clé privée, que le serveur la possède bien. Aucun secret ne circule sur le réseau.

## 4. Tunnel SSH en ligne de commande

Un tunnel SSH fait transiter un autre protocole (HTTP, MySQL, FTP...) à l'intérieur d'une connexion SSH chiffrée, à travers le seul port 22.

### 4.1 Mise en place du serveur web

L'énoncé demande de mettre en place au préalable un serveur web ou une base de données sur la machine Linux. Nous avons choisi le serveur web **Apache**.

```
$ sudo apt install apache2
$ systemctl status apache2
```

![Figure 21 : état du service apache2](captures/27_status_apache2.png)

*Figure 21 : état du service apache2*

Apache est **enabled** et **active (running)**. Sa page par défaut s'affiche sur le serveur à l'adresse http://localhost :

![Figure 22 : page par défaut d'Apache sur le serveur](captures/28_apache_page_localhost.png)

*Figure 22 : page par défaut d'Apache sur le serveur*

### 4.2 Création du tunnel depuis le client Windows

```
C:\Users\HP 840 G6> ssh -L 1024:127.0.0.1:80 maryam@172.20.10.3
```

L'option `-L` crée une redirection locale : le port **1024** du client est relié, à travers la connexion SSH, au port **80** de l'adresse `127.0.0.1` vue depuis le serveur, c'est-à-dire à son serveur web. Le tunnel reste actif tant que la session SSH est ouverte.

![Figure 23 : ouverture du tunnel SSH depuis le client Windows](captures/29_tunnel_ssh_L_windows.png)

*Figure 23 : ouverture du tunnel SSH depuis le client Windows*

![Figure 24 : page du serveur web obtenue sur http://localhost:1024 depuis le client](captures/30_navigateur_localhost_1024.webp)

*Figure 24 : page du serveur web obtenue sur http://localhost:1024 depuis le client*

Dans le navigateur du client, l'adresse `http://localhost:1024` affiche la page « Apache2 Default Page — It works! » du **serveur**. La requête est passée par le port 1024 du client, puis par le tunnel chiffré jusqu'au serveur, qui l'a remise à Apache sur son port 80 : le tunnel fonctionne.

## Conclusion

Ce TP nous a permis de mettre en place un serveur SSH et de nous y connecter depuis un client Windows, en vérifiant l'identité du serveur grâce à son empreinte. Nous avons ensuite configuré une authentification par clés, qui permet de se connecter sans mot de passe une fois la clé publique placée dans le fichier authorized_keys. Enfin, le tunnel SSH nous a permis d'accéder au serveur web à travers la seule connexion SSH, chiffrée.
