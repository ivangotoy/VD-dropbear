<!--
  ======================================================================
   VD Dropbear  ::  standalone, configurable rooted SSH daemon
   A private SSH server for KernelSU/APatch/Magisk. No invasive ADB exposure.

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

<p align="center">
  <img src="module/webroot/assets/logo-wordmark.svg" alt="VD Dropbear" width="320">
</p>

# VD Dropbear

<p align="center">
  <a href="https://github.com/VD171/VD-dropbear/releases/latest"><img src="https://img.shields.io/github/v/release/VD171/VD-dropbear?label=release&color=36e86a" alt="Release"></a>
  <a href="LICENSE"><img src="https://img.shields.io/badge/license-Apache--2.0-1a7f37" alt="License"></a>
  <a href="https://github.com/VD171/VD-dropbear/releases"><img src="https://img.shields.io/github/downloads/VD171/VD-dropbear/total?label=downloads&color=8250df" alt="Downloads"></a>
  <a href="https://github.com/VD171/VD-dropbear/stargazers"><img src="https://img.shields.io/github/stars/VD171/VD-dropbear?color=d29922" alt="Stars"></a>
</p>

<p align="center">
  <a href="https://github.com/VD171/VD-dropbear/releases">Releases</a> ·
  <a href="https://github.com/VD171/VD-dropbear/wiki/es-Home">Wiki</a> ·
  <a href="https://github.com/VD171/VD-dropbear/wiki/es-USER-GUIDE">Guía de usuario</a> ·
  <a href="https://github.com/VD171/VD-dropbear/wiki/es-CONFIGURATION">Configuración</a> ·
  <a href="https://github.com/VD171/VD-dropbear/wiki/es-ARCHITECTURE">Arquitectura</a> ·
  <a href="https://github.com/VD171/VD-dropbear/wiki/es-AI-AGENTS">Agentes de IA</a> ·
  <a href="CHANGELOG.md">Changelog</a> ·
  <a href="https://xdaforums.com/t/VD-Dropbear.4808524/">XDA thread</a>
</p>

> **Languages:** [English](README.md) · [العربية](README.ar.md) · [Čeština](README.cs.md) · [Deutsch](README.de.md) · Español · [فارسی](README.fa.md) · [Français](README.fr.md) · [हिन्दी](README.hi.md) · [Bahasa Indonesia](README.id.md) · [Italiano](README.it.md) · [日本語](README.ja.md) · [한국어](README.ko.md) · [Nederlands](README.nl.md) · [Polski](README.pl.md) · [Português](README.pt.md) · [Русский](README.ru.md) · [Svenska](README.sv.md) · [ไทย](README.th.md) · [Türkçe](README.tr.md) · [Українська](README.uk.md) · [Tiếng Việt](README.vi.md) · [中文](README.zh.md)

