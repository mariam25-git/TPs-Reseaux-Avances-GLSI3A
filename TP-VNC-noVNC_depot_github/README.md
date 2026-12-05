<p align="center">
  <img src="images/logo_esp.png" alt="École Supérieure Polytechnique" width="300">
</p>

<h3 align="center">École Supérieure Polytechnique de Dakar</h3>

<p align="center">Département Génie Informatique</p>

<p align="center">Rapport de travaux pratiques : Services Réseaux Avancés</p>

<h1 align="center">TP : VNC et noVNC</h1>

<h3 align="center">Configuration et utilisation de VNC et noVNC</h3>

<p align="center"><em>serveur TigerVNC, connexion distante, tunnel SSH, accès par navigateur avec noVNC</em></p>

<p align="center">Réalisé par :<br><strong>Mariem Mato TOURAKI</strong></p>

<p align="center">Classe : <strong>L3 GLSI A</strong><br>Enseignant : Dr GUEYE</p>

<p align="center">Année universitaire 2026-2027<br>4 décembre 2026</p>

<p align="center"><a href="Rapport_TP_VNC_noVNC_Mariem_Mato_Touraki.pdf">Version PDF du rapport</a></p>

---


## Introduction

Objectif du TP : configurer un serveur VNC sur une machine Linux pour permettre une prise de contrôle à distance sécurisée, puis y accéder depuis un navigateur web avec noVNC. VNC (Virtual Network Computing) affiche le bureau d'une machine distante sur l'écran du client et transmet le clavier et la souris. noVNC fait la même chose dans un navigateur, sans logiciel à installer sur le client.

Le TP comporte trois parties pour VNC (installation du serveur, connexion depuis un client, tunnel SSH) puis une partie noVNC (installation, accès par navigateur, tunnel SSH, tests).


### Environnement de travail

- Le serveur est une machine virtuelle Ubuntu 24.04.3 LTS (maryam-VirtualBox) sous VirtualBox, à l'adresse 192.168.1.15. Elle fait tourner TigerVNC 1.13.1 avec le bureau XFCE 4.18. Le compte utilisé est maryam.
- Le client est le PC Windows sur lequel tourne la machine virtuelle, à l'adresse 192.168.1.14. Il sert à la connexion (TigerVNC Viewer, navigateur) et à la création des tunnels SSH avec PowerShell.
- Les deux machines sont sur le même réseau (192.168.1.0/24), la carte réseau de la machine virtuelle étant en accès par pont.
- La session VNC utilise l'affichage :2 (port 5902) à la place de :1 du sujet, car :1 était déjà occupé (voir 1.2).


## 1. Installation et configuration du serveur VNC


### 1.1 Mise à jour et installation de TigerVNC

La liste des paquets est actualisée, puis TigerVNC est installé. Le système indique que TigerVNC est déjà installé dans sa dernière version (1.13.1).

```
sudo apt update
sudo apt install tigervnc-standalone-server -y
```

![Figure 1 : Mise à jour de la liste des paquets et installation de TigerVNC](captures/01_maj_tigervnc.png)

*Figure 1 : Mise à jour de la liste des paquets et installation de TigerVNC*

La commande sudo apt upgrade complète n'a pas été menée à terme, car la connexion réseau était très lente (plus de 14 heures estimées). Elle n'est pas nécessaire pour la suite du TP.


### 1.2 Installation de XFCE et premier démarrage

```
sudo apt install xfce4 xfce4-goodies -y
vncserver :1
```

