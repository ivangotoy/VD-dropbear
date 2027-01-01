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

> **Languages:** [English](../CONFIGURATION.md) · [العربية](../ar/CONFIGURATION.md) · [Čeština](../cs/CONFIGURATION.md) · [Deutsch](../de/CONFIGURATION.md) · Español · [فارسی](../fa/CONFIGURATION.md) · [Français](../fr/CONFIGURATION.md) · [हिन्दी](../hi/CONFIGURATION.md) · [Bahasa Indonesia](../id/CONFIGURATION.md) · [Italiano](../it/CONFIGURATION.md) · [日本語](../ja/CONFIGURATION.md) · [한국어](../ko/CONFIGURATION.md) · [Nederlands](../nl/CONFIGURATION.md) · [Polski](../pl/CONFIGURATION.md) · [Português](../pt/CONFIGURATION.md) · [Русский](../ru/CONFIGURATION.md) · [Svenska](../sv/CONFIGURATION.md) · [ไทย](../th/CONFIGURATION.md) · [Türkçe](../tr/CONFIGURATION.md) · [Українська](../uk/CONFIGURATION.md) · [Tiếng Việt](../vi/CONFIGURATION.md) · [中文](../zh/CONFIGURATION.md)

---

# Configuración

Los ajustes residen en `/data/adb/vddropbear/config` (sembrados desde `module/common/config.default` en
la instalación). La **WebUI** edita este archivo por ti, también puedes editarlo a mano. Se carga
como shell, así que usa `KEY=value` sin espacios alrededor del `=`, y entrecomilla un valor que contenga espacios o `;`. Los ajustes no son secretos y
residen en almacenamiento cifrado por dispositivo, los secretos (claves de host, claves autorizadas, hashes
de contraseñas) residen en el almacén de secretos, nunca aquí.

Aplica los cambios reiniciando el daemon (el **Guardar y reiniciar** de la WebUI hace esto). La última
configuración que arrancó de verdad se guarda en `config.good`: cuando una nueva no puede arrancar, su puerto, sus
binds, la ventana de recepción, el tipo de clave de host y `START_IN_BFU` se recuperan de ahí. Estos pueden ser más
amplios que los nuevos, así que un permiso de inicio de sesión o de reenvío solo sigue activado si ambas
configuraciones lo conceden.

## General

| Clave | Por defecto | Significado |
|-----|---------|---------|
| `ENABLED` | `1` | Permite que el daemon se ejecute. `0` bloquea cualquier inicio (arranque, Action, WebUI), y al aplicarlo se detiene un daemon en ejecución y se cierran sus sesiones. |
| `START_IN_BFU` | `0` | `0`: inicia solo tras el primer desbloqueo (AFU), los secretos permanecen en almacenamiento cifrado por credenciales (CE). `1`: inicia también antes del primer desbloqueo (BFU), los secretos residen en almacenamiento cifrado por dispositivo (DE), legible antes del desbloqueo. Cambiarlo en la WebUI traslada los secretos, una edición a mano no. |
| `PORT` | `2222` | Puerto de escucha por defecto (los puertos por bind pueden anularlo en `LISTEN_ADDRESSES`). |

## Escucha / binds (combinables)

Se permite cualquier combinación, los binds seleccionados se fusionan. Si lo borras todo, VD Dropbear
hace el bind a loopback en lugar de a todas las interfaces.

| Clave | Por defecto | Significado |
|-----|---------|---------|
| `LISTEN_LOOPBACK` | `1` | Escucha en `127.0.0.1` / `::1`. Con solo esto activado, ninguna otra máquina puede conectarse, pero todas las apps del dispositivo sí pueden. |
| `LISTEN_ALL` | `0` | Escucha en todas las interfaces (`0.0.0.0` / `::`), expone el dispositivo. |
| `LISTEN_IPV4` | `1` | Incluye binds IPv4. |
| `LISTEN_IPV6` | `1` | Incluye binds IPv6. |
| `LISTEN_ADDRESSES` | `""` | Binds específicos adicionales, separados por comas: `addr` (usa `PORT`) o `addr:port`, IPv4 o IPv6. |

