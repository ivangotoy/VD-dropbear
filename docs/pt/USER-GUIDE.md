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

> **Languages:** [English](../USER-GUIDE.md) · [العربية](../ar/USER-GUIDE.md) · [Čeština](../cs/USER-GUIDE.md) · [Deutsch](../de/USER-GUIDE.md) · [Español](../es/USER-GUIDE.md) · [فارسی](../fa/USER-GUIDE.md) · [Français](../fr/USER-GUIDE.md) · [हिन्दी](../hi/USER-GUIDE.md) · [Bahasa Indonesia](../id/USER-GUIDE.md) · [Italiano](../it/USER-GUIDE.md) · [日本語](../ja/USER-GUIDE.md) · [한국어](../ko/USER-GUIDE.md) · [Nederlands](../nl/USER-GUIDE.md) · [Polski](../pl/USER-GUIDE.md) · Português · [Русский](../ru/USER-GUIDE.md) · [Svenska](../sv/USER-GUIDE.md) · [ไทย](../th/USER-GUIDE.md) · [Türkçe](../tr/USER-GUIDE.md) · [Українська](../uk/USER-GUIDE.md) · [Tiếng Việt](../vi/USER-GUIDE.md) · [中文](../zh/USER-GUIDE.md)

---

# Guia do usuário

O VD Dropbear dá ao seu dispositivo com root um servidor SSH privado. Este guia leva você da instalação
até uma conexão funcionando, incluindo transferência de arquivos e o modo antes do primeiro desbloqueio
(BFU).

> **Um login resulta, por padrão, em um shell root completo.** Prefira chaves a senhas, faça bind apenas em redes
> em que você confia e nunca exponha a porta à Internet aberta sem motivo.

## 1. Instalar

Instale o zip do módulo no gerenciador **KernelSU**, **APatch** ou **Magisk** (ou por um shell com
`ksud module install` / `apd module install`) e reinicie o aparelho, que é quando o gerenciador ativa o módulo. Depois
abra a **WebUI** do módulo. O Magisk não tem WebUI própria: abra a página com um app que hospede WebUIs de
módulos, como o KsuWebUIStandalone ou o WebUI X.

## 2. Adicionar uma chave (recomendado)

Na WebUI, em **Chaves autorizadas**, cole a sua chave pública (`ssh-ed25519 AAAA... you@host`) e
pressione **Adicionar chave**. As chaves são o padrão e a forma mais segura de entrar.

Para gerar uma chave no seu computador, caso não tenha uma:

```sh
ssh-keygen -t ed25519 -C "you@host"
cat ~/.ssh/id_ed25519.pub     # cole isto na WebUI
```

## 3. Ou definir uma senha

O login por senha é desativado por padrão (um login é root por padrão, então as chaves são preferíveis). Para
ativá-lo, ligue **Login por senha** nas configurações e, em **Contas com senha**, defina uma senha para
o usuário de login. O hash é calculado no seu navegador com PBKDF2, a senha em si nunca sai da página.

## 4. Escolher uma porta e onde escutar

Em **Configurações**, defina a **Porta** e escolha os binds. Por padrão o VD Dropbear escuta apenas no
**loopback**, que nenhuma outra máquina alcança. Para a sua LAN ou uma VPN, adicione o endereço do dispositivo nela em **Vínculos extras**.
Evite **Escutar em todas as interfaces**, a menos que compreenda a exposição.

Pressione **Salvar e reiniciar** para aplicar. As sessões SSH abertas sobrevivem a um reinício. Se o daemon não conseguir iniciar com
a nova porta ou os novos endereços, ele volta a escutar nos últimos que funcionaram, com as opções de senha e de
encaminhamento mais restritivas entre as antigas e as novas, e a WebUI avisa.

## 5. Conectar

```sh
ssh -p 2222 root@<device-ip>
sftp -P 2222 root@<device-ip>
scp -P 2222 file root@<device-ip>:/sdcard/
rsync -e 'ssh -p 2222' -av ./dir/ root@<device-ip>:/sdcard/dir/
```

`sftp-server`, `scp` e `rsync` estão incluídos, então SFTP, `sshfs`, clientes gráficos e backups
funcionam todos pela mesma conexão.

### Conectar por USB (sem wifi, sem ADB)

Para transferências mais rápidas e estáveis, sem rede nenhuma no caminho, alcance o daemon pelo cabo USB usando **tethering USB**, sem ADB nem depuração USB:

