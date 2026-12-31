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
  <a href="https://github.com/VD171/VD-dropbear/wiki/pt-Home">Wiki</a> ·
  <a href="https://github.com/VD171/VD-dropbear/wiki/pt-USER-GUIDE">Guia do usuário</a> ·
  <a href="https://github.com/VD171/VD-dropbear/wiki/pt-CONFIGURATION">Configuração</a> ·
  <a href="https://github.com/VD171/VD-dropbear/wiki/pt-ARCHITECTURE">Arquitetura</a> ·
  <a href="https://github.com/VD171/VD-dropbear/wiki/pt-AI-AGENTS">Agentes de IA</a> ·
  <a href="CHANGELOG.md">Changelog</a> ·
  <a href="https://xdaforums.com/t/VD-Dropbear.4808524/">XDA thread</a>
</p>

> **Languages:** [English](README.md) · [العربية](README.ar.md) · [Čeština](README.cs.md) · [Deutsch](README.de.md) · [Español](README.es.md) · [فارسی](README.fa.md) · [Français](README.fr.md) · [हिन्दी](README.hi.md) · [Bahasa Indonesia](README.id.md) · [Italiano](README.it.md) · [日本語](README.ja.md) · [한국어](README.ko.md) · [Nederlands](README.nl.md) · [Polski](README.pl.md) · Português · [Русский](README.ru.md) · [Svenska](README.sv.md) · [ไทย](README.th.md) · [Türkçe](README.tr.md) · [Українська](README.uk.md) · [Tiếng Việt](README.vi.md) · [中文](README.zh.md)