![Figure 2 : XFCE est déjà installé ; vncserver :1 répond que l'affichage :1 est déjà utilisé](captures/02_xfce_display1.png)

*Figure 2 : XFCE est déjà installé ; vncserver :1 répond que l'affichage :1 est déjà utilisé*

L'affichage :1 est déjà occupé par la session graphique de la machine virtuelle (la machine du sujet n'avait pas d'interface graphique). Le numéro d'affichage n'est qu'une étiquette : l'affichage :2 est donc utilisé à la place, ce qui donne le port 5902 au lieu de 5901. Le reste du TP est identique.


### 1.3 Fichier de démarrage xstartup

Le fichier ~/.vnc/xstartup est écrit avec les lignes du sujet, puis rendu exécutable. L'adresse IP du serveur est relevée avec ip a : 192.168.1.15.

```
cat > ~/.vnc/xstartup << 'EOF'
#!/bin/bash
xrdb $HOME/.Xresources
startxfce4 &
EOF
cat ~/.vnc/xstartup
chmod +x ~/.vnc/xstartup
ip a
```

![Figure 3 : Contenu de xstartup, droits d'exécution et adresse IP du serveur (192.168.1.15)](captures/03_xstartup_ipa.png)

*Figure 3 : Contenu de xstartup, droits d'exécution et adresse IP du serveur (192.168.1.15)*

Lors de la première connexion, l'écran restait noir. Le fichier a donc été adapté pour ne pas hériter de la session GNOME déjà ouverte. Contenu final utilisé :

```
#!/bin/bash
unset SESSION_MANAGER
unset DBUS_SESSION_BUS_ADDRESS
xrdb $HOME/.Xresources
exec dbus-launch --exit-with-session startxfce4
```


### 1.4 Démarrage de la session VNC

```
vncserver :2
ss -tlnp | grep 5902
```

![Figure 4 : Session VNC démarrée sur l'affichage :2 (port 5902), à l'écoute sur 127.0.0.1 seulement](captures/04_vncserver_2.png)

*Figure 4 : Session VNC démarrée sur l'affichage :2 (port 5902), à l'écoute sur 127.0.0.1 seulement*

Le serveur n'écoutait d'abord que sur 127.0.0.1 : un client distant ne pouvait pas s'y connecter. La session est relancée avec l'option -localhost no :

```
vncserver -kill :2
vncserver :2 -localhost no
ss -tlnp | grep 5902
```

![Figure 5 : Session relancée avec -localhost no : le port 5902 écoute sur 0.0.0.0 (capture prise après le redémarrage de la machine)](captures/05_vnc_localhost_no.png)

*Figure 5 : Session relancée avec -localhost no : le port 5902 écoute sur 0.0.0.0 (capture prise après le redémarrage de la machine)*


## 2. Connexion depuis une machine cliente

RealVNC Viewer n'a pas pu être installé correctement (fichier hex_window_manager_plugin.dll corrompu). TigerVNC Viewer, client cité dans le sujet, a été utilisé à la place. L'adresse saisie est celle du serveur suivie du numéro d'affichage :

```
192.168.1.15:2
```

![Figure 6 : Bureau XFCE du serveur affiché dans TigerVNC Viewer (maryam-VirtualBox:2)](captures/06_bureau_xfce.png)

*Figure 6 : Bureau XFCE du serveur affiché dans TigerVNC Viewer (maryam-VirtualBox:2)*

Test des interactions : ouverture d'un terminal dans le bureau distant et de la commande ip a.

![Figure 7 : Terminal ouvert dans le bureau distant : ip a donne la même adresse 192.168.1.15](captures/07_terminal_ipa.png)

*Figure 7 : Terminal ouvert dans le bureau distant : ip a donne la même adresse 192.168.1.15*

Test des interactions : ouverture du gestionnaire de fichiers Thunar.

![Figure 8 : Gestionnaire de fichiers Thunar ouvert dans la session VNC](captures/08_thunar_vnc.png)

*Figure 8 : Gestionnaire de fichiers Thunar ouvert dans la session VNC*


## 3. Sécurisation de la connexion avec un tunnel SSH

Le tunnel est créé depuis le client Windows. Le port 5902 du client est redirigé vers le port 5902 du serveur à travers SSH :

```
ssh -L 5902:localhost:5902 maryam@192.168.1.15
```

![Figure 9 : Tunnel SSH ouvert depuis PowerShell : connexion acceptée sur Ubuntu 24.04.3 LTS](captures/09_tunnel_5902.png)

*Figure 9 : Tunnel SSH ouvert depuis PowerShell : connexion acceptée sur Ubuntu 24.04.3 LTS*

Dans TigerVNC Viewer, la connexion se fait ensuite sur localhost:5902 à la place de l'adresse IP du serveur :

```
localhost:5902
```


### 3.1 Vérification du chiffrement

Les journaux SSH du serveur sont consultés :

```
sudo tail -n 20 /var/log/auth.log
```

![Figure 10 : Journal auth.log : la ligne « Accepted password for maryam from 192.168.1.14 ... ssh2 » montre que la connexion passe par SSH](captures/10_auth_log.png)

*Figure 10 : Journal auth.log : la ligne « Accepted password for maryam from 192.168.1.14 ... ssh2 » montre que la connexion passe par SSH*

Les lignes « connect_to localhost port 5902: failed » plus haut correspondent aux premiers essais, quand la session VNC n'était pas encore relancée.


## 4. TP noVNC : accès à distance par navigateur web


### 4.1 Installation de noVNC et de websockify

```
sudo apt install git python3-pip -y
cd /opt
sudo git clone https://github.com/novnc/noVNC.git
cd /opt/noVNC
ls
```

L'installation de git a d'abord échoué avec des erreurs 404 (liste de paquets périmée). La commande sudo apt update a corrigé le problème.

![Figure 11 : Installation de git (version 2.43.0) et clonage du dépôt noVNC dans /opt](captures/11_git_clone.png)

*Figure 11 : Installation de git (version 2.43.0) et clonage du dépôt noVNC dans /opt*

![Figure 12 : Contenu du dossier /opt/noVNC (vnc.html, utils, core, ...)](captures/12_git_ls.png)

*Figure 12 : Contenu du dossier /opt/noVNC (vnc.html, utils, core, ...)*

Installation de websockify. La commande du sujet est refusée sur Ubuntu 24.04 (environnement Python géré par le système) :

```
sudo pip3 install websockify
```

![Figure 13 : Erreur externally-managed-environment avec pip3](captures/13_pip_erreur.png)

*Figure 13 : Erreur externally-managed-environment avec pip3*

Websockify est donc installé avec apt :

```
sudo apt install websockify -y
which websockify
```


### 4.2 Session VNC et lancement de noVNC

```
vncserver -kill :2
vncserver :2 -localhost no
cd /opt/noVNC
./utils/novnc_proxy --vnc localhost:5902
```

![Figure 14 : websockify est trouvé dans /usr/bin/websockify : noVNC écoute sur le port 6080 et redirige vers localhost:5902](captures/14_novnc_proxy.png)

*Figure 14 : websockify est trouvé dans /usr/bin/websockify : noVNC écoute sur le port 6080 et redirige vers localhost:5902*


### 4.3 Accès par le navigateur

L'accès direct par http://192.168.1.15:6080/vnc.html a donné un délai dépassé (ERR_CONNECTION_TIMED_OUT). À ce moment, la machine virtuelle n'était pas joignable sur le réseau. L'accès par le tunnel SSH de l'Étape 5 a ensuite fonctionné.

![Figure 15 : Accès direct impossible : ERR_CONNECTION_TIMED_OUT](captures/15_timeout_direct.png)

*Figure 15 : Accès direct impossible : ERR_CONNECTION_TIMED_OUT*


### 4.4 Sécurisation avec un tunnel SSH (Étape 5 du sujet)

Un tunnel SSH est créé depuis le PowerShell de Windows, puis noVNC est ouvert sur localhost :

```
ssh -L 6080:localhost:6080 maryam@192.168.1.15
```

```
http://localhost:6080/vnc.html
```

![Figure 16 : Page d'accueil de noVNC (localhost:6080/vnc.html), bouton Connecter](captures/16_novnc_connecter.png)

*Figure 16 : Page d'accueil de noVNC (localhost:6080/vnc.html), bouton Connecter*

![Figure 17 : Bureau XFCE affiché dans le navigateur grâce à noVNC (accès par le tunnel SSH)](captures/17_novnc_bureau.png)

*Figure 17 : Bureau XFCE affiché dans le navigateur grâce à noVNC (accès par le tunnel SSH)*


### 4.5 Tests (Étape 6)

Ouverture d'un dossier du serveur depuis le navigateur pour tester les fonctionnalités :

![Figure 18 : Dossier personnel de l'utilisateur ouvert dans le bureau noVNC](captures/18_novnc_dossier.png)

*Figure 18 : Dossier personnel de l'utilisateur ouvert dans le bureau noVNC*

Test de stabilité : la machine est redémarrée avec sudo reboot, puis la liste des sessions VNC est consultée.

```
sudo reboot
vncserver -list
ss -tlnp | grep -E "5902|6080"
```

![Figure 19 : Après le redémarrage : aucune session VNC et aucun port 5902 ou 6080 en écoute](captures/19_reboot_liste.png)

*Figure 19 : Après le redémarrage : aucune session VNC et aucun port 5902 ou 6080 en écoute*

Résultat : les services VNC et noVNC ne redémarrent pas automatiquement, car ils avaient été lancés à la main. Il faut relancer vncserver :2 -localhost no puis novnc_proxy. Pour un démarrage automatique, il faudrait créer des services systemd.


## 5. Problèmes rencontrés et solutions

| Problème | Cause | Solution |
| --- | --- | --- |
| vncserver :1 : « already running » | L'affichage :1 est pris par la session graphique de la VM | Utiliser l'affichage :2 (port 5902) |
| Le client ne peut pas se connecter | VNC n'écoutait que sur 127.0.0.1 | vncserver :2 -localhost no |
| RealVNC Viewer : erreur de DLL | Installation corrompue | Utiliser TigerVNC Viewer |
| Écran noir après connexion | XFCE se mélangeait avec la session GNOME | Ajouter unset SESSION_MANAGER, unset DBUS_SESSION_BUS_ADDRESS et dbus-launch dans xstartup |
| apt : erreurs 404 | Liste des paquets périmée | sudo apt update |
| pip3 : externally-managed-environment | Ubuntu 24.04 interdit pip en système | sudo apt install websockify |
| noVNC : délai dépassé | Machine virtuelle injoignable à ce moment-là | Rétablir la connexion, puis passer par le tunnel SSH et localhost:6080 |
| Port 6080 déjà utilisé | Un noVNC était déjà lancé | Utiliser l'instance existante ou l'arrêter avec pkill -f novnc_proxy |


## 6. Questions de réflexion


### Quelle est l'utilité de websockify dans l'architecture de noVNC ?

Un navigateur web ne peut pas ouvrir une connexion TCP brute vers un serveur VNC. Il sait seulement parler HTTP et WebSocket. Le serveur VNC, lui, parle le protocole RFB en TCP. Websockify fait la traduction entre WebSocket (côté navigateur) et TCP (côté serveur VNC). Dans le TP, novnc_proxy lance websockify, qui sert aussi les fichiers web de noVNC sur le port 6080 et redirige le trafic vers localhost:5902.


### Quelles sont les différences entre noVNC et les autres clients VNC standards ?

- Un client standard (RealVNC Viewer, TigerVNC Viewer) est un programme à installer sur le poste, qui se connecte directement au port TCP du serveur VNC (5902 ici). noVNC fonctionne dans le navigateur, sans rien installer sur le client.
- noVNC a besoin d'un intermédiaire sur le serveur (websockify) et d'un petit serveur web. Un client standard n'en a pas besoin.
- noVNC se connecte par une adresse web (http://...:6080/vnc.html) et fonctionne sur tout appareil qui a un navigateur. Un client standard dépend du système d'exploitation.


### Quels sont les avantages et inconvénients de noVNC par rapport à une application VNC native ?

Avantages :

- Aucune installation sur la machine cliente, un navigateur suffit.
- Multiplateforme : Windows, Linux, macOS, téléphone, tablette.
- Facile à mettre à disposition d'autres utilisateurs avec une simple adresse web.

Inconvénients :

- Une couche supplémentaire (websockify) à installer et à maintenir, avec un peu plus de latence.
- Sans certificat, noVNC n'est pas chiffré (« No SSL/TLS support » dans la capture de novnc_proxy) : il faut un tunnel SSH ou HTTPS pour sécuriser.
- Moins de fonctionnalités et de performances qu'un client natif (transfert de fichiers, raccourcis clavier, qualité d'affichage).
- Les services ne redémarrent pas seuls après un redémarrage, ce qui oblige à les relancer ou à créer des services systemd.


## Conclusion

Ce TP a permis de mettre en place un serveur VNC (TigerVNC avec XFCE) sur Ubuntu, de s'y connecter avec un client VNC, puis de sécuriser la connexion avec un tunnel SSH. Il a aussi permis de configurer noVNC pour accéder au bureau distant depuis un navigateur web. Plusieurs problèmes ont été rencontrés et résolus (affichage déjà utilisé, écoute locale seulement, écran noir, paquets introuvables, pip refusé, accès direct impossible). Les captures montrent chaque étape et le fonctionnement final.