En el arranque, una dirección que todavía no existe (el Wi-Fi aún conectándose, por ejemplo) la enlaza el propio daemon en cuanto aparece, tanto si el daemon la esperaba para iniciarse como si ya estaba en ejecución en sus otras direcciones. Tras un inicio manual, el estado muestra las direcciones en las que no pudo escuchar: reinicia el daemon cuando existan. Solo se comprueban las direcciones IPv4: mientras el daemon está en ejecución en otra dirección, una IPv6 que falta ni se muestra ni se reintenta.

> **SSH por USB (sin wifi, sin ADB).** Activa el **anclaje USB** del teléfono y añade su dirección USB (mírala con `ip addr`, las versiones más nuevas de Android la cambian) a `LISTEN_ADDRESSES`, con `LISTEN_ALL` desactivado. El daemon queda accesible solo por el cable, lo que suele ser más rápido y estable que la conexión inalámbrica para transferencias grandes. El bind a la dirección se hace al iniciarse el daemon, así que activa primero el anclaje y luego pulsa **Guardar y reiniciar**.

## Identidad

| Clave | Por defecto | Significado |
|-----|---------|---------|
| `HIDE_IDENT` | `1` | Usa `IDENT_STRING` cuando es válida. En todos los demás casos el banner es neutro (`SSH-2.0-ssh`), `0` nunca revela la versión. |
| `IDENT_STRING` | `""` | Una identidad personalizada: `SSH-2.0-` más un nombre, con menos de 64 caracteres, sin espacios ni otro `-`. Si está vacía o no es válida, usa el valor neutro por defecto. |

## Autenticación

Un inicio de sesión se ejecuta como la cuenta con la que te autenticas: **root** de forma predeterminada, o una cuenta de menor privilegio (`shell`). Las claves son lo predeterminado y solo inician sesión como root, `shell` necesita una contraseña. Las contraseñas solo funcionan si las activas.

| Clave | Por defecto | Significado |
|-----|---------|---------|
| `PUBKEY_AUTH` | `1` | Permite el inicio de sesión por clave pública (lee las claves autorizadas del almacén de secretos). |
| `PASSWORD_AUTH` | `0` | Permite el inicio de sesión por contraseña. Cuando está desactivado, el daemon se inicia con la autenticación por contraseña deshabilitada. |
| `MAX_AUTH_TRIES` | `3` | Intentos fallidos permitidos por conexión. `0`, vacío o no válido significa `3`. |

## Sesión / entorno

| Clave | Por defecto | Significado |
|-----|---------|---------|
| `LOGIN_SHELL` | `""` | Shell de inicio de sesión (ruta absoluta). Si está vacía, usa la predeterminada de la cuenta. |
| `HOME_DIR` | `/data/adb` | `HOME` y directorio inicial de la sesión (ruta absoluta). Si está vacío, usa el home de root (`/`). Solo root puede entrar en el predeterminado. |
| `PASS_ENV` | `1` | Pasa el entorno de plataforma del daemon (`BOOTCLASSPATH`, etc.) a las sesiones de inicio, necesario para las herramientas de root-ops ejecutadas por SSH que llaman al framework de Android (`am`, `content`, `pm`). |
| `EXTRA_ENV` | `""` | Entorno adicional, `'K=V;K2=V2'` (requiere `PASS_ENV` activado). Una entrada que no sea `NAME=value` se omite. Los nombres que empiezan por `DROPBEAR_` se ignoran. |
| `IDLE_TIMEOUT` | `0` | Desconecta tras N segundos de inactividad. `0` lo deshabilita. |
| `KEEPALIVE` | `0` | Envía un keepalive cada N segundos. `0` lo deshabilita. |
| `RECEIVE_WINDOW` | `""` | Tamaño de la ventana de recepción de Dropbear. Si está vacío, usa el valor por defecto. |

## Reenvío (desactivado por defecto)