**Un servidor SSH [Dropbear](https://matt.ucc.asn.au/dropbear/) independiente y totalmente configurable**,
empaquetado como módulo de KernelSU / APatch / Magisk. Se inicia por sí solo y no depende de ningún otro módulo.

> ⚠️ **Por defecto, un inicio de sesión abre una shell ROOT completa.** Trátala como las llaves del
> dispositivo: prioriza las claves públicas sobre las contraseñas y mantén el puerto fuera de la
> Internet pública.

## Capturas de pantalla

<p align="center">
  <img src="screenshots/status.png" width="24%" alt="Status"> <img src="screenshots/settings.png" width="24%" alt="Settings"> <img src="screenshots/keys.png" width="24%" alt="Keys"> <img src="screenshots/passwords.png" width="24%" alt="Passwords">
</p>

## Por qué

La forma que Android trae de serie para obtener una shell en tu propio teléfono es ADB (depuración
por USB), y activarla es invasivo y te delata a ti mismo. `adb_enabled` y
`development_settings_enabled` son ajustes legibles por cualquiera: cualquier app, SDK o biblioteca
antifraude / RASP puede leerlos, la conexión queda registrada y no hay forma admitida de ocultar que
ADB está, o estuvo alguna vez, activado. La exposición te sigue incluso en un teléfono de fábrica y sin
root: para conseguir una shell, tienes que anunciarlo.

VD Dropbear es la alternativa privada. En un dispositivo con root te da un servidor SSH de verdad:
shell de root, SFTP y rsync por la red, sin el delator `adb_enabled`, sin la bandera de depuración por
USB, con un banner que oculta la versión y con credenciales que tú controlas. Tu acceso sigue
siendo tuyo, en lugar de una bandera de "me están depurando" legible globalmente que cualquier cosa en
el dispositivo puede leer.

## Características

- **Un daemon, siempre.** Arranca en el inicio y desde el botón **Action** del gestor, y puedes
  **iniciarlo / detenerlo / reiniciarlo** desde la WebUI en cualquier momento, nunca más de una
  instancia.
- **Todo es configurable** desde la WebUI (o `/data/adb/vddropbear/config`):
  - puerto, y bind a loopback / todas / IPv4 / IPv6 / direcciones concretas
  - **iniciar antes del primer desbloqueo (BFU) o solo después (AFU)**, un único interruptor
  - autenticación por clave pública y/o contraseña, intentos máximos de autenticación
  - shell de inicio de sesión, `HOME`, entorno adicional
  - tiempo de inactividad, keepalive, ventana de recepción
  - reenvío de puertos local / remoto y gateway ports (todo **desactivado** por defecto)
  - tipo de clave de host (ed25519 / ecdsa)
- **Banner de versión oculto.** El protocolo SSH exige *un* banner, así que no se puede eliminar, pero
  VD Dropbear lo sustituye por uno que no revela ni el servidor ni su versión. El intercambio de claves
  todavía permite saber que es un Dropbear, así que esto oculta la versión, no el software.
- **Secretos guardados con criterio** (consulta [Modelo de seguridad](#modelo-de-seguridad)).
- **Trae tus propias credenciales.** Añade claves autorizadas y cuentas con contraseña. Un inicio de
  sesión se ejecuta como la cuenta con la que te autenticas: **root** por defecto, o una cuenta de
  Android de menor privilegio (`shell`, `system`) con contraseña. El inicio de sesión por clave funciona solo para root. La WebUI pide una contraseña de al menos 12 caracteres y
  nunca la guarda en texto plano.
- **Transferencia y sincronización de archivos integradas.** El paquete incluye `sftp-server`, `scp` y
  `rsync`, de modo que SFTP, sshfs, los clientes gráficos y las copias de seguridad funcionan todos por
  la misma conexión.
- **SSH por USB, sin ADB.** Activa el anclaje USB y vincula el daemon a la dirección USB: la misma sesión por el cable, más rápida y estable que el wifi para transferencias grandes.
- **Todo dispositivo y emulador.** `arm64-v8a`, `armeabi-v7a`, `x86`, `x86_64`. El daemon se compila para Android 7.0 y posteriores, las herramientas de transferencia de archivos para Android 9.
- **WebUI localizada y con temas.** La interfaz habla 22 idiomas (con soporte de derecha a izquierda
  para árabe y persa), con temas **Sistema / Oscuro / Claro** y una escala de interfaz ajustable. Cada
  elección se recuerda en el dispositivo, todo en **Interfaz**, dentro de la pestaña **Ajustes**.

## Agentes de IA

Un punto de acceso SSH permanente convierte tu teléfono en algo que un **agente de IA autónomo puede
operar directamente**. Cualquier agente capaz de manejar una shell o una conexión SSH (Claude Code,
aider, un script con un LLM en el bucle, tu propia automatización) obtiene una sesión de root real en
el dispositivo, por la red, sin cable USB y sin ninguna de las banderas de depuración delatoras de ADB.
El agente ve una shell normal, al estilo de Linux, y puede:

- leer y editar archivos, cambiar ajustes y gestionar módulos, paquetes y servicios;
- clasificar registros, extraer artefactos y ejecutar diagnósticos o análisis forense cuando haga falta;
- mover y sincronizar archivos en ambos sentidos por `scp` / `sftp` / `rsync`, para copias de seguridad, migraciones o aprovisionamiento;
- gobernar toda una flota de dispositivos con root desde un solo lugar, cada uno accesible por su propia clave.

Como el proyecto está construido para ser **compatible con la IA** (un archivo de configuración
documentado, un [contrato de entorno](patches/README.md) explícito en tiempo de ejecución, rutas
predecibles y estado en texto plano), un agente puede descubrir cómo usarlo sin adivinar.

> **Root por defecto, así que trátalo como root.** Un inicio de sesión por defecto entra como root, y
> también puedes entrar como una cuenta de menor privilegio (`shell`, `system`), consulta la
> advertencia de abajo. Cuando entregues el acceso a un agente, dale su propia credencial (no tu clave
> personal) y acota los binds a las redes en las que confías (una dirección de VPN, o loopback cuando el agente se
> ejecuta en el propio dispositivo, nunca la internet abierta). Para limitar su alcance, apúntalo a una cuenta de menor privilegio como `shell`, que necesita el
> inicio de sesión por contraseña. Si no, mantén la autenticación por contraseña desactivada. Quitar una clave
> bloquea los nuevos inicios de sesión, y **Detener** en la WebUI también cierra todas las sesiones abiertas.

## Instalación

Flashea el zip del módulo en el gestor de KernelSU, APatch o Magisk (o desde la línea de comandos con
`ksud module install` / `apd module install`) y reinicia, que es cuando el gestor lo activa. Luego abre su
**WebUI**, fija el puerto y añade tus claves. Magisk no tiene WebUI propia: abre la página con una app que
aloje WebUIs de módulos, como KsuWebUIStandalone o WebUI X.

## Modelo de seguridad

### Dónde viven los secretos: BFU vs AFU

`/data/adb` es almacenamiento **cifrado por dispositivo (DE)**: se descifra *antes* de que el usuario
desbloquee el teléfono (Before First Unlock), así que cualquier cosa ahí es legible antes del
desbloqueo. `/data/misc_ce` está **cifrado por credenciales (CE)**: Android lo mantiene cifrado hasta que
el usuario desbloquea (After First Unlock).

- **Modo AFU (predeterminado, `START_IN_BFU=0`):** el daemon espera al desbloqueo y lee su clave de
  host, `authorized_keys` y los hashes de contraseña desde el almacenamiento CE. Máxima protección, SSH
  funciona solo después de que el dispositivo se haya desbloqueado una vez desde el arranque.
- **Modo BFU (`START_IN_BFU=1`):** el daemon arranca antes del desbloqueo para que puedas entrar por
  SSH temprano (por ejemplo, para desbloquear el dispositivo de forma remota). Sus secretos viven
  entonces en el almacenamiento DE y son legibles antes del desbloqueo, un compromiso deliberado y
  documentado. Actívalo solo si necesitas SSH antes del desbloqueo.

Cambiar el modo en la WebUI traslada las claves, las contraseñas y la clave de host al otro almacenamiento, de
modo que no queda atrás nada legible. Si editas el archivo de configuración a mano, trasládalas tú mismo.

Deliberadamente **no** añadimos nuestro propio cifrado encima de CE: ya está cifrado con la credencial
del usuario, y superponer otro cifrado necesitaría una clave que tendría que vivir en algún sitio (en
DE quedaría expuesta, derivarla de la credencial del usuario no es más que reimplementar CE). Eso daría
una falsa sensación de seguridad, no una protección real.

### Contraseñas

El inicio de sesión por contraseña está **desactivado por defecto**, porque un inicio de sesión es
root por defecto y las claves son mucho más seguras. Cuando sí estableces una contraseña, la WebUI pide al menos
12 caracteres y guarda solo un hash, nunca texto plano.

## Compilación

El binario del servidor se compila a partir del **upstream [mkj/dropbear](https://github.com/mkj/dropbear)**
con un conjunto de parches pequeño y auditable (consulta [`patches/`](patches/)): una cadena de
identidad neutral/configurable, rutas dirigidas por configuración para `authorized_keys` y el archivo
de contraseñas, un parche de home de sesión y shell de inicio de sesión, `/system/bin/sh` aceptada como
shell de inicio de sesión en Android, y una comilla escapada dentro de `command="..."` en
`authorized_keys` que ya no termina la lista de opciones. Además: la carpeta de las herramientas incluidas, entregada como descriptor abierto a una sesión que no es root y que no puede entrar en `/data/adb`. Los binarios se recompilan
en local con `scripts/build.sh` y se commitean con su sha256 en `module/bin/PROVENANCE.json`, que el CI comprueba antes de montar el zip. Consulta
[`.github/workflows/`](.github/workflows/) y [`CONTRIBUTING.md`](CONTRIBUTING.md).

## Actualizaciones incrementales (VDLU)

VD Dropbear incluye el motor **[VDLiveUpdate](https://github.com/VD171/VDLiveUpdate) (VDLU)** (incorporado en `module/vdlu/`): el módulo se actualiza solo descargando únicamente los archivos que cambiaron (blobs direccionados por contenido + un `manifest.json` firmado), en lugar de volver a descargar el `.zip` completo. Perfil **Hardened**: la firma ed25519 es obligatoria y los downgrades están bloqueados, el `.zip` completo sigue siendo válido como alternativa.

- **Activado por defecto:** comprueba el feed firmado e instala lo que cambió en el arranque (en segundo plano, sin bloquearlo nunca) y cuando abres la WebUI. Los dos interruptores están en la pestaña **Actualizaciones**.
- **LIVE** (sin reinicio): los archivos se reemplazan en el sitio. Un no-op cuando ningún feed es accesible.
- **Estado** en `/data/adb/vddropbear/vdlu/`, fuera del módulo: los ajustes y las descargas sobreviven a un reflasheo, una actualización en curso no.
- **WebUI:** un panel **Actualizaciones** con un toast de progreso y cancelar, una política de red y un modo silencioso.

## Documentación

<!-- vd-docs -->
- **[Wiki](https://github.com/VD171/VD-dropbear/wiki/es-Home)**: la documentación completa, para consultar en línea.
- **[Guía de usuario](https://github.com/VD171/VD-dropbear/wiki/es-USER-GUIDE)**: instalación, claves, contraseñas, conexión, transferencia de archivos, BFU/AFU.
- **[Configuración](https://github.com/VD171/VD-dropbear/wiki/es-CONFIGURATION)**: cada ajuste, con sus valores por defecto.
- **[Arquitectura](https://github.com/VD171/VD-dropbear/wiki/es-ARCHITECTURE)** y **[Estructura de archivos](https://github.com/VD171/VD-dropbear/wiki/es-FILE-STRUCTURE)**: cómo funcionan el módulo y el daemon, y dónde está cada cosa.
- **[Agentes de IA](https://github.com/VD171/VD-dropbear/wiki/es-AI-AGENTS)**: usar un agente autónomo por SSH, con seguridad.
- **[Compilación](https://github.com/VD171/VD-dropbear/wiki/es-BUILDING)**: la compilación y la historia de crypt()/compilación cruzada en Android.
- **[Cómo contribuir](CONTRIBUTING.md)** y **[Seguridad](SECURITY.md)**.
- **[Changelog](CHANGELOG.md)** y **[Código de Conducta](CODE_OF_CONDUCT.md)**.

Cada página de la wiki también está traducida a cada idioma del selector de arriba, las mismas fuentes están en [`docs/`](docs/).
<!-- /vd-docs -->

## Véase también

- **[COPG-VD](https://github.com/VD171/COPG-VD)**: falsificación global de la huella del dispositivo, en todo el dispositivo con alcance por app y una WebUI.
- **[VDBackup](https://github.com/VD171/VD-Backup)**: copia de seguridad y restauración completas de apps y datos con root, controladas por completo desde una WebUI.
- **[VDGoogle](https://github.com/VD171/VD-Google)**: tus servicios de Google (RCS, Wallet, atestaciones de Play Integrity), leídos en tu dispositivo mediante root.
- **[VDInstaller](https://github.com/VD171/VD-Installer)**: un instalador de carga lateral con root sin fricciones para APKs únicos, por lotes y divididos, con un interruptor del verificador de Play Protect y falsificación del origen de instalación.
- **[VDInfos](https://github.com/VD171/VD-Infos)**: un depurador de métodos de dispositivo que lee cada elemento con todos los métodos que pueden leerlo y los compara uno al lado del otro.
- **[VDLiveUpdate](https://github.com/VD171/VDLiveUpdate)**: un motor de autoactualización incremental y sin flasheo, integrado en los módulos de KernelSU, APatch y Magisk.
- **[VDModules](https://github.com/VD171/VD-Modules)**: el hogar y catálogo del ecosistema Android de VD171.
- **[@VictorGabriel7Dev/build.prop](https://github.com/VictorGabriel7Dev/build.prop)**: un conjunto de datos de huellas `build.prop` de Pixel (fork de [@T3SL4](https://github.com/0x11DFE)).
- **[@VictorGabriel7Dev/mtproto-store](https://github.com/VictorGabriel7Dev/mtproto-store)**: usa Telegram como almacén de objetos desde una pequeña CLI de Go.

## Contactos

- https://vd171.ru
- https://vd.priv8.ru
- https://vd171.github.io/VD-Modules/
- **Telegram:** @VD_Priv8 https://t.me/VD_Priv8
- **Channel:** @Priv8_VD https://t.me/Priv8_VD
- **Discord:** @VD.Priv8 https://discord.com/users/1296831918989639721
- **E-mail:** vd.priv8@pm.me
- **XDA-Developers:** @VD171 https://xdaforums.com/m/vd171.4699873/
- **XDA thread:** https://xdaforums.com/t/VD-Dropbear.4808524/
- **GitHub:** @VD171 https://github.com/VD171

## Licencia

El código propio de VD Dropbear es **Apache-2.0**, consulta [LICENSE](LICENSE). El módulo también
incluye binarios de terceros: [Dropbear](https://matt.ucc.asn.au/dropbear/) (estilo MIT), el
`sftp-server` y `scp` de OpenSSH (BSD), y `rsync` (GPL-3.0), cada uno bajo su propia licencia,
consulta [THIRD-PARTY-NOTICES.md](THIRD-PARTY-NOTICES.md), incluido cómo cumplimos la GPL para rsync.
Nuestro código Apache-2.0 no se ve afectado (el binario GPL está meramente agregado, no enlazado).

## Marcas

VD Dropbear es un proyecto independiente y no oficial, sin afiliación ni respaldo de ningún tercero.
"Android" es una marca de Google LLC. "SSH" es una marca registrada de SSH Communications Security.
VD Dropbear se ejecuta por completo en tu dispositivo.

## Etiquetas

`SSH` `Dropbear` `KernelSU` `Magisk` `APatch` `root` `sshd` `remote-access` `openssh-alternative` `Android` `BFU` `VD-dropbear`

---

📣 **Únete al canal para las actualizaciones:** @Priv8_VD https://t.me/Priv8_VD
