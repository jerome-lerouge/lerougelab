---
title: "Remplacer une Livebox 5 par un UDM Pro avec un module GPON LEOX (Internet, IPv4)"
description: "Le guide complet, du matériel à l'accès Internet : achat et configuration du module GPON LEOX, réglages UniFi, bascule de la fibre et dépannage."
date: 2026-12-30 12:00:00 +0100
updated: 2026-12-31
bandeau: /images/bandeaux/remplacer-livebox5.webp
bandeau_alt: "Un UDM Pro relié par une fibre jaune à la fiole rouge de LerougeLab."
bandeau_cadrage: "100% 50%"
---

Ce guide décrit, du matériel jusqu'à l'accès Internet, le remplacement d'une Livebox 5 (Orange fibre, particulier) par un routeur UniFi Dream Machine Pro (UDM Pro) équipé d'un module fibre LEOX LXT-010S-H.

Il s'adresse à toute personne à l'aise avec un terminal sous Linux, macOS ou Windows (PowerShell). Aucune connaissance préalable du GPON n'est nécessaire.

**Résultat obtenu le 30 décembre 2026 :** module synchronisé avec Orange, adresse IPv4 publique sur l'UDM Pro et 530 Mb/s mesurés sur une offre à 600 Mb/s, sans la Livebox. La connexion a tenu après plusieurs redémarrages de l'UDM Pro et après 24 heures.

**Ce que ce guide ne couvre pas :** l'IPv6, la TV d'Orange et le téléphone fixe. La TV et le téléphone cessent de fonctionner avec cette seule configuration.

