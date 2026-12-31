<!--
  ======================================================================
   VD Dropbear  ::  standalone, configurable rooted SSH daemon
   A private SSH server for KernelSU/APatch/Magisk. No invasive ADB exposure.
   User guide.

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

> **Languages:** [English](../USER-GUIDE.md) · [العربية](../ar/USER-GUIDE.md) · [Čeština](../cs/USER-GUIDE.md) · [Deutsch](../de/USER-GUIDE.md) · Español · [فارسی](../fa/USER-GUIDE.md) · [Français](../fr/USER-GUIDE.md) · [हिन्दी](../hi/USER-GUIDE.md) · [Bahasa Indonesia](../id/USER-GUIDE.md) · [Italiano](../it/USER-GUIDE.md) · [日本語](../ja/USER-GUIDE.md) · [한국어](../ko/USER-GUIDE.md) · [Nederlands](../nl/USER-GUIDE.md) · [Polski](../pl/USER-GUIDE.md) · [Português](../pt/USER-GUIDE.md) · [Русский](../ru/USER-GUIDE.md) · [Svenska](../sv/USER-GUIDE.md) · [ไทย](../th/USER-GUIDE.md) · [Türkçe](../tr/USER-GUIDE.md) · [Українська](../uk/USER-GUIDE.md) · [Tiếng Việt](../vi/USER-GUIDE.md) · [中文](../zh/USER-GUIDE.md)

---

# Guía del usuario

VD Dropbear le da a tu dispositivo rooteado un servidor SSH privado. Esta guía te lleva desde la
instalación hasta una conexión en funcionamiento, incluida la transferencia de archivos y el modo antes
del primer desbloqueo (BFU).

> **Un inicio de sesión es por defecto una shell root completa.** Prefiere las claves a las contraseñas, haz el
> bind solo a redes en las que confíes y nunca expongas el puerto a la Internet abierta sin un motivo.

## 1. Instalar

Flashea el zip del módulo en el gestor de **KernelSU**, **APatch** o **Magisk** (o desde una shell con
`ksud module install` / `apd module install`) y reinicia, que es cuando el gestor lo activa. Luego
abre la **WebUI** del módulo. Magisk no tiene WebUI propia: abre la página con una app que aloje WebUIs de módulos,
como KsuWebUIStandalone o WebUI X.

## 2. Añadir una clave (recomendado)

En la WebUI, bajo **Claves autorizadas**, pega tu clave pública (`ssh-ed25519 AAAA... you@host`) y pulsa
**Añadir clave**. Las claves son lo predeterminado y la forma más segura de entrar.

Para generar una clave en tu ordenador, si no tienes una:

```sh
ssh-keygen -t ed25519 -C "you@host"
cat ~/.ssh/id_ed25519.pub     # pega esto en la WebUI
```

## 3. O establecer una contraseña

El inicio de sesión por contraseña está desactivado por defecto (un inicio de sesión es root por defecto, así que
se prefieren las claves). Para activarlo, enciende **Inicio de sesión con contraseña** en los ajustes, luego bajo
**Cuentas con contraseña** establece una contraseña para el usuario de inicio de sesión. El hash se calcula
en tu navegador con PBKDF2, la contraseña en sí nunca sale de la página.

## 4. Elegir un puerto y dónde escuchar

Bajo **Ajustes**, establece el **Puerto** y elige los binds. Por defecto VD Dropbear escucha solo en
**loopback**, al que ninguna otra máquina puede llegar. Para tu LAN o una VPN, añade la dirección que el dispositivo tiene en ella a **Binds adicionales**. Evita
**Escuchar en todas las interfaces** salvo que entiendas la exposición que supone.

Pulsa **Guardar y reiniciar** para aplicar. Las sesiones SSH abiertas sobreviven a un reinicio. Si el daemon no puede
arrancar con el puerto o las direcciones nuevos, vuelve a escuchar en los últimos que funcionaron, con las opciones
de contraseña y de reenvío más estrictas entre las antiguas y las nuevas, y la WebUI te lo indica.

## 5. Conectar

```sh
ssh -p 2222 root@<device-ip>
sftp -P 2222 root@<device-ip>
scp -P 2222 file root@<device-ip>:/sdcard/
rsync -e 'ssh -p 2222' -av ./dir/ root@<device-ip>:/sdcard/dir/
```

`sftp-server`, `scp` y `rsync` vienen incluidos, así que SFTP, `sshfs`, los clientes gráficos y las
copias de seguridad funcionan todos sobre la misma conexión.

### Conectar por USB (sin wifi, sin ADB)

