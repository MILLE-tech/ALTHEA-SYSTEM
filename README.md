# ALTHEA-SYSTEM - Lab Active Directory (fil rouge)

Lab de 3 machines virtuelles sous VMware Workstation, reproduit à l'identique à partir de scripts PowerShell :
domaine Active Directory, DNS, DHCP, utilisateurs et GPO. Tout est automatisé, rien n'est à configurer à la main
(sauf l'installation de Windows).

> **Mots de passe de TEST uniquement** (`Respons11`). Ne jamais réutiliser ce lab ni ces mots de passe en production.

## Architecture

| VM VMware | Nom Windows | Système | IP | Rôle | RAM / Disque |
|---|---|---|---|---|---|
| DC-01 | DC1 | Windows Server 2022 Standard (Desktop Experience) | 192.168.10.10 | Contrôleur de domaine, DNS, DHCP, serveur de fichiers | 2 Go / 60 Go |
| DC-02 | DC2 | Windows Server 2022 Standard (Desktop Experience) | 192.168.10.20 | Serveur autonome (hors domaine, pas de DNS) | 2 Go / 60 Go |
| CLIENT | CLIENT | Windows 11 | 192.168.10.100 (DHCP) | Poste utilisateur, joint au domaine | 4 Go / 80 Go |

- Réseau : `192.168.10.0/24`, VMware **VMnet2** (Host-only), **sans** DHCP VMware, sans passerelle.
- Domaine : `corp.althea.test` (NetBIOS `ALTHEA`), niveau fonctionnel Windows Server 2016.
- DHCP : étendue « Paris Post » `192.168.10.100` à `.199`, exclusion `.150` à `.159`, options DNS `192.168.10.10` et domaine `corp.althea.test`.
- DNS : zone inverse `10.168.192.in-addr.arpa` avec l'enregistrement PTR de DC1.
- OU : `Althea` > `Admins`, `Serveurs`, `Paris`, `Geneve` ; chaque site contient `Groupes`, `Ordinateurs`, `Utilisateurs` (sous-OU Direction, RH, Finance, Commercial, IT).

## Contenu du dépôt

```
vms/   scripts à lancer sur le PC hôte puis sur les serveurs (VM, réseau, AD, DHCP, OU)
gpo/   scripts à lancer sur DC1 (utilisateurs, partages, GPO) + script de jonction du poste
```

Les ISO Windows, les disques virtuels et les fichiers `.vmx` ne sont **pas** dans le dépôt (trop lourds) :
les scripts recréent tout.

## Récupérer les VM déjà prêtes (option rapide)

Les 3 machines installées et configurées sont trop lourdes pour GitHub (plusieurs dizaines de Go).
Elles se récupèrent par copie réseau ou clé USB auprès d'Arsène.

1. Copier les dossiers `DC-01`, `DC-02` et `CLIENT` dans `Documents\Virtual Machines\Althea`.
2. Configurer **VMnet2** dans VMware (voir Prérequis).
3. Ouvrir chaque `.vmx` ; si VMware demande si la VM a été déplacée ou copiée, répondre **« I copied it »**.
4. Démarrer DC-01 en premier, puis CLIENT (connexion : `ALTHEA\Administrateur` / `Respons11`, ou `ALTHEA\rh.paris` / `Respons11`).

Sinon, suivre l'installation pas à pas ci-dessous pour tout recréer depuis zéro.

## Prérequis

- VMware Workstation 17 (ou plus récent), 8 Go de RAM libres au minimum pour lancer DC-01 + CLIENT (6 Go pour DC-01 + DC-02 + 2 Go d'hôte, au plus).
- ISO Windows Server 2022 et Windows 11 (versions d'évaluation Microsoft).
- Dans VMware : *Edit > Virtual Network Editor* : **VMnet2** en Host-only, sous-réseau `192.168.10.0`, masque `255.255.255.0`, **DHCP VMware désactivé**.

## Installation pas à pas

### 1. Créer les VM (sur le PC hôte, PowerShell en administrateur)

```powershell
cd vms
powershell -ExecutionPolicy Bypass -File .\00-Creer-VMs.ps1 -IsoServer "C:\iso\WS2022.iso" -IsoClient "C:\iso\Win11.iso"
```

Puis dans VMware : *Fichier > Ouvrir* les trois `.vmx` (dossier `Documents\Virtual Machines\Althea`).

### 2. Installer Windows dans chaque VM

- DC-01 et DC-02 : Windows Server 2022 Standard **avec Desktop Experience**, mot de passe Administrateur `Respons11`.
- CLIENT : Windows 11, compte local `admin` / `Respons11` (OOBE : « Je n'ai pas Internet », ou `Maj+F10` puis `OOBE\BYPASSNRO`).
- VMware Tools : non embarquées dans les versions récentes de Workstation. Brancher temporairement la VM en NAT, télécharger l'exécutable x64
  sur `https://packages.vmware.com/tools/releases/latest/windows/x64/`, l'installer, puis remettre la carte sur VMnet2.

### 3. DC-01 : réseau, Active Directory, DHCP et OU

Copier le dépôt dans `C:\althea` sur DC-01, puis (PowerShell administrateur) :

```powershell
Get-ChildItem C:\althea\vms, C:\althea\gpo | Unblock-File
cd C:\althea\vms
powershell -ExecutionPolicy Bypass -File .\01-Reseau-Serveur.ps1 -Nom DC1 -IP 192.168.10.10      # redémarre
powershell -ExecutionPolicy Bypass -File .\02-DC1-Active-Directory.ps1                            # redémarre
powershell -ExecutionPolicy Bypass -File .\03-DC1-Services-et-OU.ps1
```

Après le 2e redémarrage, se connecter avec `ALTHEA\Administrateur`.

### 4. DC-02 : réseau uniquement

```powershell
powershell -ExecutionPolicy Bypass -File .\01-Reseau-Serveur.ps1 -Nom DC2 -IP 192.168.10.20
```

### 5. DC-01 : utilisateurs, partages et GPO

```powershell
cd C:\althea\gpo
powershell -ExecutionPolicy Bypass -File .\Lancer-Tout.ps1
```

Les scripts sont relançables sans risque : ce qui existe déjà n'est pas recréé.

### 6. CLIENT : rejoindre le domaine

DC-01 doit être allumé. Sur CLIENT (PowerShell administrateur), copier `gpo\Joindre-Poste-CLIENT.ps1` puis :

```powershell
powershell -ExecutionPolicy Bypass -File .\Joindre-Poste-CLIENT.ps1
```

1er lancement : le poste est renommé en `CLIENT` puis redémarre. Relancer le script : il demande
`ALTHEA\Administrateur` / `Respons11`, joint le domaine et redémarre.
(Le compte `CLIENT` est préparé dans `OU=Ordinateurs,OU=Paris` : le PC doit porter ce nom **avant** la jonction.)

## Ce qui est en place

### Groupes et utilisateurs

- Groupes globaux `GG_Direction`, `GG_RH`, `GG_Finance`, `GG_Commercial`, `GG_IT`.
- 10 comptes `<service>.<site>` (ex. `rh.paris`, `it.geneve`), mot de passe provisoire `Respons11`, changement obligatoire à la 1re connexion.

### Lecteurs réseau (partages sur DC1, `C:\Partages`)

| Lecteur | Partage | Qui y accède |
|---|---|---|
| Z: | Commun | Tous les services |
| Y: | Direction | Direction |
| X: | RH | RH + Direction |
| W: | Finance | Finance + Direction |

### GPO

| GPO | Cible | Effet |
|---|---|---|
| ALTHEA - Fond ecran | Utilisateurs | Fond d'écran Althea imposé, non modifiable |
| ALTHEA - Lecteurs reseau | Utilisateurs | Lecteurs Z: Y: X: W: selon le groupe |
| ALTHEA - Verrouillage | Ordinateurs | Verrouillage de session après 5 minutes |
| ALTHEA - Panneau de configuration | Utilisateurs (sauf IT) | Panneau de configuration et Paramètres bloqués |
| ALTHEA - Ecran de verrouillage | Ordinateurs | Image Althea sur l'écran de verrouillage |
| Politique de mot de passe (domaine) | Domaine | 8 caractères min., complexité, expiration 90 jours, historique 5, blocage 15 min après 5 échecs |

La politique de mot de passe est réglée à 8 caractères pour le lab. Pour la production, passer `$LongueurMin` à `12` dans `gpo/05-Mot-de-passe.ps1`.

## Vérifier que tout fonctionne

Sur CLIENT, se connecter avec `ALTHEA\rh.paris` (nouveau mot de passe à choisir, ex. `Respons12`) :

- le fond Althea est affiché, les lecteurs Z: et X: sont présents ;
- `control` est refusé (avec `ALTHEA\it.paris`, il s'ouvre) ;
- `Win+L` affiche l'image Althea ; après 5 minutes d'inactivité, la session se verrouille.

En cas de doute : `gpupdate /force`, déconnexion/reconnexion, `gpresult /r`.

## Problèmes rencontrés et solutions

| Symptôme | Cause | Solution |
|---|---|---|
| « No PCIe slot available for Ethernet0 » au démarrage de la VM | `.vmx` incomplet (ponts PCIe) | Utiliser le `00-Creer-VMs.ps1` à jour, supprimer les anciennes VM et relancer |
| « Could not find component on update server » | VMware Tools absentes du Workstation récent | Voir l'étape 2 (téléchargement en NAT) |
| Le poste rejoint le domaine sous un nom `DESKTOP-xxxx` | Le compte `CLIENT` existe déjà | Renommer en `CLIENT` **avant** la jonction (le script le fait) |
| Bandes noires autour du fond d'écran | Résolution de la VM sans VMware Tools | Installer les Tools, ou afficher en 1920x1080 |

## Limites

- Aucun mot de passe n'est sécurisé : ce lab sert à des tests.
- DC-02 n'est pas un contrôleur de domaine (comme dans l'infra de l'équipe).
- Les scripts ont été validés sur un AD simulé puis testés à la main sur ce lab.
