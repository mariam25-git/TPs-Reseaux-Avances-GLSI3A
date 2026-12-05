<div align="center">

### École Supérieure Polytechnique de Dakar

Département Génie Informatique

Rapport de travaux pratiques — Services Réseaux Avancés

# TP — Protocole RDP

### Bureau à distance (Remote Desktop Protocol)

*activation du Bureau à distance, clients Windows, Linux et mobile, serveur RDP de VirtualBox*

Réalisé par :  
**Mariem Mato TOURAKI**

Classe : **L3 GLSI A**  
Enseignant : *à compléter*

Année universitaire 2026-2027

[Version PDF du rapport](Rapport_TP_RDP_TOURAKI.pdf)

</div>

---

## Introduction

**Objectif du TP** : configurer et utiliser le protocole RDP (*Remote Desktop Protocol*) pour accéder à distance à un ordinateur Windows. RDP affiche le bureau d'une machine distante sur l'écran du client et transmet le clavier et la souris. Il utilise le **port TCP 3389**, avec authentification et chiffrement.

Le TP comporte quatre parties : l'activation du Bureau à distance sur le serveur Windows, la connexion depuis un client Windows, la connexion depuis un client Linux (Remmina), puis l'activation du serveur RDP de VirtualBox pour accéder à une machine virtuelle.

### Environnement de travail

- **Serveur RDP** : PC Windows 11 Professionnel (version 26H2), nom du PC **Maryam**, adresse **192.168.1.14** sur le Wi-Fi. Le compte utilisé est `hp 840 g6`.
- **Client Linux** : machine virtuelle **Ubuntu_maryam** (Ubuntu 24.04) sous VirtualBox 7.2.4, sur le même PC. Sa carte réseau est en accès par pont, à l'adresse **192.168.1.13**.
- **Client mobile** : un iPhone avec l'application *Windows App* de Microsoft, connecté au même Wi-Fi.
- **Réseau** : 192.168.1.0/24.
- **Clients utilisés** : le client Windows (`mstsc`) se connecte à la machine virtuelle (partie 4), et l'iPhone sert de client pour le serveur Windows (3.6).

## 1. Activer le Bureau à distance sur le serveur Windows

### 1.1 Vérification de la version de Windows

Dans *Paramètres > Système > À propos de*, l'édition est **Windows 11 Professionnel** (version 26H2, build 26300.9974). L'édition Home ne peut pas servir de serveur RDP ; l'édition Professionnel convient.

![Figure 1 : informations sur Windows](captures/01_infos_windows_edition.png)

*Figure 1 : informations sur Windows : édition Windows 11 Professionnel*

### 1.2 Activation du Bureau à distance

Dans *Paramètres > Système > Bureau à distance*, l'option est mise sur **Activé**. Le nom du PC affiché est Maryam. L'adresse IP est relevée avec `ipconfig` (carte Wi-Fi) : **192.168.1.14**.

### 1.3 Utilisateurs autorisés

Par défaut, seuls les administrateurs peuvent se connecter en RDP. Pour autoriser un autre compte, on utilise *Utilisateurs du Bureau à distance > Ajouter* (figure 2).

Le nom du PC (Maryam) n'est pas un nom de compte : Windows ne l'a pas trouvé lorsqu'il a été saisi comme utilisateur. Le nom exact du compte a été obtenu avec la commande `whoami`, qui donne `maryam\hp 840 g6`. C'est le compte `hp 840 g6` qui sert aux connexions. Il est protégé par un mot de passe, obligatoire pour une connexion RDP.

![Figure 2 : sélection des utilisateurs du Bureau à distance](captures/02_utilisateurs_bureau_distance.png)

*Figure 2 : fenêtre de sélection des utilisateurs du Bureau à distance (emplacement : MARYAM)*

### 1.4 Pare-feu et profil réseau