Um **servidor SSH [Dropbear](https://matt.ucc.asn.au/dropbear/) independente e totalmente configurável**,
empacotado como módulo KernelSU / APatch / Magisk. Ele sobe por conta própria e não depende de nenhum outro módulo.

> ⚠️ **Por padrão, um login dá um shell ROOT completo.** Trate isso como as chaves do
> aparelho: prefira chaves públicas a senhas e mantenha a porta fora da Internet pública.

## Capturas de tela

<p align="center">
  <img src="screenshots/status.png" width="24%" alt="Status"> <img src="screenshots/settings.png" width="24%" alt="Settings"> <img src="screenshots/keys.png" width="24%" alt="Keys"> <img src="screenshots/passwords.png" width="24%" alt="Passwords">
</p>

## Por quê

A maneira nativa do Android de obter um shell no próprio celular é o ADB (depuração USB), e ligá-lo é
invasivo e se expõe sozinho. `adb_enabled` e `development_settings_enabled` são configurações legíveis por
qualquer um: qualquer app, SDK ou biblioteca antifraude / RASP consegue lê-las, a conexão fica registrada e
não existe forma suportada de esconder que o ADB está, ou já esteve, ativado. Essa exposição te acompanha
mesmo num celular de fábrica, sem root: para conseguir um shell, você precisa anunciá-lo.

O VD Dropbear é a alternativa privada. Num aparelho com root, ele te dá um servidor SSH de verdade: shell
root, SFTP e rsync pela rede, sem o tell do `adb_enabled`, sem flag de depuração USB, com um banner
que oculta a versão e credenciais sob o seu controle. Seu acesso continua sendo seu, em vez de uma
flag "estou sendo depurado", legível globalmente, que qualquer coisa no aparelho pode ler.

## Recursos

- **Um daemon, sempre.** Ele inicia no boot e pelo botão **Action** do gerenciador, e você pode
  **iniciar / parar / reiniciar** pela WebUI a qualquer momento, nunca mais de uma instância.
- **Tudo é configurável** pela WebUI (ou por `/data/adb/vddropbear/config`):
  - porta, e bind em loopback / todas / IPv4 / IPv6 / endereços específicos
  - **iniciar antes do primeiro desbloqueio (BFU) ou só depois dele (AFU)**, um único interruptor
  - autenticação por chave pública e/ou senha, número máximo de tentativas de autenticação
  - shell de login, `HOME`, ambiente extra
  - tempo limite de inatividade, keepalive, janela de recepção
  - encaminhamento de portas local / remoto e gateway ports (tudo **desligado** por padrão)
  - tipo de chave de host (ed25519 / ecdsa)
- **Banner de versão oculto.** O protocolo SSH exige *um* banner, então ele não pode ser removido, mas o VD
  Dropbear o substitui por um que não revela nem o servidor nem a versão. A troca de chaves ainda permite
  perceber que é um Dropbear, então isso oculta a versão, não o software.
- **Segredos armazenados com bom senso** (veja [Modelo de segurança](#modelo-de-segurança)).
- **Traga suas próprias credenciais.** Adicione chaves autorizadas e contas com senha. Um login roda como a
  conta com que você se autentica: **root** por padrão, ou uma conta Android de menor privilégio (`shell`,
  `system`) com senha. O login por chave funciona somente para root. A WebUI pede uma senha de pelo menos 12 caracteres e nunca a armazena em texto puro.
- **Transferência e sincronização de arquivos embutidas.** O pacote inclui `sftp-server`, `scp` e `rsync`,
  então SFTP, sshfs, clientes gráficos e backups funcionam todos pela mesma conexão.
- **SSH por USB, sem ADB.** Ative o tethering USB e faça o bind do daemon no endereço USB: a mesma sessão pelo cabo, mais rápida e estável que o wifi para transferências grandes.
- **Todo aparelho e emulador.** `arm64-v8a`, `armeabi-v7a`, `x86`, `x86_64`. O daemon é compilado para Android 7.0 e mais novos, as ferramentas de transferência de arquivos para Android 9.
- **WebUI localizada e com temas.** A interface fala 22 idiomas (reconhece a escrita da direita para
  a esquerda no árabe e no persa), com os temas **Sistema / Escuro / Claro** e uma escala da interface
  ajustável. Cada escolha é lembrada no aparelho, tudo em **Interface**, na aba **Configurações**.

## Agentes de IA

Um endpoint SSH permanente transforma seu celular em algo que um **agente de IA autônomo pode operar
diretamente**. Qualquer agente capaz de conduzir um shell ou uma conexão SSH (Claude Code, aider, um script
com um LLM no loop, sua própria automação) ganha uma sessão root de verdade no aparelho, pela rede, sem cabo
USB e sem nenhuma das flags de depuração do ADB que se expõem sozinhas. O agente vê um shell comum, no estilo
Linux, e pode:

- ler e editar arquivos, alternar configurações e gerenciar módulos, pacotes e serviços;
- triar logs, puxar artefatos e rodar diagnósticos ou forense sob demanda;
- mover e sincronizar arquivos nos dois sentidos via `scp` / `sftp` / `rsync`, para backups, migrações ou provisionamento;
- comandar uma frota inteira de aparelhos com root de um só lugar, cada um alcançável pela sua própria chave.

Como o projeto é feito para ser **amigável a IA** (um arquivo de configuração documentado, um
[contrato de env](patches/README.md) de runtime explícito, caminhos previsíveis e status em texto puro), um
agente consegue descobrir como usá-lo sem ter que adivinhar.

> **Root por padrão, então trate como root.** Um login padrão entra como root, e você também pode entrar como
> uma conta de menor privilégio (`shell`, `system`), veja o aviso abaixo. Quando entregar o acesso a um agente,
> dê a ele uma credencial própria (não a sua chave pessoal) e restrinja os binds às redes em que você confia
> (um endereço de VPN, ou o loopback quando o agente roda no próprio aparelho, nunca a internet aberta). Para limitar o alcance dele, aponte-o para uma conta de menor
> privilégio como `shell`, que precisa do login por senha. Caso contrário, mantenha a autenticação por senha
> desligada. Remover uma chave bloqueia novos logins, e **Parar** na WebUI também encerra todas as sessões abertas.

## Instalação

Instale o zip do módulo no gerenciador do KernelSU, APatch ou Magisk (ou pela linha de comando com
`ksud module install` / `apd module install`) e reinicie o aparelho, que é quando o gerenciador ativa o módulo. Depois abra a
**WebUI** dele, defina a porta e adicione suas chaves. O Magisk não tem WebUI própria: abra a página com um app que
hospede WebUIs de módulos, como o KsuWebUIStandalone ou o WebUI X.

## Modelo de segurança

### Onde os segredos vivem: BFU vs AFU

`/data/adb` é armazenamento **criptografado por dispositivo (DE)**: ele é descriptografado *antes* de o usuário desbloquear
o celular (Before First Unlock), então qualquer coisa ali é legível antes do desbloqueio. `/data/misc_ce` é
**criptografado por credencial (CE)**: o Android o mantém criptografado até o usuário desbloquear (After First Unlock).

- **Modo AFU (padrão, `START_IN_BFU=0`):** o daemon espera o desbloqueio e lê sua chave de host, o
  `authorized_keys` e os hashes de senha a partir do armazenamento CE. Proteção máxima, o SSH só funciona
  depois que o aparelho tiver sido desbloqueado ao menos uma vez desde o boot.
- **Modo BFU (`START_IN_BFU=1`):** o daemon inicia antes do desbloqueio para você poder entrar via SSH cedo
  (por exemplo, para desbloquear o aparelho remotamente). Seus segredos passam então a ficar no armazenamento DE
  e são legíveis antes do desbloqueio, um trade-off deliberado e documentado. Ative apenas se você precisar de
  SSH antes do desbloqueio.

Trocar o modo na WebUI move as chaves, as senhas e a chave de host para o outro armazenamento, de modo que
nada legível fica para trás. Se você editar o arquivo de configuração à mão, mova-as você mesmo.

Deliberadamente **não** adicionamos criptografia nossa por cima do CE: ele já está criptografado com a
credencial do usuário, e sobrepor outra cifra exigiria uma chave que teria que morar em algum lugar (no DE ela
ficaria exposta, derivá-la da credencial do usuário apenas reimplementa o CE). Isso daria uma falsa sensação
de segurança, não proteção de verdade.

### Senhas

O login por senha vem **desligado por padrão**, porque um login, por padrão, é root e as chaves são muito mais seguras.
Quando você define uma senha, a WebUI pede pelo menos 12 caracteres e armazena apenas um hash, nunca texto puro.

## Compilação

O binário do servidor é compilado a partir do **upstream [mkj/dropbear](https://github.com/mkj/dropbear)**
com um conjunto de patches pequeno e auditável (veja [`patches/`](patches/)): uma string de identidade
neutra/configurável, caminhos guiados por configuração para `authorized_keys` e o arquivo de senhas, um
patch de home de sessão e shell de login, `/system/bin/sh` aceito como shell de login no Android, e uma aspa
escapada dentro de `command="..."` no `authorized_keys` que não encerra mais a lista de opções. Além disso: a pasta das ferramentas incluídas, entregue como descritor aberto a uma sessão que não é root e não pode entrar em `/data/adb`. Os binários são recompilados localmente com `scripts/build.sh` e commitados,
com seu sha256 em `module/bin/PROVENANCE.json`, que o CI verifica antes de montar o zip. Veja [`.github/workflows/`](.github/workflows/) e
[`CONTRIBUTING.md`](CONTRIBUTING.md).

## Atualizações incrementais (VDLU)

O VD Dropbear embarca o motor **[VDLiveUpdate](https://github.com/VD171/VDLiveUpdate) (VDLU)** (vendorado em `module/vdlu/`): o módulo se atualiza sozinho baixando apenas os arquivos que mudaram (blobs endereçados por conteúdo + um `manifest.json` assinado), em vez de baixar de novo o `.zip` inteiro. Perfil **Hardened**: a assinatura ed25519 é obrigatória e os downgrades são bloqueados, o `.zip` completo continua válido como fallback.

- **Ligado por padrão:** ele verifica o feed assinado e instala o que mudou no boot (em segundo plano, sem nunca travá-lo) e quando você abre a WebUI. Os dois interruptores ficam na aba **Atualizações**.
- **LIVE** (sem reboot): os arquivos são substituídos no lugar. Um no-op quando nenhum feed está acessível.
- **Estado** em `/data/adb/vddropbear/vdlu/`, fora do módulo: as configurações e os downloads sobrevivem a um reflash, uma atualização em andamento não.
- **WebUI:** um painel **Atualizações** com um toast de progresso e cancelar, uma política de rede e um modo silencioso.

## Documentação

<!-- vd-docs -->
- **[Wiki](https://github.com/VD171/VD-dropbear/wiki/pt-Home)**: a documentação completa, para navegar online.
- **[Guia do usuário](https://github.com/VD171/VD-dropbear/wiki/pt-USER-GUIDE)**: instalação, chaves, senhas, conexão, transferência de arquivos, BFU/AFU.
- **[Configuração](https://github.com/VD171/VD-dropbear/wiki/pt-CONFIGURATION)**: cada ajuste, com os valores padrão.
- **[Arquitetura](https://github.com/VD171/VD-dropbear/wiki/pt-ARCHITECTURE)** e **[Estrutura de arquivos](https://github.com/VD171/VD-dropbear/wiki/pt-FILE-STRUCTURE)**: como o módulo e o daemon funcionam, e onde cada coisa fica.
- **[Agentes de IA](https://github.com/VD171/VD-dropbear/wiki/pt-AI-AGENTS)**: usar um agente autônomo por SSH, com segurança.
- **[Compilação](https://github.com/VD171/VD-dropbear/wiki/pt-BUILDING)**: o build e a história do crypt()/compilação cruzada no Android.
- **[Como contribuir](CONTRIBUTING.md)** e **[Segurança](SECURITY.md)**.
- **[Changelog](CHANGELOG.md)** e **[Código de Conduta](CODE_OF_CONDUCT.md)**.

Cada página da wiki também é traduzida para todos os idiomas do seletor acima, as mesmas fontes ficam em [`docs/`](docs/).
<!-- /vd-docs -->

## Veja também

- **[COPG-VD](https://github.com/VD171/COPG-VD)**: spoofing global do fingerprint do aparelho, no aparelho inteiro com escopo por app e uma WebUI.
- **[VDBackup](https://github.com/VD171/VD-Backup)**: backup e restauração completos de apps e dados como root, tudo por uma WebUI.
- **[VDGoogle](https://github.com/VD171/VD-Google)**: seus serviços Google (RCS, Wallet, atestações do Play Integrity), lidos no seu aparelho via root.
- **[VDInstaller](https://github.com/VD171/VD-Installer)**: um instalador root de sideload sem fricção para APKs únicos, em lote e split, com interruptor do verificador do Play Protect e spoofing da fonte de instalação.
- **[VDInfos](https://github.com/VD171/VD-Infos)**: um depurador de métodos do aparelho que lê cada item por todos os métodos que conseguem lê-lo e os compara lado a lado.
- **[VDLiveUpdate](https://github.com/VD171/VDLiveUpdate)**: um motor de autoatualização sem flash e incremental, embarcado em módulos KernelSU, APatch e Magisk.
- **[VDModules](https://github.com/VD171/VD-Modules)**: o lar e catálogo do ecossistema Android do VD171.
- **[@VictorGabriel7Dev/build.prop](https://github.com/VictorGabriel7Dev/build.prop)**: um conjunto de dados de fingerprints de `build.prop` de Pixel (fork de [@T3SL4](https://github.com/0x11DFE)).
- **[@VictorGabriel7Dev/mtproto-store](https://github.com/VictorGabriel7Dev/mtproto-store)**: use o Telegram como object store a partir de um CLI Go pequeno.

## Contatos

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

## Licença

O código próprio do VD Dropbear é **Apache-2.0**, veja [LICENSE](LICENSE). O módulo também empacota binários de
terceiros: [Dropbear](https://matt.ucc.asn.au/dropbear/) (estilo MIT), o `sftp-server` e o `scp` do OpenSSH
(BSD), e o `rsync` (GPL-3.0), cada um sob sua própria licença, veja
[THIRD-PARTY-NOTICES.md](THIRD-PARTY-NOTICES.md), inclusive como cumprimos a GPL do rsync. Nosso código
Apache-2.0 não é afetado (o binário GPL é apenas agregado, não linkado).

## Marcas registradas

O VD Dropbear é um projeto independente e não oficial, sem afiliação ou endosso de qualquer terceiro. "Android"
é marca registrada da Google LLC. "SSH" é marca registrada da SSH Communications Security. O VD Dropbear roda
inteiramente no seu aparelho.

## Etiquetas

`SSH` `Dropbear` `KernelSU` `Magisk` `APatch` `root` `sshd` `remote-access` `openssh-alternative` `Android` `BFU` `VD-dropbear`

---

📣 **Entre no canal para receber atualizações:** @Priv8_VD https://t.me/Priv8_VD
