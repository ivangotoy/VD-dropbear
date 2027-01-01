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

> **Languages:** [English](../CONFIGURATION.md) · [العربية](../ar/CONFIGURATION.md) · [Čeština](../cs/CONFIGURATION.md) · [Deutsch](../de/CONFIGURATION.md) · [Español](../es/CONFIGURATION.md) · [فارسی](../fa/CONFIGURATION.md) · [Français](../fr/CONFIGURATION.md) · [हिन्दी](../hi/CONFIGURATION.md) · [Bahasa Indonesia](../id/CONFIGURATION.md) · [Italiano](../it/CONFIGURATION.md) · [日本語](../ja/CONFIGURATION.md) · [한국어](../ko/CONFIGURATION.md) · [Nederlands](../nl/CONFIGURATION.md) · [Polski](../pl/CONFIGURATION.md) · Português · [Русский](../ru/CONFIGURATION.md) · [Svenska](../sv/CONFIGURATION.md) · [ไทย](../th/CONFIGURATION.md) · [Türkçe](../tr/CONFIGURATION.md) · [Українська](../uk/CONFIGURATION.md) · [Tiếng Việt](../vi/CONFIGURATION.md) · [中文](../zh/CONFIGURATION.md)

---

# Configuração

As configurações ficam em `/data/adb/vddropbear/config` (semeadas de `module/common/config.default` na
instalação). A **WebUI** edita esse arquivo para você, você também pode editá-lo à mão. Ele é lido
como shell, então use `KEY=value` sem espaços em volta do `=`, e ponha entre aspas um valor que contenha espaços ou `;`. As configurações não são segredo e ficam
no armazenamento criptografado por dispositivo, os segredos (chaves de host, chaves autorizadas, hashes
de senha) ficam no cofre de segredos, nunca aqui.

Aplique as mudanças reiniciando o daemon (a opção **Salvar e reiniciar** da WebUI faz isso). A última
configuração que realmente iniciou fica guardada em `config.good`: quando uma nova não consegue iniciar, a porta, os
binds, a janela de recepção, o tipo de chave de host e o `START_IN_BFU` voltam de lá. Eles podem ser mais abertos
que os novos, então uma permissão de login ou de encaminhamento só continua ligada se as duas configurações a concederem.

## Geral

| Chave | Padrão | Significado |
|-----|---------|---------|
| `ENABLED` | `1` | Permite que o daemon rode. `0` bloqueia qualquer início (boot, Action, WebUI), e aplicá-lo encerra um daemon em execução e suas sessões. |
| `START_IN_BFU` | `0` | `0`: inicia apenas após o primeiro desbloqueio (AFU), os segredos ficam no armazenamento criptografado por credencial (CE). `1`: inicia também antes do primeiro desbloqueio (BFU), os segredos ficam no armazenamento criptografado por dispositivo (DE), legível antes do desbloqueio. Mudar isso na WebUI move os segredos, uma edição à mão não. |
| `PORT` | `2222` | Porta de escuta padrão (portas por bind podem sobrescrevê-la em `LISTEN_ADDRESSES`). |

## Escuta / binds (combináveis)

Qualquer combinação é permitida, os binds selecionados são mesclados. Se você limpar tudo, o VD
Dropbear faz bind no loopback em vez de em todas as interfaces.

| Chave | Padrão | Significado |
|-----|---------|---------|
| `LISTEN_LOOPBACK` | `1` | Escuta em `127.0.0.1` / `::1`. Só com isso ligado, nenhuma outra máquina consegue conectar, mas todo app no dispositivo ainda consegue. |
| `LISTEN_ALL` | `0` | Escuta em todas as interfaces (`0.0.0.0` / `::`), expõe o dispositivo. |
| `LISTEN_IPV4` | `1` | Inclui binds IPv4. |
| `LISTEN_IPV6` | `1` | Inclui binds IPv6. |
| `LISTEN_ADDRESSES` | `""` | Binds específicos adicionais, separados por vírgula: `addr` (usa `PORT`) ou `addr:port`, IPv4 ou IPv6. |

