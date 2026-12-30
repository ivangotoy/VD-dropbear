#!/bin/sh
# ======================================================================
#  VD Dropbear  ::  standalone, configurable rooted SSH daemon
#  A private SSH server for KernelSU/APatch/Magisk. No invasive ADB exposure.
#  Print the GitHub release notes for a module zip.
#
#  Copyright (C) 2026  VD171
#  SPDX-License-Identifier: Apache-2.0
#
#  Licensed under the Apache License, Version 2.0; you may obtain a copy at
#  http://www.apache.org/licenses/LICENSE-2.0
#
#  Site           : https://vd171.ru
#  Site           : https://vd.priv8.ru
#  Site           : https://vd171.github.io/VD-Modules/
#  Source         : https://github.com/VD171/VD-dropbear
#  GitHub         : @VD171 https://github.com/VD171
#  XDA-Developers : @VD171 https://xdaforums.com/m/vd171.4699873/
#  XDA thread     : https://xdaforums.com/t/VD-Dropbear.4808524/
#  Telegram       : @VD_Priv8 https://t.me/VD_Priv8
#  Channel        : @Priv8_VD https://t.me/Priv8_VD
#  Discord        : @VD.Priv8 https://discord.com/users/1296831918989639721
#  E-mail         : vd.priv8@pm.me
# ======================================================================
#
# release-notes-body, the one source of the release text: release.yml uses it to publish and
# refresh-release-notes.yml to correct a published release, so both print the same body.
# The checksums are read from the zip itself: the zip, then each shipped SSH binary (bin/<abi>/*).
# The body ends with the channel banner and carries no attribution footer.
#
# Usage: [EXTRA_NOTES=<text>] release-notes-body.sh <VD-dropbear-vX.YY.zip>
set -eu

[ -f "${1:-}" ] || { echo "usage: release-notes-body.sh <module.zip>" >&2; exit 2; }
zip="$(basename "$1")"
tmp="$(mktemp -d)"
trap 'rm -rf "$tmp"' EXIT
unzip -q "$1" -d "$tmp"
sums="$( cd "$(dirname "$1")" && sha256sum "$zip" )
$( cd "$tmp" && find bin -type f ! -name '*.json' ! -name '*.sha256' | LC_ALL=C sort | while IFS= read -r f; do sha256sum "$f"; done )"

echo "Standalone, fully configurable rooted SSH server for KernelSU, APatch and Magisk, with a WebUI."
echo
if [ -n "${EXTRA_NOTES:-}" ]; then printf '%s\n\n' "$EXTRA_NOTES"; fi
echo "> **An authenticated login defaults to a root shell.** Prefer keys over passwords, bind only to networks you trust, and keep the port off the open Internet."
echo
echo "### Install"
echo "Flash \`${zip}\` in the KernelSU / APatch / Magisk manager (or \`ksud module install\` / \`apd module install\`), open its **WebUI** to set the port and add your keys, then reboot."
echo
echo "### Documentation"
echo "Full guide and reference: https://github.com/VD171/VD-dropbear/wiki"
echo
echo "### Checksums (sha256)"
echo "The module zip and the shipped per-ABI SSH binaries."
echo
echo '```'
echo "$sums"
echo '```'
echo
echo "---"
echo "📣 **Join the channel for updates:** @Priv8_VD https://t.me/Priv8_VD"
