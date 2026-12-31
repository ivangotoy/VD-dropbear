<!--
  ======================================================================
   VD Dropbear  ::  standalone, configurable rooted SSH daemon
   A private SSH server for KernelSU/APatch/Magisk. No invasive ADB exposure.
   Architecture.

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

> **Languages:** [English](../ARCHITECTURE.md) · [العربية](../ar/ARCHITECTURE.md) · [Čeština](../cs/ARCHITECTURE.md) · [Deutsch](../de/ARCHITECTURE.md) · Español · [فارسی](../fa/ARCHITECTURE.md) · [Français](../fr/ARCHITECTURE.md) · [हिन्दी](../hi/ARCHITECTURE.md) · [Bahasa Indonesia](../id/ARCHITECTURE.md) · [Italiano](../it/ARCHITECTURE.md) · [日本語](../ja/ARCHITECTURE.md) · [한국어](../ko/ARCHITECTURE.md) · [Nederlands](../nl/ARCHITECTURE.md) · [Polski](../pl/ARCHITECTURE.md) · [Português](../pt/ARCHITECTURE.md) · [Русский](../ru/ARCHITECTURE.md) · [Svenska](../sv/ARCHITECTURE.md) · [ไทย](../th/ARCHITECTURE.md) · [Türkçe](../tr/ARCHITECTURE.md) · [Українська](../uk/ARCHITECTURE.md) · [Tiếng Việt](../vi/ARCHITECTURE.md) · [中文](../zh/ARCHITECTURE.md)

---

# Arquitectura

VD Dropbear es un módulo de KernelSU / APatch / Magisk que ejecuta exactamente un daemon SSH Dropbear,
gobernado por completo mediante configuración. Nada del servidor SSH está fijado en el código para un
dispositivo concreto, todo lo específico es configuración en tiempo de ejecución o un secreto.

## Piezas

- `module/common/vddropbear.sh`, la biblioteca central: carga la configuración (con valores por
  defecto integrados y seguros), resuelve el almacén de secretos, garantiza una clave de host, construye el
  vector de argumentos de Dropbear y gestiona una única instancia del daemon (start / stop / status /
  restart).
- `module/service.sh`: punto de entrada en el arranque. Respeta la política de inicio BFU/AFU, en modo
  AFU espera a que se desbloquee el almacenamiento cifrado por credenciales sin bloquear el arranque.
- `module/action.sh`, el botón **Action** del gestor: inicia el daemon o, si ya está en ejecución, informa de su estado. Nunca lee stdin y separa el
  daemon en su propia sesión, de modo que el gestor no se queda colgado.
- `module/common/vddb-webui.sh` + `module/webroot/index.html`: el backend y la página de la WebUI.
- `patches/`: parches pequeños y auditables aplicados a Dropbear upstream en tiempo de compilación.
- `scripts/build.sh`, `scripts/build-bundles.sh`: la compilación. `.github/workflows/release.yml`: un
  dispatch manual que reconstruye los binarios, demuestra que coinciden con los commiteados, empaqueta el árbol en
  un zip y publica la release. Esa es la release del upstream; las releases de este fork salen de `.forgejo/module-ci.sh` y `.forgejo/module-ci.conf`, los workflows de GitHub no se ejecutan aquí.

## Ciclo de vida del daemon (una sola instancia)

`vddb_start` carga la configuración, garantiza que exista una clave de host, detiene
cualquier listener en marcha, lanza un único daemon y espera a que esté activo. Cada sesión abierta es un fork
del listener con el mismo nombre de proceso, así que el listener se identifica por su archivo de pid. Un reinicio
reemplaza solo el listener y las sesiones abiertas sobreviven, mientras que `vddb_stop_all` (el **Detener** de la
WebUI, o `ENABLED=0`) también las cierra. Cuando una configuración que nunca llegó a arrancar falla, el daemon se inicia de nuevo con los ajustes de arranque de la
última que funcionó (`config.good`), tanto en el arranque como desde Action y desde la WebUI. El binario se distribuye como `vddropbear`, de modo que su
nombre de proceso coincide exactamente con `pgrep -x` (el `mksh` de Android no tiene `exec -a`). Se
lanza con `setsid` para que se separe del grupo de procesos de quien lo invoca: eso es lo que evita
que el botón Action del gestor se bloquee.