1. Conecte o cabo e, no telefone, ative o **tethering USB** (Configurações -> Rede -> Ponto de acesso e tethering).
2. O telefone entra numa pequena rede só de USB. Descubra o endereço dele com `ip addr`: versões mais antigas do Android sempre usam `192.168.42.129`, as mais novas escolhem outro a cada vez.
3. Com o tethering ainda ativo, volte ao passo 4 acima e adicione esse endereço ao campo **Vínculos extras** (`LISTEN_ADDRESSES`) e deixe **todas as interfaces** desligado, para o daemon responder só pelo cabo.

Então conecte no endereço USB em vez do sem fio:

```sh
ssh -p 2222 root@192.168.42.129
scp -P 2222 file root@192.168.42.129:/sdcard/
```

Troque `192.168.42.129` pelo endereço que o seu aparelho mostra.


## 6. Antes do primeiro desbloqueio (BFU)

Por padrão, o daemon inicia apenas **depois** que você desbloqueia o dispositivo uma vez (AFU), porque
seus segredos ficam no armazenamento criptografado por credencial. Essa proteção exige um PIN, padrão ou senha na tela de bloqueio. Se você precisar de SSH **antes** do
primeiro desbloqueio (por exemplo, para desbloquear um dispositivo remotamente após um reboot), ligue
**Iniciar antes do primeiro desbloqueio (BFU)**. A WebUI então move as chaves, as senhas e a chave de host para o
armazenamento criptografado por dispositivo, que é legível antes do desbloqueio: um trade-off deliberado e
documentado. Ao desligar, ela os move de volta. Veja [Modelo de segurança](../../README.pt.md#modelo-de-segurança) no README.

## 7. Controlando o daemon

- **WebUI:** **Iniciar**, **Reiniciar** (as sessões abertas sobrevivem), **Parar** (encerra-as também) e status ao vivo (em execução, PID, porta, modo, impressão
  digital da chave de host).
- **Botão Action do gerenciador:** inicia o daemon ou, se ele já estiver em execução, informa o status.
- Ele também inicia automaticamente no boot (a menos que você desative).

## 8. Personalize a interface

A seção **Interface**, no topo de **Configurações**, ajusta a WebUI a você sem mexer no daemon:

- **Idioma.** Escolha entre 22 idiomas. O layout acompanha automaticamente as escritas da direita para
  a esquerda (árabe, persa).
- **Tema.** Alterne entre **Sistema** (acompanha o aparelho), **Escuro** e **Claro**.
- **Escala da interface.** Deixe a interface inteira maior ou menor para combinar com a sua tela.

Cada escolha é guardada no aparelho e aplicada na próxima vez que você abrir a WebUI. Nada disso muda
como o daemon SSH funciona.

## 9. Atualizações

O módulo se atualiza sozinho a partir de um feed assinado, e isso vem **ligado por padrão**: ele procura e
instala no boot e quando você abre a WebUI. A aba **Atualizações** tem os dois interruptores, uma verificação
manual, uma política de rede (qualquer, só Wi-Fi, só móvel) e um modo silencioso. Veja a
[Configuração](CONFIGURATION.md) para todas as chaves.

## Solução de problemas

- **Não inicia.** Verifique `/data/adb/vddropbear/state/daemon.log`. Certifique-se de que **Ativado**
  está ligado e de que uma chave de host pôde ser gerada. Se os endereços em que ele escuta ainda não existirem no boot, ele inicia sozinho assim que um aparecer.
- **Chave rejeitada.** Confirme que a linha da chave pública está exatamente como o seu cliente a
  oferece e que o nome de usuário é `root`: o login por chave funciona somente para root.
- **Não consigo conectar de outra máquina.** Você provavelmente ainda está vinculado apenas ao loopback.
  Adicione o endereço do dispositivo em **Vínculos extras** e pressione **Salvar e reiniciar**.
- **SFTP/scp falha, mas o shell funciona.** As ferramentas de transferência de arquivos são compiladas para Android 9 e mais
  novos. Elas também funcionam para `shell` e `system`: uma sessão assim começa em `/` e usa caminhos completos. O status da WebUI mostra a ABI detectada.

<!-- doc-footer -->

---

> _Esta documentação foi gerada com o Claude (Anthropic) e é mantida por VD171. Correções e melhorias são bem-vindas, veja [CONTRIBUTING.md](CONTRIBUTING.md)._