Dans les applications autorisées par le Pare-feu Windows, la règle *Bureau à distance* est cochée pour le réseau **Privé** et décochée pour le réseau **Public**.

![Figure 3 : pare-feu Windows](captures/03_pare_feu_bureau_distance.png)

*Figure 3 : pare-feu Windows : Bureau à distance autorisé en réseau Privé*

Le profil du Wi-Fi a ensuite été vérifié en PowerShell. Il était en **Public**, et les règles Bureau à distance ne sont actives qu'en *Domain* et *Private*. Le service écoute bien sur le port 3389 (LISTENING), mais le pare-feu bloquait les connexions venant du réseau.

![Figure 4 : profil réseau Public et port 3389 en écoute](captures/04_profil_reseau_public_port_3389.png)

*Figure 4 : profil réseau Public, port 3389 en écoute, règles actives seulement en Domain et Private*

Le profil est passé en Privé avec la commande suivante (l'index 5 est celui de la carte Wi-Fi). Après cela, le port 3389 répond depuis la machine virtuelle (voir 3.3).

```powershell
Set-NetConnectionProfile -InterfaceIndex 5 -NetworkCategory Private
```

## 2. Connexion depuis un client Windows

### 2.1 Utilisation du client mstsc vers la machine virtuelle

Le client Windows a été utilisé pour se connecter au serveur RDP de la machine virtuelle (partie 4). Dans *Connexion Bureau à distance*, le champ Ordinateur contient `127.0.0.1:3390` (client et serveur sont sur le même PC). Les options de connexion n'ont pas été modifiées, les valeurs par défaut ont été gardées.

![Figure 5 : Connexion Bureau à distance (mstsc)](captures/05_mstsc_127_0_0_1_3390.png)

*Figure 5 : Connexion Bureau à distance (mstsc) : ordinateur 127.0.0.1:3390*

Au premier lancement, Windows affiche un avertissement de certificat : le nom demandé (127.0.0.1) ne correspond pas au nom du certificat (Ubuntu_maryam), et le certificat n'est pas signé par une autorité de confiance. Il s'agit d'un certificat **auto-signé** de la machine virtuelle ; la connexion a été acceptée, car c'est une machine connue sur un réseau local de test.

![Figure 6 : avertissement de certificat](captures/06_avertissement_certificat_mstsc.png)

*Figure 6 : avertissement de certificat de mstsc*

## 3. Connexion depuis un client Linux

### 3.1 Installation de Remmina

Remmina et son plugin RDP sont installés dans la machine virtuelle Ubuntu.

### 3.2 Réseau de la machine virtuelle

La carte réseau de la machine virtuelle est en **accès par pont** (*Configuration > Réseau > Adapter 1*). Elle reçoit ainsi une adresse sur le même réseau que Maryam. La commande `ip a` donne `192.168.1.13/24` sur l'interface `enp0s3`.

![Figure 8 : ip a dans la machine virtuelle](captures/08_ip_a_machine_virtuelle.png)

*Figure 8 : `ip a` dans la machine virtuelle : 192.168.1.13/24*

### 3.3 Test du serveur depuis Ubuntu

Le `ping` vers 192.168.1.14 ne reçoit aucune réponse : le pare-feu Windows bloque le ping (ICMP) par défaut, ce qui est normal. Ce qui compte est le port RDP, testé avec `nc`.

```bash
nc -zv 192.168.1.14 3389
```

Avant le passage du Wi-Fi en profil Privé, `nc` donnait « timed out ». Après le passage en Privé (1.4), le port 3389 répond.

### 3.4 Configuration de la connexion dans Remmina

Dans Remmina, une nouvelle connexion est créée avec le protocole **RDP**, le serveur `192.168.1.14` et l'utilisateur `hp 840 g6` (le mot de passe est celui de la session Windows). Les autres options sont laissées par défaut. La connexion est enregistrée et apparaît dans la liste.

![Figure 9 : profil de connexion Remmina](captures/09_profil_remmina.png)

*Figure 9 : profil de connexion Remmina : RDP, serveur 192.168.1.14, utilisateur hp 840 g6*

![Figure 10 : connexion enregistrée dans Remmina](captures/10_connexion_remmina_enregistree.png)

*Figure 10 : connexion enregistrée dans Remmina (serveur 192.168.1.14, protocole RDP)*

### 3.5 Connexion et verrouillage de la session

Quand Remmina se connecte, l'écran de Maryam se verrouille : Windows donne la session du compte `hp 840 g6` au client distant. Comme la fenêtre Remmina se trouve elle-même sur le bureau de Maryam, elle est cachée par l'écran verrouillé. En déverrouillant Maryam avec le mot de passe, on reprend la session et on coupe la connexion distante.

Avec un seul PC, il n'a donc pas été possible de capturer le bureau Windows dans la fenêtre Remmina. Le verrouillage montre que le serveur accepte la connexion. Pour voir le bureau distant, un second appareil est nécessaire : l'iPhone a été utilisé (3.6).

### 3.6 Test depuis un iPhone (Windows App)

L'application *Windows App* est installée sur l'iPhone, puis le PC 192.168.1.14 est ajouté. L'identifiant saisi à la connexion est `maryam\hp 840 g6` avec le mot de passe de la session.

<img src="captures/11_windows_app_pc_enregistre.png" alt="Figure 11 : Windows App, PC enregistré" width="300">

*Figure 11 : Windows App : PC 192.168.1.14 enregistré*

La première tentative a échoué avec l'erreur **0x104** (« the PC can't be found »). L'iPhone était d'abord sur les données mobiles (4G), et l'application n'avait pas l'autorisation d'accéder au réseau local. La solution : connecter l'iPhone au même Wi-Fi que Maryam, puis activer Windows App dans *Réglages > Confidentialité et sécurité > Réseau local*.