Para transferencias más rápidas y estables, sin ninguna red de por medio, llega al daemon por el cable USB usando **anclaje USB**, sin ADB ni depuración USB:

1. Conecta el cable y, en el teléfono, activa el **anclaje USB** (Ajustes -> Red -> Punto de acceso y anclaje).
2. El teléfono entra en una pequeña red solo de USB. Averigua su dirección con `ip addr`: las versiones más antiguas de Android usan siempre `192.168.42.129`, las más nuevas eligen otra cada vez.
3. Con el anclaje aún activo, vuelve al paso 4 de arriba, añade esa dirección al campo **Binds adicionales** (`LISTEN_ADDRESSES`) y deja **todas las interfaces** desactivado, para que el daemon responda solo por el cable.

Luego conéctate a la dirección USB en lugar de la inalámbrica:

```sh
ssh -p 2222 root@192.168.42.129
scp -P 2222 file root@192.168.42.129:/sdcard/
```

Sustituye `192.168.42.129` por la dirección que muestra tu dispositivo.


## 6. Antes del primer desbloqueo (BFU)

Por defecto el daemon se inicia solo **después** de que desbloquees el dispositivo una vez (AFU), porque
sus secretos residen en almacenamiento cifrado por credenciales. Esa protección necesita un PIN, un patrón o una contraseña en la pantalla de bloqueo. Si necesitas SSH **antes** del primer
desbloqueo (por ejemplo, para desbloquear un dispositivo de forma remota tras un reinicio), activa
**Iniciar antes del primer desbloqueo (BFU)**. La WebUI traslada entonces las claves, las contraseñas y la
clave de host al almacenamiento cifrado por dispositivo, que es legible antes del desbloqueo: un compromiso
deliberado y documentado. Al desactivarlo, vuelven a su sitio. Consulta
[Modelo de seguridad](../../README.es.md#modelo-de-seguridad) en el README.

## 7. Controlar el daemon

- **WebUI:** **Iniciar**, **Reiniciar** (las sesiones abiertas sobreviven), **Detener** (también las cierra) y estado en vivo (en ejecución, PID, puerto, modo, huella de la clave de host).
- **Botón Action del gestor:** inicia el daemon o, si ya está en ejecución, informa de su estado.
- También se inicia automáticamente en el arranque (salvo que lo deshabilites).

## 8. Personaliza la interfaz

La sección **Interfaz**, en la parte superior de **Ajustes**, adapta la WebUI a ti sin tocar el daemon:

- **Idioma.** Elige entre 22 idiomas. El diseño sigue automáticamente las escrituras de derecha a
  izquierda (árabe, persa).
- **Tema.** Cambia entre **Sistema** (sigue al dispositivo), **Oscuro** y **Claro**.
- **Escala de la interfaz.** Agranda o reduce toda la interfaz para adaptarla a tu pantalla.

Cada elección se guarda en el dispositivo y se aplica la próxima vez que abras la WebUI. Nada de esto
cambia cómo se ejecuta el daemon SSH.

## 9. Actualizaciones

El módulo se actualiza solo desde un feed firmado, y esto viene **activado por defecto**: comprueba e instala en
el arranque y cuando abres la WebUI. La pestaña **Actualizaciones** tiene los dos interruptores, una
comprobación manual, una política de red (cualquiera, solo Wi-Fi, solo móvil) y un modo silencioso. Consulta la
[Configuración](CONFIGURATION.md) para ver todas las claves.

## Resolución de problemas

- **No arranca.** Revisa `/data/adb/vddropbear/state/daemon.log`. Asegúrate de que **Activado** esté
  activado y de que se haya podido generar una clave de host. Si las direcciones en las que escucha aún no existen en el arranque, se inicia solo en cuanto aparece una.
- **Clave rechazada.** Confirma que la línea de la clave pública es exactamente la que ofrece tu cliente,
  y que el nombre de usuario es `root`: el inicio de sesión por clave funciona solo para root.
- **No puedo conectar desde otra máquina.** Probablemente sigues con el bind solo a loopback: añade
  la dirección del dispositivo a **Binds adicionales** y pulsa **Guardar y reiniciar**.
- **SFTP/scp falla pero la shell funciona.** Las herramientas de transferencia de archivos se compilan para Android 9 y
  posteriores. También funcionan para `shell` y `system`: una sesión así empieza en `/` y usa rutas completas. El estado de la WebUI muestra la ABI detectada.

<!-- doc-footer -->

---

> _Esta documentación se generó con Claude (Anthropic) y la mantiene VD171. Las correcciones y mejoras son bienvenidas, consulta [CONTRIBUTING.md](CONTRIBUTING.md)._