> **Comment lire les valeurs de ce guide.** « Constaté » signifie que cela a été vérifié sur cette installation. « Source » renvoie à une page listée [en fin de document](#sources), que je n'ai pas forcément testée. Il s'agit d'un seul retour d'expérience : votre ligne peut réagir autrement.

## Sommaire

1. [Comprendre le principe](#principe)
2. [Réunir le matériel](#materiel), avec le [budget](#budget)
3. [Préparer l'ordinateur et la coupure](#preparation)
4. [Relever les valeurs de la Livebox](#livebox)
5. [Accéder au module LEOX](#acces-leox)
6. [Configurer le module LEOX](#config-leox)
7. [Configurer la connexion Orange dans UniFi](#config-udm)
8. [Basculer la fibre et vérifier la synchronisation](#bascule)
9. [Mettre le module en production](#production)
10. [Vérifier la connexion](#verification)
11. [Dépanner](#depannage)
12. [Revenir à la Livebox](#retour)
13. [Annexe : le script `lire-livebox.sh`](#script)
14. [Sources et remerciements](#sources)

<a id="principe"></a>

## 1. Comprendre le principe

La Livebox 5 remplit deux rôles : elle termine la fibre (c'est l'**ONT**, le « modem fibre ») et elle route votre réseau.

```text
Avant : prise fibre ── Livebox 5 (ONT + routeur) ── votre réseau
Après : prise fibre ── module LEOX dans l'UDM Pro (routeur) ── votre réseau
```

Voici le montage final, avec tous les composants :

![Schéma du montage final : la prise murale est reliée au module LEOX dans le port 10 de l'UDM Pro, et le réseau local au port 1]({{ '/images/montage-production.svg' | relative_url }})

Pour qu'Orange accepte la nouvelle installation, deux conditions doivent être remplies, dans cet ordre :

1. **Le module LEOX se présente avec l'identité de votre Livebox** : numéro de série GPON, fabricant, versions matérielle et logicielle. Quand il est accepté, il passe à l'état **O5**.
2. **L'UDM Pro demande son adresse IP comme le ferait la Livebox** : VLAN 832, même adresse MAC et mêmes options DHCP. Il reçoit alors une adresse publique.

| Terme | Signification |
|---|---|
| GPON | Technologie de fibre partagée utilisée par la Livebox 5 |
| ONT ou ONU | Équipement qui termine la fibre chez vous (ici, le module LEOX) |
| OLT | Équipement d'Orange à l'autre bout de la fibre |
| OMCI | Langage de gestion entre l'OLT et l'ONT |
| SFP / SFP+ | Emplacement du routeur qui reçoit un module enfichable |
| CoS | Priorité donnée à certains paquets, ici ceux du DHCP |

<a id="materiel"></a>

## 2. Réunir le matériel

| Élément | Modèle utilisé | À vérifier |
|---|---|---|
| Box | Livebox 5 fabriquée par Arcadyan (`ARLT`) | L'ONT est intégré : la fibre entre directement dans la box |
| Module fibre | LEOX **LXT-010S-H**, classe B+ | GPON uniquement ; couleur de la prise optique |
| Routeur | UniFi Dream Machine Pro (UDM Pro) | UniFi Network 7.4.145 ou plus récent (source : guide Stoufiler). En service ici : UniFi OS 6.1.13 et Network 11.1.65 |
| Liaison fibre | Cordon SC/APC (vert) vers SC/UPC (bleu) de 2 m, ou cordon d'origine et adaptateur | Couleur de la prise du module, voir [2.3](#cordon) |
| Ordinateur | Avec un port Ethernet ou un adaptateur | Linux, macOS ou Windows |
| Câbles Ethernet | Deux | L'un pour l'ordinateur, l'autre entre la Livebox et l'UDM Pro |

### 2.1 Vérifier votre Livebox et votre ligne

Ouvrez `http://192.168.1.1`, connectez-vous, puis cherchez les informations système et l'onglet **ONT**.

- **L'onglet ONT existe et affiche un numéro de série :** l'ONT est intégré, ce guide s'applique.
- **Votre modem fibre est un boîtier séparé, comme avec une Livebox 4 :** ce guide ne s'applique pas tel quel.
- **Votre ligne est en XGS-PON** (possible avec une Livebox 7) **:** le LXT-010S-H ne convient pas.

### 2.2 Acheter le module LEOX

Le LXT-010S-H est fabriqué par LeoLabs, en Pologne. On le trouve chez des revendeurs polonais qui expédient en France, ou en écrivant au fabricant. Prix et stocks changent : comparez avant de commander.

**Le revendeur choisi ici : [xbest.pl](https://xbest.pl/en/).** J'y ai acheté le module en août 2026 ([page du LXT-010S-H](https://xbest.pl/en/sfp-gpon-stick-leox-lxt-010s-h-1-25-2-5g-sm-sc-apc-20km-tx1310-rx1490-ddm-class-b.html)), pour 99,50 € port et taxes compris. Je le recommande : le service a été excellent. C'est un avis personnel, sans lien commercial avec ce revendeur.

Avant de payer, vérifiez deux points :

- **La référence exacte.** Le LXT-010**S**-H est un module SFP à insérer dans le routeur. Le LXT-010**H-D**, souvent cité dans les forums, est un petit boîtier externe relié en Ethernet.
- **Le connecteur optique.** Le module existe avec une prise SC/APC (verte) ou SC/UPC (bleue). Demandez confirmation au vendeur, puis regardez la prise à la réception : c'est elle qui détermine le cordon.

<a id="cordon"></a>

### 2.3 Relier la prise murale au module

La prise murale est verte (SC/APC). Côté module, regardez la couleur de la prise avant d'acheter quoi que ce soit : LEOX vend le LXT-010S-H avec une prise bleue ou verte (source : guide Stoufiler).

**Si la prise du module est bleue (SC/UPC)**, deux solutions fonctionnent. Les deux ont été testées avec succès sur cette installation :

| | Option 1 : nouveau cordon | Option 2 : cordon d'origine et adaptateur |
|---|---|---|
| Principe | Un cordon vert (SC/APC) vers bleu (SC/UPC) remplace celui d'Orange | Le cordon fourni par Orange est conservé, avec un adaptateur au bout, côté module |
| Produit utilisé | Elfcam, jarretière simplex monomode SC-APC à SC-UPC, blanche, 2 m | eMagTech, adaptateur SC/UPC mâle vers SC/APC femelle, lot de 2 |
| Référence Amazon.fr (ASIN) | `B07WHZG9TF` | `B0FQ4SVZ91` |
| Prix payé en septembre 2026 | 7,59 € | 12,79 € |
| Usage ici | **En production** | Testé avec succès |

```text
Option 1 : prise murale (verte) ── cordon vert / bleu ── module LEOX
Option 2 : prise murale (verte) ── cordon Orange ── adaptateur ── module LEOX
```

- **L'option 1** évite une pièce intermédiaire et permet de choisir la longueur.
- **L'option 2** garde le cordon d'origine. L'adaptateur dépasse du module : prévoyez la place devant le routeur.

**Si la prise du module est verte (SC/APC)**, n'utilisez aucune de ces deux options : il faut un cordon vert / vert (SC/APC vers SC/APC).

> **À noter.** Sur cette installation, le module était annoncé en SC/APC par le vendeur, et la couleur de sa prise n'a pas pu être revérifiée depuis sa mise en production. Les deux options fonctionnent, mais fiez-vous à la couleur de votre propre prise.

> **Attention.** Un connecteur vert entre dans une prise bleue, et inversement, mais le signal passe mal ou pas du tout. Ne les mélangez pas.

### 2.4 Repérer les ports de l'UDM Pro

| Port | Type | Rôle par défaut | Usage dans ce guide |
|---|---|---|---|
| 1 à 8 | Ethernet | LAN | Port 1 : réseau habituel. Port 8 : ordinateur, pour configurer le module |
| 9 | Ethernet | WAN | Internet par la Livebox pendant la préparation |
| 10 | SFP+ | WAN | Module LEOX **en production** |
| 11 | SFP+ | LAN | Module LEOX **pendant sa configuration** |

**Débit maximal :** les ports SFP+ de l'UDM Pro fonctionnent à 1 ou 10 Gb/s, le module à 1 ou 2,5 Gb/s. Leur vitesse commune est donc 1 Gb/s. Si votre offre dépasse ce débit, vous n'en profiterez pas entièrement.

<a id="budget"></a>

### 2.5 Prévoir le budget

Prix publics en décembre 2026, toutes taxes comprises et **hors frais de port**, avec l'option 1 (nouveau cordon) :

| Élément | Où | Prix public |
|---|---|---|
| UDM Pro | [Boutique Ubiquiti Europe](https://eu.store.ui.com/eu/en/products/udm-pro) | 448,80 € |
| Module LEOX LXT-010S-H | [xbest.pl](https://xbest.pl/en/sfp-gpon-stick-leox-lxt-010s-h-1-25-2-5g-sm-sc-apc-20km-tx1310-rx1490-ddm-class-b.html) | 75,84 € |
| Cordon fibre Elfcam 2 m | Amazon.fr | 7,59 € (1) |
| **Total** | | **532,23 €** |

(1) Prix constaté en septembre 2026.

- **Avec l'option 2** (cordon d'origine et adaptateur à 12,79 € (1)), le total passe à **537,43 €**.
- **Si vous avez déjà un UDM Pro**, il reste **83,43 €** à prévoir avec l'option 1.
- **Ajoutez les frais de port**, surtout pour le module expédié de Pologne : en août 2026, il est revenu à 99,50 € livré en France.
- Le prix du module inclut la TVA polonaise (23 %). Les câbles Ethernet ne sont pas comptés, et les prix varient selon la date et le revendeur.

<a id="preparation"></a>

## 3. Préparer l'ordinateur et la coupure

### 3.1 Installer un client telnet

Le module se configure en telnet, un accès distant en ligne de commande.

| Système | Commande |
|---|---|
| Debian, Ubuntu | `sudo apt install telnet` |
| NixOS (constaté) | `nix-shell -p inetutils` |
| macOS, avec [Homebrew](https://brew.sh/) | `brew install telnet` |
| Windows, PowerShell **en administrateur** | `Enable-WindowsOptionalFeature -Online -FeatureName TelnetClient` |

### 3.2 Éviter le conflit d'adresses

L'UDM Pro et la Livebox utilisent tous deux `192.168.1.1` par défaut. Pour qu'ils cohabitent pendant la préparation, donnez un autre réseau à l'UDM Pro **avant** de le relier à la Livebox :

1. Branchez l'ordinateur sur le **port 1** de l'UDM Pro et ouvrez `https://192.168.1.1`. L'avertissement de certificat est normal.
2. Terminez la première installation si ce n'est pas fait.
3. Dans **Settings > Networks**, ouvrez le réseau par défaut et passez-le par exemple en `192.168.2.1/24`.
4. Débranchez puis rebranchez le câble de l'ordinateur, et ouvrez `https://192.168.2.1`.
5. Reliez un port Ethernet de la Livebox au **port 9** de l'UDM Pro : vous gardez Internet pendant la préparation.

Mettez ensuite l'UDM Pro à jour. La connexion fonctionne ici avec **UniFi OS 6.1.13** et **UniFi Network 11.1.65**. Les noms de menus peuvent varier légèrement avec une autre version.

### 3.3 Prévoir la coupure

Internet sera coupé entre les étapes 8 et 9. Avant de commencer :

- gardez ce guide accessible hors ligne ou sur un téléphone en 4G/5G ;
- téléchargez à l'avance les outils nécessaires ;
- prévenez les autres utilisateurs de la connexion ;
- relisez [comment revenir à la Livebox](#retour).

### 3.4 Protéger vos informations

> **Ne publiez jamais** votre option DHCP 90, votre numéro de série GPON, votre adresse MAC, votre adresse IP publique, ni votre mot de passe Livebox, y compris dans une capture d'écran postée sur un forum. L'option 90 sert à authentifier votre abonnement. Une sauvegarde UniFi la contient aussi.

Dans ce guide, les valeurs personnelles sont remplacées par des `X` ou par des exemples fictifs.

<a id="livebox"></a>

## 4. Relever les valeurs de la Livebox

Faites ces relevés pendant que la Livebox fonctionne encore avec la fibre, de préférence le jour de la bascule. Notez-les dans un fichier **privé**.

### 4.1 Identité GPON, pour le module

Dans l'interface de la Livebox, onglet **ONT** :

| Champ de la Livebox | Variable du module | Valeur sur cette installation |
|---|---|---|
| Serial Number | `GPON_SN` | `ARLTXXXXXXXX` (personnel) |
| Vendor ID | `PON_VENDOR_ID` | `ARLT` |
| Hardware Version | `HW_HWVER` | `ARLTARLBF121` |
| Software Version | `OMCI_SW_VER1` et `OMCI_SW_VER2` | `SAHEOFR060601` |

**Relevez vos propres valeurs.** Une Livebox 5 d'un autre fabricant ou avec un autre logiciel en affiche d'autres. Si la page montre deux versions logicielles, la première va dans `OMCI_SW_VER1` et la seconde dans `OMCI_SW_VER2` (source : GO-BOX).

> **Piège.** Le numéro de série GPON commence par les quatre lettres du Vendor ID. Ce n'est pas le numéro de série imprimé sur l'étiquette de la Livebox.

### 4.2 Paramètres DHCP, pour l'UDM Pro

Il faut l'adresse MAC, le VLAN et les options DHCP 60, 77 et 90. Un petit script Bash, `lire-livebox.sh`, les lit dans la Livebox **sans rien y modifier**. Il a été utilisé ici sous NixOS. Je ne l'ai pas testé sous macOS ni sous Windows.

Le script a besoin de `curl` et de `jq`. Installez-les pendant que vous avez encore Internet :

| Système | Commande |
|---|---|
| Debian, Ubuntu | `sudo apt install curl jq` |
| macOS, avec Homebrew | `brew install jq` (`curl` est déjà présent) |
| Windows | Voir plus bas |

Ensuite :

1. Téléchargez [`lire-livebox.sh`]({{ '/lire-livebox.sh' | relative_url }}), ou copiez le contenu de [l'annexe](#script) dans un fichier de ce nom.
2. Branchez l'ordinateur directement sur la Livebox.
3. Ouvrez un terminal dans le dossier du script et lancez-le :

```bash
bash lire-livebox.sh
```

Sous NixOS, cette commande fournit aussi `curl` et `jq` :

```bash
nix-shell -p curl jq --run "bash lire-livebox.sh"
```

Si la Livebox n'est pas en `192.168.1.1`, ajoutez son adresse : `bash lire-livebox.sh 192.168.1.254`.

**Sous Windows**, le script a besoin de Bash, fourni par WSL (le sous-système Linux de Windows). Installez-le à l'avance depuis PowerShell **en administrateur**, puis redémarrez si Windows le demande :

```powershell
wsl --install
```

Ouvrez ensuite Ubuntu depuis le menu Démarrer, et suivez les instructions pour Ubuntu. Vos fichiers Windows s'y trouvent dans `/mnt/c/Users/`.

**Résultat attendu**

Saisissez le mot de passe d'administration de la Livebox, pas celui du Wi-Fi. Rien ne s'affiche pendant la frappe, c'est normal. Vous obtenez :

```text
Modèle    : Livebox 5
MAC       : 00:00:5E:00:53:01
VLAN      : 832
Option 60 : sagem
Option 77 : FSVDSL_livebox.Internet.softathome.Livebox5
Option 90 : 00:00:00:00:00:00:00:00:00:00:00:1a:09:00:00:05:58:01:03:41:01:0d:XX:XX:XX:...
```

La MAC et la fin de l'option 90 sont ici fictives. Vérifiez que l'option 77 commence bien par `FSVDSL`, sans `2` ni `+` devant.

<a id="acces-leox"></a>

## 5. Accéder au module LEOX

> **Laissez la fibre dans la Livebox.** Le module doit être entièrement configuré avant de la recevoir : des tentatives répétées avec de mauvaises valeurs pourraient conduire Orange à suspendre la ligne (source : framboisier.com).

Le module répond à l'adresse `192.168.100.1`. On crée un petit réseau dédié pour le joindre.

### 5.1 Créer le réseau de configuration

Dans UniFi, **Settings > Networks**, créez un réseau :

| Champ | Valeur |
|---|---|
| Nom | `CONF LEOX` |
| Auto-Scale Network | Décoché |
| Host Address | `192.168.100.2` |
| Netmask | `/29` |
| DHCP Mode | DHCP Server |
| DHCP Range | `192.168.100.3` à `192.168.100.6` |
| Allow Internet Access | Coché, si l'option existe |

### 5.2 Brancher le module et l'ordinateur

1. Insérez le LEOX, **sans fibre**, dans le **port 11** de l'UDM Pro.
2. Dans les réglages des ports de l'UDM Pro, choisissez `CONF LEOX` comme réseau natif (*Native VLAN / Network*, ou *Port Profile* sur d'anciennes versions) pour les **ports 8 et 11**.
3. Branchez l'ordinateur sur le **port 8** et coupez son Wi-Fi.
4. Attendez environ une minute, le temps que le module démarre.

![Schéma des branchements pendant la configuration : la fibre reste dans la Livebox, le module LEOX est dans le port 11 et l'ordinateur sur le port 8]({{ '/images/montage-configuration.svg' | relative_url }})

### 5.3 Vérifier l'accès

Vérifiez que l'ordinateur a reçu une adresse entre `192.168.100.3` et `192.168.100.6` :

| Linux | macOS | Windows (PowerShell) |
|---|---|---|
| `ip -br a` | `ifconfig` | `ipconfig` |

Puis testez le module :

```bash
# Linux ou macOS
ping -c 3 192.168.100.1
```

```powershell
# Windows
ping 192.168.100.1
```

La page `http://192.168.100.1/status.asp` affiche le modèle et la version du micrologiciel. Elle indiquait ici `LXT-010S-H` et `V3.3.4L7`.

### 5.4 Ouvrir la session telnet

```bash
telnet 192.168.100.1
```

Identifiants d'usine, publics : `leox` / `leolabs_7`. L'invite `#` confirme la connexion.

> **À savoir sur telnet.** Le site hack-gpon signale que la version V3.3.4L7 ferme telnet immédiatement. Telnet a pourtant fonctionné ici avec cette version. Selon le guide Stoufiler, le module n'accepte qu'une session et peut garder en mémoire une session interrompue. Quittez donc avec `exit`, et ne testez pas le port 23 avec `nc` ou un scanner. Si la connexion se ferme aussitôt, retirez le module 10 secondes, réinsérez-le et attendez 2 minutes.

<a id="config-leox"></a>

## 6. Configurer le module LEOX

Toutes les commandes de cette étape se tapent **à la main, dans la session telnet**. Elles sont donc identiques sous Linux, macOS et Windows, et vous voyez exactement ce que vous modifiez : `flash get` lit une valeur, `flash set` l'écrit.

### 6.1 Sauvegarder les valeurs actuelles

```text
flash get GPON_SN
flash get PON_VENDOR_ID
flash get HW_HWVER
flash get OMCC_VER
flash get OMCI_OLT_MODE
flash get OMCI_SW_VER1
flash get OMCI_SW_VER2
```

Copiez les résultats dans votre fichier privé : ils permettent de revenir en arrière. Sur ce module, les quatre dernières valeurs étaient à l'origine `128`, `0`, `V3.3.4L7` et `V3.3.4L7`.

### 6.2 Appliquer l'identité de la Livebox

Remplacez chaque valeur par celle relevée [à l'étape 4.1](#livebox) :

```text
flash set GPON_SN ARLTXXXXXXXX
flash set PON_VENDOR_ID ARLT
flash set HW_HWVER ARLTARLBF121
flash set OMCI_SW_VER1 SAHEOFR060601
flash set OMCI_SW_VER2 SAHEOFR060601
```

### 6.3 Appliquer les réglages OMCI

```text
flash set OMCC_VER 128
flash set OMCI_OLT_MODE 3
```

Redémarrez ensuite le module :

```text
reboot
```

La session se ferme. Attendez environ 2 minutes, reconnectez-vous en telnet et **relisez les sept valeurs** avec les commandes de l'étape 6.1. Ne continuez que si elles sont toutes correctes.

<a id="choix-omci"></a>

### 6.4 Pourquoi ces réglages OMCI ?

Les guides publics ne donnent pas tous les mêmes valeurs :

| Source | Matériel | `OMCC_VER` | `OMCI_OLT_MODE` |
|---|---|---|---|
| **Cette installation (constaté)** | LXT-010S-H, OLT Huawei (`HWTC`) | **128** | **3** |
| Guide Stoufiler / GO-BOX | LXT-010S-H, OLT Alcatel (`ALCL`) | 128 | 1 |
| Guide Stoufiler / GO-BOX | LXT-010S-H, OLT Huawei (`HWTC`) | 136 | 1 |
| framboisier.com, avril 2026 | LXT-010H-D | 160 | 3 |

Le mode `3` signifie « personnalisé ».

**Ce qui a débloqué la situation ici, et ce que l'on ne sait pas.** Lors des premiers essais, le module ne se synchronisait pas. `OMCI_OLT_MODE` (de `0` à `3`), `OMCI_SW_VER1` et `OMCI_SW_VER2` (de la version du LEOX à celle de la Livebox) ont été modifiés **en même temps**, et le module a ensuite atteint O5. Il n'est donc pas possible de dire lequel de ces réglages était décisif, ni si les trois sont nécessaires. Les réglages exacts des premiers essais n'ont pas été notés. Appliquez l'ensemble, qui est la combinaison vérifiée.

**Ne modifiez pas `LAN_SDS_MODE`.** Ce réglage force la vitesse du module côté routeur. Une mauvaise valeur le rend injoignable, sauf par une console série (source : hack-gpon).

<a id="config-udm"></a>

## 7. Configurer la connexion Orange dans UniFi

Préparez cette connexion pendant qu'Internet fonctionne encore.

Pour retrouver l'interface, rebranchez l'ordinateur sur le **port 1** et ouvrez l'adresse de l'UDM Pro (`https://192.168.2.1` dans l'exemple de l'étape 3.2). En cas de doute, son adresse est la passerelle de l'ordinateur :

| Linux | macOS | Windows (PowerShell) |
|---|---|---|
| `ip route` | `route -n get default` | `ipconfig` |

### 7.1 Renseigner la connexion

Dans **Settings > Internet**, ouvrez la deuxième connexion et passez **Advanced** sur **Manual** :

| Champ (anglais) | Champ (français) | Valeur |
|---|---|---|
| Name | Nom | `Orange LEOX` (libre) |
| Port | Port | Port 10 (SFP+) |
| VLAN ID | ID de VLAN | `832` |
| MAC Address Clone | Clonage d'adresse MAC | MAC relevée à l'étape 4.2 |
| IPv4 Connection | Configuration IPv4, Connexion | DHCP |
| DHCP Client Option 60 | Options du client DHCP | `sagem` |
| DHCP Client Option 77 | Options du client DHCP | `FSVDSL_livebox.Internet.softathome.Livebox5` |
| DHCP Client Option 90 | Options du client DHCP | Valeur complète relevée à l'étape 4.2 |
| DHCP CoS | DHCP CoS | `6` |

Laissez l'IPv6 désactivé pour l'instant.

> **Vérifiez l'option 90 deux fois.** Elle est longue et facile à tronquer. Elle doit être complète, sans espace ni retour à la ligne. Comparez ses derniers caractères avec votre relevé.

Enregistrez.

### 7.2 Régler la vitesse du port 10

Ouvrez **UniFi Devices > UDM Pro > port 10** et laissez la vitesse sur **Auto**. Avec `GbE`, l'autonégociation est coupée : le port paraît actif, mais l'UDM Pro ne reçoit rien du module (source : guide Stoufiler).

<a id="bascule"></a>

## 8. Basculer la fibre et vérifier la synchronisation

**Internet est coupé à partir d'ici.** Le module reste dans le **port 11** : c'est là que telnet peut l'atteindre.

> **Sécurité.** Ne regardez jamais dans une fibre ou dans un connecteur optique : la lumière est invisible et peut blesser l'œil. Ne touchez pas l'extrémité du connecteur et ne pliez pas le cordon.

1. Éteignez la Livebox, puis débranchez sa fibre. Elle ne doit plus être allumée avec la fibre en même temps que le module, puisqu'ils partagent la même identité.
2. Reliez la prise murale au LEOX avec [l'une des deux options](#cordon) : nouveau cordon, ou cordon d'origine et adaptateur. Enfoncez chaque connecteur jusqu'au déclic.
3. Rebranchez l'ordinateur sur le **port 8** et patientez 2 minutes.
4. Ouvrez la session telnet et lisez l'état :

```text
diag gpon get onu-state
diag pon get transceiver rx-power
diag pon get transceiver tx-power
omcicli mib get 131
```

Voici le résultat obtenu, raccourci :

```text
ONU state: Operation State(O5)
Rx Power: -23.872161  dBm
Tx Power: 2.312159  dBm
OltVendorId: HWTC
```

| Relevé | Interprétation |
|---|---|
| **O5** | Synchronisé : passez à l'étape 9 |
| **O1** | Aucun signal reçu : vérifiez le cordon et les connecteurs |
| **O2 à O4** | Signal reçu, mais module pas encore accepté |
| `Rx Power` | Doit se situer entre -27 et -8 dBm (source : GO-BOX) |
| `OltVendorId` | Marque de l'équipement d'Orange : `HWTC` pour Huawei, `ALCL` pour Alcatel. **Simple information**, voir ci-dessous |

**Que faire de l'`OltVendorId` ?** Rien si vous êtes en O5 : notez-le et passez à l'étape 9. Il ne se saisit **pas dans UniFi**, et le module n'en a pas besoin quand tout fonctionne. Il sert au diagnostic, si la connexion n'aboutit pas : il oriente alors vers d'autres réglages **du module**, comme `OMCC_VER` (voir [6.4](#choix-omci) et le [dépannage](#depannage)). Ne le confondez pas avec `PON_VENDOR_ID`, qui est le fabricant de **votre Livebox** (`ARLT` ici) et que vous avez réglé à l'étape 6.2.

La synchronisation peut prendre jusqu'à 5 minutes. **Au-delà, n'enchaînez pas les essais :** [revenez à la Livebox](#retour), vérifiez que la ligne fonctionne, puis consultez le [dépannage](#depannage).

<a id="production"></a>

## 9. Mettre le module en production

L'état O5 prouve que le module est accepté, pas encore que l'accès Internet fonctionne.

1. Quittez telnet avec `exit`.
2. Débranchez la fibre du module.
3. Déplacez le module du **port 11** au **port 10**.
4. Rebranchez la fibre jusqu'au déclic.
5. Attendez environ 3 minutes.

Le module n'est plus accessible en telnet depuis le port 8. C'est normal.

### Lire l'adresse IPv4 reçue d'Orange

L'adresse s'affiche dans l'interface de l'UDM Pro, que l'on ouvre avec un navigateur :

1. Rebranchez l'ordinateur sur le **port 1** de l'UDM Pro et gardez son Wi-Fi coupé.
2. Ouvrez l'**adresse locale de l'UDM Pro** : `https://192.168.2.1` si vous avez suivi l'étape 3.2, `https://192.168.1.1` si vous avez gardé l'adresse d'usine. Cette page s'ouvre même si Internet ne fonctionne pas encore.
3. Acceptez l'avertissement de certificat, qui est normal, puis connectez-vous avec votre compte administrateur.
4. Dans **UniFi Network**, ouvrez **Settings > Internet** et lisez l'adresse IPv4 de la connexion `Orange LEOX`.

Si la page ne s'ouvre pas, retrouvez l'adresse de l'UDM Pro : c'est la passerelle de l'ordinateur, donnée par les commandes de [l'étape 7](#config-udm).

> **Ne confondez pas les deux adresses.** `192.168.2.1` est l'adresse de l'UDM Pro sur votre réseau local, celle que vous tapez dans le navigateur. L'adresse IPv4 à vérifier est celle qu'Orange attribue à la connexion Internet.

Comparez l'adresse IPv4 de la connexion `Orange LEOX` avec ce tableau :

| Adresse IPv4 affichée | Signification |
|---|---|
| Publique | La connexion avec Orange fonctionne |
| `10.x`, `172.16.x` à `172.31.x`, `192.168.x` | Adresse privée : revoyez les réglages de l'étape 7 |
| Aucune | Voir le [dépannage](#depannage) |

<a id="verification"></a>

## 10. Vérifier la connexion

### 10.1 Mesurer le débit

Testez **en câble, Wi-Fi coupé**. Ces commandes téléchargent environ 1,25 Go sans rien enregistrer.

```bash
# Linux ou macOS
curl -o /dev/null -w '%{speed_download}\n' https://proof.ovh.net/files/10Gb.dat | awk '{printf "%.0f Mb/s\n", $1*8/1000000}'
```

```powershell
# Windows (PowerShell)
$v = curl.exe -s -o NUL -w '%{speed_download}' https://proof.ovh.net/files/10Gb.dat
"{0:N0} Mb/s" -f ([double]$v * 8 / 1e6)
```

Résultat ici : **530 Mb/s pour une offre à 600 Mb/s**. Un lien à 1 Gb/s plafonne en pratique vers 940 Mb/s.

### 10.2 Sauvegarder et consolider

1. **Exportez une sauvegarde de la configuration UniFi** et rangez-la hors de l'UDM Pro, dans un endroit privé.
2. **Redémarrez l'UDM Pro** et vérifiez que l'adresse publique revient.
3. **Contrôlez à nouveau le lendemain** que la connexion tient dans la durée.
4. **Conservez la Livebox et ses câbles** : c'est votre solution de secours, et Orange la réclame à la fin du contrat.
5. **Remettez le port 8 sur votre réseau habituel.** Vous pouvez garder `CONF LEOX` quelques jours, au cas où il faudrait relire le module.

> **Constaté sur cette installation.** La connexion est revenue après plusieurs redémarrages de l'UDM Pro et tenait toujours après 24 heures.

<a id="depannage"></a>

## 11. Dépanner

Traitez le premier point qui échoue, et ne changez qu'une chose à la fois. Sauf mention contraire, ces pistes viennent des sources citées et n'ont pas été nécessaires ici.

| Symptôme | À vérifier d'abord |
|---|---|
| `192.168.100.1` ne répond pas | Module démarré depuis une minute, ports 8 et 11 sur `CONF LEOX`, réseau non suspendu, Wi-Fi coupé |
| Telnet se ferme aussitôt | Fermer les autres sessions, retirer le module 10 secondes, le réinsérer, attendre 2 minutes |
| État **O1** | Couleur et propreté des connecteurs, déclic, capuchon retiré |
| État **O2 à O4** | `GPON_SN` et `PON_VENDOR_ID`, puis `HW_HWVER` et les versions logicielles ; Livebox éteinte |
| O2 à O4 avec toutes les bonnes valeurs | Essayer un seul autre `OMCC_VER` : 136 (OLT `HWTC`, source : Stoufiler) ou 160 (source : framboisier.com), puis `reboot` |
| O5, mais pas d'adresse IP | Vitesse du port 10 sur Auto, VLAN 832, MAC clonée, CoS 6, options 60, 77 et 90 |
| Adresse IP privée | MAC et options DHCP, surtout l'option 90 tronquée et l'option 77 précédée d'un `2` ou d'un `+` |
| O5 avec un OLT `HWTC`, mais aucun trafic | Piste citée par hack-gpon : `flash set PON_VENDOR_ID HWTC`. Remettre la valeur d'origine si cela n'aide pas |

Pour relire l'état du module après l'étape 9, débranchez la fibre, remettez-le dans le port 11, rebranchez la fibre et reprenez l'étape 8.

Si vous demandez de l'aide sur un forum, indiquez le modèle de la Livebox et du module, son micrologiciel, l'état O1 à O5, l'`OltVendorId` et la puissance reçue. **Masquez les valeurs personnelles** listées à l'étape 3.4.

<a id="retour"></a>

## 12. Revenir à la Livebox

La configuration de la Livebox n'a jamais été modifiée. Pour revenir en arrière :

1. Débranchez la fibre du module LEOX.
2. Rebranchez-la sur la Livebox avec le cordon d'origine, sans l'adaptateur si vous l'utilisiez.
3. Allumez la Livebox et attendez que son voyant soit fixe, ce qui peut prendre une dizaine de minutes.
4. Si vous gardez l'UDM Pro derrière elle, reliez la Livebox au port 9.

Le module conserve ses réglages. Pour lui rendre ceux d'origine, réappliquez avec `flash set` les valeurs sauvegardées à l'étape 6.1, puis lancez `reboot`.

<a id="script"></a>

## 13. Annexe : le script `lire-livebox.sh`

Ce script lit la MAC, le VLAN et les options DHCP. Il ne modifie rien. Ses appels à la Livebox sont repris du code de [GO-BOX](https://github.com/Stoufiler/GO-BOX). **Son résultat est confidentiel.**

```bash
#!/usr/bin/env bash
# Lit la MAC, le modèle et les options DHCP de la Livebox. Ne modifie rien.
# Usage : nix-shell -p curl jq --run "bash lire-livebox.sh"
# Appels repris du code de GO-BOX : https://github.com/Stoufiler/GO-BOX
IP=${1:-192.168.1.1}
J=$(mktemp); trap 'rm -f "$J"' EXIT
read -rsp "Mot de passe d'administration de la Livebox : " MDP; echo
api() { curl -sS -m 30 --noproxy "${IP%%:*}" -b "$J" -c "$J" -H "Content-Type: application/x-sah-ws-4-call+json" "$@" "http://$IP/ws"; }
CTX=$(jq -n --arg p "$MDP" '{service:"sah.Device.Information",method:"createContext",parameters:{applicationName:"webui",username:"admin",password:$p}}' \
  | api -H "Authorization: X-Sah-Login" -d @- | jq -r '.data.contextID // empty')
[ -n "$CTX" ] || { echo "Connexion refusée : vérifie le mot de passe et l'adresse $IP."; exit 1; }
lire() { api -H "X-Context: $CTX" -d "$1"; }
texte() { printf '%b' "$(sed 's/../\\x&/g' <<<"$1")"; }

DHCP=$(lire '{"service":"NeMo.Intf.data","method":"getMIBs","parameters":{"mibs":"dhcp"}}')
opt() { jq -r --arg n "$1" '.status.dhcp.dhcp_data.SentOption[$n].Value // empty' <<<"$DHCP"; }
O77=$(opt 77)
# Le premier octet de l'option 77 est la longueur du texte : on le retire.
[ -n "$O77" ] && [ "$((16#${O77:0:2}))" -eq "$((${#O77} / 2 - 1))" ] && O77=${O77:2}

echo "Modèle    : $(lire '{"service":"DeviceInfo","method":"get","parameters":{}}' | jq -r '.status.ProductClass // empty')"
echo "MAC       : $(lire '{"service":"NMC","method":"getWANStatus","parameters":{}}' | jq -r '.data.MACAddress // empty')"
echo "VLAN      : $(lire '{"service":"NeMo.Intf.data","method":"getFirstParameter","parameters":{"name":"VLANID"}}' | jq -r '.status // empty')"
echo "Option 60 : $(texte "$(opt 60)")"
echo "Option 77 : $(texte "$O77")"
echo "Option 90 : $(opt 90 | sed 's/../&:/g; s/:$//')"
```

<a id="sources"></a>

## 14. Sources et remerciements

- [Guide de Stoufiler, UDM Pro SE et LEOX](https://stoufiler.github.io/isp/bypass-livebox/) et son outil [GO-BOX](https://github.com/Stoufiler/GO-BOX) : principale base de cette installation
- [Fiche hack-gpon du LXT-010S-H](https://hack-gpon.org/ont-leox-lxt-010s-h/) : caractéristiques, commandes et avertissements
- [Remplacement de l'ONT Orange par un LEOX, framboisier.com](https://www.framboisier.com/blog/2024/11/07/remplacement-de-lont-orange-par-un-leox/) : blocage en O3 et réglages OMCI
- [xbest.pl](https://xbest.pl/en/), le revendeur du module LEOX : merci pour son excellent service
- [Page du fabricant LeoLabs](https://www.leolabs.pl/ont-leox-lxt-010s-h.html)
- [Guide de démarrage de l'UDM Pro, Ubiquiti](https://dl.ui.com/qsg/UDM-Pro/UDM-Pro_EN.html) : rôle et vitesse des ports
- [Forum La Fibre, section « Remplacer sa Livebox »](https://lafibre.info/remplacer-livebox/)

Ce document est un retour d'expérience personnel, sans lien avec Orange, Ubiquiti ou LeoLabs. Vous l'appliquez sous votre responsabilité. Orange n'assure pas le support de cette configuration.

_Rédigé le 30 décembre 2026, mis à jour le 31 décembre 2026._
