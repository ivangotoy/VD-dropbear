<!--
  ======================================================================
   VD Dropbear  ::  standalone, configurable rooted SSH daemon
   A private SSH server for KernelSU/APatch/Magisk. No invasive ADB exposure.
   Contributing guide.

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

> **Languages:** [English](../../CONTRIBUTING.md) · [العربية](../ar/CONTRIBUTING.md) · [Čeština](../cs/CONTRIBUTING.md) · [Deutsch](../de/CONTRIBUTING.md) · [Español](../es/CONTRIBUTING.md) · [فارسی](../fa/CONTRIBUTING.md) · Français · [हिन्दी](../hi/CONTRIBUTING.md) · [Bahasa Indonesia](../id/CONTRIBUTING.md) · [Italiano](../it/CONTRIBUTING.md) · [日本語](../ja/CONTRIBUTING.md) · [한국어](../ko/CONTRIBUTING.md) · [Nederlands](../nl/CONTRIBUTING.md) · [Polski](../pl/CONTRIBUTING.md) · [Português](../pt/CONTRIBUTING.md) · [Русский](../ru/CONTRIBUTING.md) · [Svenska](../sv/CONTRIBUTING.md) · [ไทย](../th/CONTRIBUTING.md) · [Türkçe](../tr/CONTRIBUTING.md) · [Українська](../uk/CONTRIBUTING.md) · [Tiếng Việt](../vi/CONTRIBUTING.md) · [中文](../zh/CONTRIBUTING.md)

---

# Contribuer à VD Dropbear

Merci de votre intérêt. C'est un petit projet sensible à la sécurité (il distribue du root), donc les
changements sont relus avec cela à l'esprit.

## Organisation du dépôt

```
module/     le module installable pour KernelSU / APatch / Magisk (scripts, WebUI, configuration, installateur)
patches/    le jeu de correctifs appliqué par-dessus Dropbear upstream (les seuls changements du serveur SSH)
build/      où les scripts extraient les sources upstream pour compiler (non commité)
scripts/    utilitaires de compilation et de maintenance
tools/      tests et outils de développement
.github/    workflows de la CI et modèles d'issue/PR
docs/       documentation (recopiée dans le wiki)
```

## Compilation

Le binaire est compilé à partir de **[mkj/dropbear](https://github.com/mkj/dropbear) upstream** plus les
correctifs de `patches/`, commité dans `module/bin/` et seulement vérifié par la CI d'après `module/bin/PROVENANCE.json`. Pour compiler en local, il vous faut le NDK Android :

```sh
scripts/build.sh            # récupère l'upstream suivi, applique les correctifs, compile les quatre ABIs
```

Le jeu de correctifs est délibérément minimal et auditable : une chaîne d'identité neutre/configurable,
des chemins pilotés par la configuration pour `authorized_keys` et le fichier de mots de passe, un
correctif de home de session et de shell de connexion, `/system/bin/sh` accepté comme shell de connexion, et
un guillemet échappé dans la liste d'options d'`authorized_keys`. Merci de garder les nouveaux correctifs petits,
documentés et justifiés dans la PR.

## Pull requests

- Un changement logique par PR, décrivez la motivation et l'impact sur la sécurité.
- Respectez le style de shell existant (POSIX `sh` / `mksh` d'Android, pas de bashismes).
- Chaque fichier porte la bannière du projet avec sa ligne SPDX. Conservez-la et copiez-la dans les nouveaux fichiers.
- Si vous modifiez la WebUI ou la logique de démarrage, lancez `python3 tools/webui-test.py` et `sh tools/rollback-test.sh`, et ajoutez un cas pour ce que vous avez corrigé.
- Mettez à jour [`CHANGELOG.md`](../../CHANGELOG.md) sous `[Unreleased]` pour tout changement réel et visible par l'utilisateur.
- En soumettant une PR, vous acceptez de licencier votre contribution sous la licence [Apache-2.0](../../LICENSE) du projet.

## Traductions

Le README et la documentation sont maintenus dans de nombreuses langues (`README.<lang>.md`). L'anglais
est la source de vérité, les traductions le suivent. Si vous améliorez une traduction ou ajoutez une
langue, gardez la structure et les ancres de section identiques à la version anglaise.

## Signaler des bugs et des problèmes de sécurité

Utilisez les modèles de tickets pour les bugs et les demandes de fonctionnalités. Pour tout ce qui
pourrait compromettre un appareil, suivez [`SECURITY.md`](SECURITY.md) et signalez-le en privé plutôt que
d'ouvrir un ticket public.

<!-- doc-footer -->

---

> _Cette documentation a été générée avec Claude (Anthropic) et est maintenue par VD171. Les corrections et améliorations sont les bienvenues, voir [CONTRIBUTING.md](CONTRIBUTING.md)._
