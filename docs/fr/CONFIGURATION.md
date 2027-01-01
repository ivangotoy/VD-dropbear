<!--
  ======================================================================
   VD Dropbear  ::  standalone, configurable rooted SSH daemon
   A private SSH server for KernelSU/APatch/Magisk. No invasive ADB exposure.
   Configuration reference.

   Copyright (C) 2026  VD171
   SPDX-License-Identifier: Apache-2.0

   Licensed under the Apache License, Version 2.0; you may obtain a copy at
   http://www.apache.org/licenses/LICENSE-2.0

   Site           : https://vd171.ru
   Site           : https://vd.priv8.ru
   Site           : https://vd171.github.io/VD-Modules/
   Source         : https://github.com/VD171/VD-dropbear
   GitHub         : @VD171 https://github.com/VD171
   XDA-Developers : @VD171 https://xdaforums.com/m/vd171.4699873/
   XDA thread     : https://xdaforums.com/t/VD-Dropbear.4808524/
   Telegram       : @VD_Priv8 https://t.me/VD_Priv8
   Channel        : @Priv8_VD https://t.me/Priv8_VD
   Discord        : @VD.Priv8 https://discord.com/users/1296831918989639721
   E-mail         : vd.priv8@pm.me
  ======================================================================
-->

> **Languages:** [English](../CONFIGURATION.md) · [العربية](../ar/CONFIGURATION.md) · [Čeština](../cs/CONFIGURATION.md) · [Deutsch](../de/CONFIGURATION.md) · [Español](../es/CONFIGURATION.md) · [فارسی](../fa/CONFIGURATION.md) · Français · [हिन्दी](../hi/CONFIGURATION.md) · [Bahasa Indonesia](../id/CONFIGURATION.md) · [Italiano](../it/CONFIGURATION.md) · [日本語](../ja/CONFIGURATION.md) · [한국어](../ko/CONFIGURATION.md) · [Nederlands](../nl/CONFIGURATION.md) · [Polski](../pl/CONFIGURATION.md) · [Português](../pt/CONFIGURATION.md) · [Русский](../ru/CONFIGURATION.md) · [Svenska](../sv/CONFIGURATION.md) · [ไทย](../th/CONFIGURATION.md) · [Türkçe](../tr/CONFIGURATION.md) · [Українська](../uk/CONFIGURATION.md) · [Tiếng Việt](../vi/CONFIGURATION.md) · [中文](../zh/CONFIGURATION.md)

---

# Configuration