No boot, um endereço que ainda não existe (o Wi-Fi ainda conectando, por exemplo) é vinculado pelo próprio daemon assim que aparece, esteja o daemon esperando por ele para iniciar ou já em execução nos outros endereços. Depois de um início manual, o status mostra os endereços em que ele não conseguiu escutar: reinicie o daemon quando eles existirem. Só os endereços IPv4 são verificados: enquanto o daemon está em execução em outro endereço, um IPv6 ausente não é mostrado nem tentado de novo.

> **SSH por USB (sem wifi, sem ADB).** Ative o **tethering USB** no telefone e adicione o endereço USB dele (veja-o com `ip addr`, versões mais novas do Android o mudam) em `LISTEN_ADDRESSES`, com `LISTEN_ALL` desligado. O daemon fica acessível só pelo cabo, o que costuma ser mais rápido e estável que sem fio para transferências grandes. O bind no endereço é feito quando o daemon inicia, então ative o tethering primeiro e depois use **Salvar e reiniciar**.

## Identidade

| Chave | Padrão | Significado |
|-----|---------|---------|
| `HIDE_IDENT` | `1` | Usa `IDENT_STRING` quando ela é válida. Em todos os outros casos o banner é neutro (`SSH-2.0-ssh`), `0` nunca revela a versão. |
| `IDENT_STRING` | `""` | Uma identidade personalizada: `SSH-2.0-` mais um nome, com menos de 64 caracteres, sem espaço nem outro `-`. Vazia ou inválida usa o padrão neutro. |

## Autenticação

Um login é executado como a conta com a qual você se autentica: **root** por padrão, ou uma conta de menor privilégio (`shell`). As chaves são o padrão e entram somente como root, `shell` precisa de senha. As senhas só valem se você ativá-las.

| Chave | Padrão | Significado |
|-----|---------|---------|
| `PUBKEY_AUTH` | `1` | Permite login por chave pública (lê as chaves autorizadas no cofre de segredos). |
| `PASSWORD_AUTH` | `0` | Permite login por senha. Quando desativado, o daemon é iniciado com a autenticação por senha desabilitada. |
| `MAX_AUTH_TRIES` | `3` | Tentativas malsucedidas permitidas por conexão. `0`, vazio ou inválido significa `3`. |

## Sessão / ambiente

| Chave | Padrão | Significado |
|-----|---------|---------|
| `LOGIN_SHELL` | `""` | Shell de login (caminho absoluto). Vazio usa o padrão da conta. |
| `HOME_DIR` | `/data/adb` | `HOME` e diretório inicial da sessão (caminho absoluto). Vazio usa o home do root (`/`). Só o root consegue entrar no diretório padrão. |
| `PASS_ENV` | `1` | Passa o ambiente de plataforma do daemon (`BOOTCLASSPATH` etc.) às sessões de login, necessário para ferramentas de root-ops executadas via SSH que recorrem ao framework do Android (`am`, `content`, `pm`). |
| `EXTRA_ENV` | `""` | Ambiente extra, `'K=V;K2=V2'` (requer `PASS_ENV` ligado). Uma entrada que não seja `NAME=value` é ignorada. Nomes que começam com `DROPBEAR_` são ignorados. |
| `IDLE_TIMEOUT` | `0` | Desconecta após N segundos ociosos. `0` desativa. |
| `KEEPALIVE` | `0` | Envia um keepalive a cada N segundos. `0` desativa. |
| `RECEIVE_WINDOW` | `""` | Tamanho da janela de recepção do Dropbear. Vazio usa o padrão. |

## Encaminhamento (desativado por padrão)