`setsid` nunca cubrió los cgroups, y esa carencia fue una regresión real: el botón Action y la WebUI
corren dentro de la app del gestor, así que un daemon arrancado desde cualquiera de los dos heredaba
el freezer cgroup de la app (`/apps/uid_<uid>/pid_<pid>`). El `CachedAppOptimizer` de Android congela
ese cgroup en cuanto cachea la app, y el daemon queda congelado con él mientras aún retiene su socket
de escucha. Las conexiones TCP siguen completándose porque el backlog vive en el kernel, pero nada
llama a `accept()`, de modo que los clientes se quedan colgados en
"Connection established ... Local version string" sin error en ninguno de los dos lados, y
`/proc/<pid>/wchan` muestra `do_freezer_trap` en lugar de `do_select`. Ahora `vddb_escape_freezer`
mueve la shell que hace el spawn al cgroup raíz (que el freezer nunca toca) antes del fork, de forma
que el daemon hereda esa salida. Es un no-op en el arranque (ya está en `/`) y en plataformas sin
freezer, no "simplifiques" el spawn de vuelta a un `setsid` pelado.

Un inicio en el arranque que falla, o que deja sin enlazar una dirección de `LISTEN_ADDRESSES`, se reintenta en segundo plano, cada vez con menos frecuencia, hasta que todas las direcciones están enlazadas o alguien detiene el daemon. Las direcciones IPv6 no se comprueban. Los inicios y las paradas nunca se solapan: un único bloqueo pone en fila el reintento del arranque, el botón Action y la WebUI. El registro del daemon se recorta a su parte más reciente cuando supera 1 MiB.

## El almacén de secretos (CE vs DE, BFU vs AFU)

Los ajustes no son secretos y residen en almacenamiento cifrado por dispositivo
(`/data/adb/vddropbear`), legible en el arranque. Los secretos (clave de host, `authorized_keys`, hashes de
contraseñas) residen por defecto en almacenamiento **cifrado por credenciales**
(`/data/misc_ce/0/vddropbear`), que solo se desbloquea tras autenticarse el usuario. Activar
`START_IN_BFU` mueve los secretos al almacenamiento cifrado por dispositivo para que el daemon pueda
ejecutarse antes del primer desbloqueo, a costa de que esos secretos sean legibles antes. Cuando la
WebUI cambia este ajuste, lleva los secretos al nuevo almacén y elimina la copia antigua.

## El conjunto de parches

El servidor SSH se mantiene como Dropbear upstream, nuestros cambios son unos pocos parches revisables
(consulta [patches/README.md](../../patches/README.md)):

- un banner de identidad neutro y configurable en tiempo de ejecución;
- `authorized_keys` leído desde una ruta fijada por el entorno (para que las claves vivan en el almacén
  de secretos);
- autenticación por contraseña contra un archivo de hash PBKDF2 en lugar de la función `crypt()`/shadow
  del sistema, de la que Android carece (consulta [BUILDING.md](BUILDING.md));
- un parche de home de sesión y shell de inicio de sesión para que `HOME_DIR` y `LOGIN_SHELL` surtan
  efecto (bionic no tiene `/etc/passwd`, así que sin él el home y la shell de root quedaban fijos);
- `/system/bin/sh` aceptada como shell de inicio de sesión en Android, que no tiene `/etc/shells`;
- una `\"` escapada dentro de `command="..."` en `authorized_keys` ya no termina la lista de opciones;
- la carpeta de las herramientas incluidas, entregada como descriptor abierto a una sesión que no es root y que no puede entrar en `/data/adb`.

## La WebUI

Una página estática en la WebUI del gestor (KernelSU / APatch / WebUI-X). Gobierna
`module/common/vddb-webui.sh` a través del puente `ksu.exec`: estado, start/stop/restart, lectura y
escritura de la configuración, y gestión de claves y cuentas con contraseña. Los datos cruzan el
puente codificados en base64 o entrecomillados para la shell, de modo que la shell nunca los interpreta, los hashes de contraseña se
calculan en el navegador con WebCrypto, así que la contraseña en texto claro nunca sale de la página.

<!-- doc-footer -->

---

> _Esta documentación se generó con Claude (Anthropic) y la mantiene VD171. Las correcciones y mejoras son bienvenidas, consulta [CONTRIBUTING.md](CONTRIBUTING.md)._