| Clave | Por defecto | Significado |
|-----|---------|---------|
| `ALLOW_LOCAL_FORWARD` | `0` | Permite el reenvío de puertos local (`-L`). |
| `ALLOW_REMOTE_FORWARD` | `0` | Permite el reenvío de puertos remoto (`-R`). |
| `GATEWAY_PORTS` | `0` | Deja que los puertos remotos reenviados hagan bind a todas las interfaces (requiere `ALLOW_REMOTE_FORWARD`). |

## Clave de host

| Clave | Por defecto | Significado |
|-----|---------|---------|
| `HOSTKEY_TYPE` | `ed25519` | Tipo de clave de host: `ed25519` o `ecdsa`. Se genera en el primer inicio dentro del almacén de secretos. |

> **RSA se eliminó como tipo de clave de host**: sus firmas heredadas `ssh-rsa` (SHA-1) son inseguras, y `ed25519` y `ECDSA` son modernas, mucho más fuertes y rápidas.

> **Una clave de host `ecdsa` creada por una versión anterior a la v1.17** proviene de un Dropbear con un fallo en la forma de
> generarla (CVE-2026-146431). Borra `hostkey_ecdsa` del almacén de secretos y reinicia para obtener una nueva.

## El almacén de secretos

No se configura aquí, se resuelve a partir de `START_IN_BFU`:

- **AFU (por defecto):** `/data/misc_ce/0/vddropbear/secret`: cifrado por credenciales, disponible solo
  después de que desbloquees el dispositivo.
- **BFU:** `/data/adb/vddropbear/secret`: cifrado por dispositivo, legible antes del primer desbloqueo.

Contiene la clave de host, `authorized_keys` y el archivo de hashes `passwd`. Consulta
[BUILDING.md](BUILDING.md) para el formato del hash de contraseña.

## Actualizador

La pestaña **Actualizaciones** guarda sus propios ajustes en `/data/adb/vddropbear/vdlu/config`:

| Clave | Por defecto | Significado |
|-----|---------|---------|
| `auto_on_webui_open` | `1` | Busca actualizaciones, y las instala, cuando se abre la WebUI. |
| `auto_on_reboot` | `1` | Lo mismo en cada arranque, incluso con el daemon deshabilitado. Con `0`, una actualización que ya espera un reinicio se completa igualmente. |
| `silent_update` | `0` | No muestra la barra de reinicio. |
| `boot_retry_interval` | `30` | Segundos entre intentos al arrancar cuando no hay red, ninguna que `net_policy` permita, o se corta la conexión. Tras cada petición fallida la espera se duplica, hasta 15 minutos, mientras la red siga disponible. |
| `boot_retry_minutes` | `1440` | Durante cuánto tiempo seguir intentándolo. `0` deshabilita los reintentos. |
| `net_policy` | `any` | Red permitida para las descargas: `any`, `wifi` o `mobile`. La pequeña comprobación de si hay una versión nueva se hace en cualquier red. |
| `source` | el feed público | De dónde se lee el feed firmado. |
| `channel` | `stable` | Canal de publicación del feed. Solo existe `stable`. |
| `profile` | `hardened` | Firma obligatoria y downgrades bloqueados. Déjalo como está. |

El actualizador nunca cambia sus propios archivos (la carpeta `vdlu/` del módulo): un motor nuevo o una clave de firma nueva solo llega al instalar el `.zip`.
Un binario nuevo del daemon surte efecto en el próximo reinicio del daemon.

Pon las dos claves `auto_` a `0` y el módulo no hace ninguna petición de red salvo que pulses un botón.

## Preferencias de la interfaz

El idioma, el tema y la escala de la interfaz de la WebUI **no** forman parte de esta configuración.
Son ajustes de visualización personales, que la WebUI guarda en el dispositivo y se eligen en
**Interfaz**, dentro de su pestaña **Ajustes**, sin efecto en el daemon ni en el archivo de configuración. Consulta la
[guía del usuario](USER-GUIDE.md).

<!-- doc-footer -->

---

> _Esta documentación se generó con Claude (Anthropic) y la mantiene VD171. Las correcciones y mejoras son bienvenidas, consulta [CONTRIBUTING.md](CONTRIBUTING.md)._