| Chave | Padrão | Significado |
|-----|---------|---------|
| `ALLOW_LOCAL_FORWARD` | `0` | Permite encaminhamento de porta local (`-L`). |
| `ALLOW_REMOTE_FORWARD` | `0` | Permite encaminhamento de porta remoto (`-R`). |
| `GATEWAY_PORTS` | `0` | Deixa as portas remotas encaminhadas fazerem bind em todas as interfaces (requer `ALLOW_REMOTE_FORWARD`). |

## Chave de host

| Chave | Padrão | Significado |
|-----|---------|---------|
| `HOSTKEY_TYPE` | `ed25519` | Tipo da chave de host: `ed25519` ou `ecdsa`. Gerada no primeiro início dentro do cofre de segredos. |

> **RSA foi removido como tipo de chave de host**: suas assinaturas `ssh-rsa` (SHA-1) legadas são inseguras, e `ed25519` e `ECDSA` são modernas, muito mais fortes e rápidas.

> **Uma chave de host `ecdsa` criada por uma versão anterior à v1.17** veio de um Dropbear com uma falha na forma de gerá-la
> (CVE-2026-146431). Apague `hostkey_ecdsa` do cofre de segredos e reinicie para obter uma nova.

## O cofre de segredos

Não é configurado aqui. É resolvido a partir de `START_IN_BFU`:

- **AFU (padrão):** `/data/misc_ce/0/vddropbear/secret`: criptografado por credencial, disponível
  apenas depois que você desbloqueia o dispositivo.
- **BFU:** `/data/adb/vddropbear/secret`: criptografado por dispositivo, legível antes do primeiro desbloqueio.

Ele guarda a chave de host, o `authorized_keys` e o arquivo de hash `passwd`. Veja
[BUILDING.md](BUILDING.md) para o formato do hash de senha.

## Atualizador

A aba **Atualizações** guarda suas próprias configurações em `/data/adb/vddropbear/vdlu/config`:

| Chave | Padrão | Significado |
|-----|---------|---------|
| `auto_on_webui_open` | `1` | Procura atualizações, e as instala, quando a WebUI é aberta. |
| `auto_on_reboot` | `1` | O mesmo a cada boot, mesmo com o daemon desativado. Com `0`, uma atualização que já espera um reboot ainda é concluída. |
| `silent_update` | `0` | Não mostra a barra de reboot. |
| `boot_retry_interval` | `30` | Segundos entre as tentativas ao iniciar quando não há rede, nenhuma que `net_policy` permita, ou a conexão cai. Após cada pedido que falha, a espera dobra, até 15 minutos, enquanto a rede continuar disponível. |
| `boot_retry_minutes` | `1440` | Por quanto tempo continuar tentando. `0` desativa as novas tentativas. |
| `net_policy` | `any` | Rede permitida para downloads: `any`, `wifi` ou `mobile`. A pequena verificação de nova versão roda em qualquer rede. |
| `source` | o feed público | De onde o feed assinado é lido. |
| `channel` | `stable` | Canal de lançamento do feed. Só existe o `stable`. |
| `profile` | `hardened` | Assinatura obrigatória e downgrades bloqueados. Deixe como está. |

O atualizador nunca altera os próprios arquivos (a pasta `vdlu/` do módulo): um novo motor ou uma nova chave de assinatura só chega com a instalação do `.zip`.
Um novo binário do daemon passa a valer no próximo reinício do daemon.

Defina as duas chaves `auto_` como `0` e o módulo não faz nenhuma requisição de rede, a menos que você aperte um botão.

## Preferências da interface

O idioma, o tema e a escala da interface da WebUI **não** fazem parte desta configuração. São
configurações pessoais de exibição, mantidas pela WebUI no aparelho e escolhidas em **Interface**, na sua aba
**Configurações**, sem efeito sobre o daemon ou o arquivo de configuração. Veja o [guia do usuário](USER-GUIDE.md).

<!-- doc-footer -->

---

> _Esta documentação foi gerada com o Claude (Anthropic) e é mantida por VD171. Correções e melhorias são bem-vindas, veja [CONTRIBUTING.md](CONTRIBUTING.md)._