Les réglages résident dans `/data/adb/vddropbear/config` (initialisés depuis
`module/common/config.default` à l'installation). La **WebUI** édite ce fichier pour vous, vous
pouvez aussi l'éditer à la main. Il est sourcé comme du shell, alors utilisez `KEY=value` sans espaces
autour du `=`, et mettez entre guillemets une valeur qui contient des espaces ou `;`. Les réglages ne sont pas secrets et résident dans un stockage chiffré par appareil, les
secrets (clés d'hôte, clés autorisées, hachages de mots de passe) résident dans le magasin de secrets,
jamais ici.

Appliquez les changements en redémarrant le démon (**Enregistrer et redémarrer** dans la WebUI le fait). La
dernière configuration qui a réellement démarré est conservée dans `config.good` : quand une nouvelle ne peut pas
démarrer, le port, les binds, la fenêtre de réception, le type de clé d'hôte et `START_IN_BFU` sont repris de là. Ils
peuvent être plus larges que les nouveaux, une autorisation de connexion ou de redirection ne reste donc active que si
les deux configurations l'accordent.

## Général

| Clé | Défaut | Signification |
|-----|---------|---------|
| `ENABLED` | `1` | Autorise le démon à s'exécuter. `0` bloque tout démarrage (boot, Action, WebUI), et l'appliquer arrête un démon en marche et ses sessions. |
| `START_IN_BFU` | `0` | `0` : démarre uniquement après le premier déverrouillage (AFU), les secrets restent sur le stockage chiffré par identifiants (CE). `1` : démarre aussi avant le premier déverrouillage (BFU), les secrets résident sur le stockage chiffré par appareil (DE), lisible avant le déverrouillage. Le changer dans la WebUI déplace les secrets, une modification à la main non. |
| `PORT` | `2222` | Port d'écoute par défaut (les ports par bind peuvent le remplacer dans `LISTEN_ADDRESSES`). |

## Écoute / binds (composables)

Toute combinaison est permise, les binds sélectionnés sont fusionnés. Si vous videz tout, VD Dropbear
fait le bind sur loopback plutôt que sur chaque interface.

| Clé | Défaut | Signification |
|-----|---------|---------|
| `LISTEN_LOOPBACK` | `1` | Écoute sur `127.0.0.1` / `::1`. Seul, il ne permet à aucune autre machine de se connecter, mais toutes les applications de l'appareil le peuvent encore. |
| `LISTEN_ALL` | `0` | Écoute sur chaque interface (`0.0.0.0` / `::`), expose l'appareil. |
| `LISTEN_IPV4` | `1` | Inclut les binds IPv4. |
| `LISTEN_IPV6` | `1` | Inclut les binds IPv6. |
| `LISTEN_ADDRESSES` | `""` | Binds spécifiques supplémentaires, séparés par des virgules : `addr` (utilise `PORT`) ou `addr:port`, IPv4 ou IPv6. |

Au démarrage, une adresse qui n'existe pas encore (le Wi-Fi en cours de connexion, par exemple) est liée par le démon lui-même dès qu'elle apparaît, que le démon l'attende pour démarrer ou qu'il tourne déjà sur ses autres adresses. Après un démarrage manuel, l'état affiche les adresses sur lesquelles il n'a pas pu écouter : redémarrez le démon quand elles existent. Seules les adresses IPv4 sont vérifiées : tant que le démon tourne sur une autre adresse, une adresse IPv6 absente n'est ni affichée ni retentée.

> **SSH par USB (sans wifi, sans ADB).** Activez le **partage de connexion USB** du téléphone et ajoutez son adresse USB (affichez-la avec `ip addr`, les versions récentes d'Android la changent) à `LISTEN_ADDRESSES`, avec `LISTEN_ALL` désactivé. Le démon n'est alors accessible que par le câble, ce qui est souvent plus rapide et plus stable que le sans-fil pour les gros transferts. Le bind sur l'adresse se fait au démarrage du démon, activez donc d'abord le partage de connexion, puis **Enregistrer et redémarrer**.

## Identité

| Clé | Défaut | Signification |
|-----|---------|---------|
| `HIDE_IDENT` | `1` | Utilise `IDENT_STRING` quand elle est valide. Dans tous les autres cas, la bannière est neutre (`SSH-2.0-ssh`), `0` ne révèle jamais la version. |
| `IDENT_STRING` | `""` | Une identité personnalisée : `SSH-2.0-` suivi d'un nom, moins de 64 caractères, sans espace ni autre `-`. Vide ou invalide, utilise la valeur neutre par défaut. |

## Authentification

Une connexion s'exécute sous le compte avec lequel vous vous authentifiez : **root** par défaut, ou un compte à privilèges réduits (`shell`). Les clés sont la valeur par défaut et ne connectent qu'en tant que root, `shell` exige un mot de passe. Les mots de passe ne fonctionnent que si vous les activez.

| Clé | Défaut | Signification |
|-----|---------|---------|
| `PUBKEY_AUTH` | `1` | Autorise la connexion par clé publique (lit les clés autorisées dans le magasin de secrets). |
| `PASSWORD_AUTH` | `0` | Autorise la connexion par mot de passe. Quand elle est désactivée, le démon démarre avec l'authentification par mot de passe désactivée. |
| `MAX_AUTH_TRIES` | `3` | Tentatives échouées autorisées par connexion. `0`, vide ou invalide signifie `3`. |

## Session / environnement

| Clé | Défaut | Signification |
|-----|---------|---------|
| `LOGIN_SHELL` | `""` | Shell de connexion (chemin absolu). Vide, utilise celui par défaut du compte. |
| `HOME_DIR` | `/data/adb` | `HOME` et répertoire de départ de la session (chemin absolu). Vide, utilise le home de root (`/`). Seul root peut entrer dans celui par défaut. |
| `PASS_ENV` | `1` | Transmet l'environnement de plateforme du démon (`BOOTCLASSPATH`, etc.) aux sessions de connexion, nécessaire aux outils root-ops lancés via SSH qui appellent le framework Android (`am`, `content`, `pm`). |
| `EXTRA_ENV` | `""` | Environnement supplémentaire, `'K=V;K2=V2'` (nécessite `PASS_ENV` activé). Une entrée qui n'est pas de la forme `NAME=value` est ignorée. Les noms commençant par `DROPBEAR_` sont ignorés. |
| `IDLE_TIMEOUT` | `0` | Déconnecte après N secondes d'inactivité. `0` désactive. |
| `KEEPALIVE` | `0` | Envoie un keepalive toutes les N secondes. `0` désactive. |
| `RECEIVE_WINDOW` | `""` | Taille de la fenêtre de réception de Dropbear. Vide, utilise la valeur par défaut. |

## Redirection (désactivée par défaut)

| Clé | Défaut | Signification |
|-----|---------|---------|
| `ALLOW_LOCAL_FORWARD` | `0` | Autorise la redirection de port locale (`-L`). |
| `ALLOW_REMOTE_FORWARD` | `0` | Autorise la redirection de port distante (`-R`). |
| `GATEWAY_PORTS` | `0` | Laisse les ports distants redirigés faire le bind sur toutes les interfaces (nécessite `ALLOW_REMOTE_FORWARD`). |

## Clé d'hôte

| Clé | Défaut | Signification |
|-----|---------|---------|
| `HOSTKEY_TYPE` | `ed25519` | Type de clé d'hôte : `ed25519` ou `ecdsa`. Générée au premier démarrage dans le magasin de secrets. |

> **RSA a été abandonné comme type de clé d'hôte** : ses signatures `ssh-rsa` héritées (SHA-1) ne sont pas sûres, et `ed25519` et `ECDSA` sont modernes, bien plus robustes et rapides.

> **Une clé d'hôte `ecdsa` créée par une version antérieure à la v1.17** provient d'un Dropbear dont la génération de ces clés
> comportait une faille (CVE-2026-146431). Supprimez `hostkey_ecdsa` du magasin de secrets et redémarrez pour en obtenir une nouvelle.

## Le magasin de secrets

Non configuré ici, résolu à partir de `START_IN_BFU` :

- **AFU (par défaut) :** `/data/misc_ce/0/vddropbear/secret` : chiffré par identifiants, disponible
  uniquement après que vous déverrouillez l'appareil.
- **BFU :** `/data/adb/vddropbear/secret` : chiffré par appareil, lisible avant le premier déverrouillage.

Il contient la clé d'hôte, `authorized_keys` et le fichier de hachages `passwd`. Voir
[BUILDING.md](BUILDING.md) pour le format du hachage de mot de passe.

## Programme de mise à jour

L'onglet **Mises à jour** conserve ses propres réglages dans `/data/adb/vddropbear/vdlu/config` :

| Clé | Défaut | Signification |
|-----|---------|---------|
| `auto_on_webui_open` | `1` | Recherche les mises à jour, et les installe, à l'ouverture de la WebUI. |
| `auto_on_reboot` | `1` | La même chose à chaque démarrage, même quand le démon est désactivé. Avec `0`, une mise à jour qui attend déjà un redémarrage est quand même terminée. |
| `silent_update` | `0` | Ne pas afficher la barre de redémarrage. |
| `boot_retry_interval` | `30` | Secondes entre les tentatives au démarrage quand il n'y a pas de réseau, aucun que `net_policy` autorise, ou que la connexion se coupe. Après chaque requête échouée, l'attente double, jusqu'à 15 minutes, tant que le réseau reste disponible. |
| `boot_retry_minutes` | `1440` | Pendant combien de temps continuer à essayer. `0` désactive les nouvelles tentatives. |
| `net_policy` | `any` | Réseau autorisé pour les téléchargements : `any`, `wifi` ou `mobile`. La petite vérification de nouvelle version se fait sur n'importe quel réseau. |
| `source` | le flux public | D'où le flux signé est lu. |
| `channel` | `stable` | Canal de publication du flux. Seul `stable` existe. |
| `profile` | `hardened` | Signature obligatoire et downgrades bloqués. Laissez-le tel quel. |

Le programme de mise à jour ne modifie jamais ses propres fichiers (le dossier `vdlu/` du module) : un nouveau moteur ou une nouvelle clé de signature n'arrive qu'en installant le `.zip`.
Un nouveau binaire du démon prend effet au prochain redémarrage du démon.

Mettez les deux clés `auto_` à `0` et le module n'effectue aucune requête réseau, sauf si vous appuyez sur un bouton.

## Préférences de l'interface

La langue, le thème et l'échelle de l'interface de la WebUI ne font **pas** partie de cette
configuration. Ce sont des réglages d'affichage personnels, conservés par la WebUI sur l'appareil et
choisis sous **Interface**, dans son onglet **Paramètres**, sans effet sur le démon ni sur le fichier de configuration.
Voir le [guide de l'utilisateur](USER-GUIDE.md).

<!-- doc-footer -->

---

> _Cette documentation a été générée avec Claude (Anthropic) et est maintenue par VD171. Les corrections et améliorations sont les bienvenues, voir [CONTRIBUTING.md](CONTRIBUTING.md)._