<img src="captures/13_erreur_0x104_windows_app.png" alt="Figure 13 : erreur 0x104" width="300">

*Figure 13 : erreur 0x104 de Windows App : accès au réseau local nécessaire*

Après ces réglages, la connexion fonctionne : le bureau de Maryam s'affiche sur l'iPhone (barre des tâches Windows et fenêtre VirtualBox). Pendant la connexion, l'écran du PC reste verrouillé.

<img src="captures/14_bureau_maryam_sur_iphone.png" alt="Figure 14 : bureau de Maryam sur l'iPhone" width="300">

*Figure 14 : bureau de Maryam affiché sur l'iPhone par RDP*

## 4. Activation du serveur RDP sous VirtualBox

### 4.1 Extension Pack

Le serveur RDP de VirtualBox demande l'**Extension Pack**, de la même version que VirtualBox (7.2.4). Il a été téléchargé sur le site officiel de VirtualBox et installé en double-cliquant sur le fichier `.vbox-extpack`. Il apparaît actif dans le gestionnaire.

![Figure 15 : Extension Pack installé](captures/15_extension_pack_virtualbox.png)

*Figure 15 : Extension Pack Oracle VirtualBox 7.2.4 installé et actif*

### 4.2 Configuration de la machine virtuelle

Dans *Configuration > Affichage > Bureau à distance* (machine éteinte), le serveur est activé avec les réglages suivants :

- **Port du serveur : 3390**. Le port 3389 n'est pas utilisé, car il est déjà pris par le service Bureau à distance de Windows.
- **Méthode de sécurité** : TLS.
- **Méthode d'authentification** : Aucune (Null). Ce réglage n'est valable que pour le TP, sur un réseau local (voir 6).

![Figure 16 : configuration du serveur RDP de la VM](captures/16_config_rdp_virtualbox.png)

*Figure 16 : configuration du serveur RDP de la machine virtuelle : port 3390, authentification Aucune*

### 4.3 Connexion avec le client Windows

La machine virtuelle est démarrée, puis `mstsc` se connecte à `127.0.0.1:3390` (figures 5 et 6). Le bureau Ubuntu s'affiche dans la fenêtre RDP, dont la barre porte l'adresse 127.0.0.1. La commande `ip a`, lancée dans le terminal Ubuntu, donne 192.168.1.13 : on est bien dans la machine virtuelle. Depuis un autre PC du réseau, l'adresse à saisir serait celle de la machine physique, suivie du port (`192.168.1.14:3390`).

![Figure 17 : bureau Ubuntu dans la fenêtre RDP](captures/17_bureau_ubuntu_rdp.png)

*Figure 17 : bureau Ubuntu dans la fenêtre RDP (127.0.0.1) et résultat de `ip a`*

## 5. Problèmes rencontrés et solutions

| Problème | Cause | Solution |
|---|---|---|
| Le ping vers 192.168.1.14 ne répond pas | Le pare-feu Windows bloque le ping (ICMP) | Tester le port RDP avec `nc -zv 192.168.1.14 3389` |
| Le port 3389 de Maryam est injoignable (`nc` : timed out) | Wi-Fi en profil Public : les règles RDP ne sont actives qu'en Privé et Domain | `Set-NetConnectionProfile -InterfaceIndex 5 -NetworkCategory Private` |
| Windows ne trouve pas l'utilisateur « maryam » | Maryam est le nom du PC, pas celui du compte | `whoami` : le compte est `hp 840 g6` |
| L'écran de Maryam se verrouille à la connexion Remmina | Une seule session par compte : le client distant prend la session | Ne pas déverrouiller ; utiliser un second appareil (iPhone) pour voir le bureau |
| Windows App : erreur 0x104 | iPhone sur 4G et accès au réseau local non autorisé | Même Wi-Fi que Maryam, puis *Réglages > Confidentialité et sécurité > Réseau local* |
| Serveur RDP de VirtualBox inutilisable | Extension Pack absent | Installer l'Extension Pack 7.2.4 (même version que VirtualBox) |
| Port 3389 déjà utilisé | Occupé par le service Bureau à distance de Windows | Port 3390 pour le serveur RDP de VirtualBox |
| Avertissement de certificat dans mstsc | Certificat auto-signé, nom 127.0.0.1 ≠ Ubuntu_maryam | Accepter (machine connue, réseau local de test) |

## 6. Sécurité et remise en état

Le Bureau à distance donne le contrôle complet du PC. Quelques précautions pour ce TP :

- Le serveur RDP de la machine virtuelle n'a **aucune authentification** (Null). Il ne doit rester activé que pour le TP : après les tests, la case « Activer le serveur » est à décocher.
- Le profil réseau Privé rend le PC visible aux autres appareils du Wi-Fi. Après le TP, le Wi-Fi est à remettre en Public.
- Le Bureau à distance de Windows est à désactiver (*Paramètres > Système > Bureau à distance*) quand il n'est plus utile.
- Le PC enregistré dans Windows App sur l'iPhone est à supprimer, pour ne pas garder l'accès sur le téléphone.
- Le compte utilisé doit avoir un mot de passe solide. La connexion ne doit pas se faire depuis un Wi-Fi public.

## Conclusion

Ce TP a permis d'activer le Bureau à distance sur un PC Windows 11 Professionnel, de configurer l'accès (compte autorisé, pare-feu, profil réseau) et de tester la connexion RDP avec un client mobile (iPhone). Le client Linux (Remmina) a été configuré et le serveur accepte sa connexion, mais l'écran verrouillé n'a pas permis de capturer le bureau distant avec un seul PC. Le client Windows `mstsc` et le serveur RDP de VirtualBox (port 3390, Extension Pack) ont permis d'afficher le bureau d'une machine virtuelle Ubuntu. Plusieurs problèmes ont été résolus (profil réseau Public, nom de compte, erreur 0x104, port 3389 déjà occupé).
