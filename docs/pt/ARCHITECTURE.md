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

> **Languages:** [English](../ARCHITECTURE.md) · [العربية](../ar/ARCHITECTURE.md) · [Čeština](../cs/ARCHITECTURE.md) · [Deutsch](../de/ARCHITECTURE.md) · [Español](../es/ARCHITECTURE.md) · [فارسی](../fa/ARCHITECTURE.md) · [Français](../fr/ARCHITECTURE.md) · [हिन्दी](../hi/ARCHITECTURE.md) · [Bahasa Indonesia](../id/ARCHITECTURE.md) · [Italiano](../it/ARCHITECTURE.md) · [日本語](../ja/ARCHITECTURE.md) · [한국어](../ko/ARCHITECTURE.md) · [Nederlands](../nl/ARCHITECTURE.md) · [Polski](../pl/ARCHITECTURE.md) · Português · [Русский](../ru/ARCHITECTURE.md) · [Svenska](../sv/ARCHITECTURE.md) · [ไทย](../th/ARCHITECTURE.md) · [Türkçe](../tr/ARCHITECTURE.md) · [Українська](../uk/ARCHITECTURE.md) · [Tiếng Việt](../vi/ARCHITECTURE.md) · [中文](../zh/ARCHITECTURE.md)

---

# Arquitetura

O VD Dropbear é um módulo KernelSU / APatch / Magisk que executa exatamente um daemon SSH Dropbear,
controlado inteiramente por configuração. Nada no servidor SSH está fixado no código para um único
dispositivo, tudo o que é específico é configuração de execução ou um segredo.

## Peças

- `module/common/vddropbear.sh`: a biblioteca central: carregar a configuração (com padrões internos
  seguros), resolver o cofre de segredos, garantir uma chave de host, montar o vetor de argumentos do
  Dropbear e gerenciar uma única instância do daemon (start / stop / status / restart).
- `module/service.sh`: entrada de boot. Respeita a política de início BFU/AFU, no modo AFU, aguarda o
  armazenamento criptografado por credencial desbloquear sem travar o boot.
- `module/action.sh`: o botão **Action** do gerenciador: inicia o daemon ou, se ele já estiver em execução, informa o status. Ele nunca lê o stdin e
  desacopla o daemon em sua própria sessão, para que o gerenciador não trave.
- `module/common/vddb-webui.sh` + `module/webroot/index.html`: o backend e a página da WebUI.
- `patches/`: patches pequenos e auditáveis aplicados ao Dropbear upstream no momento da compilação.
- `scripts/build.sh`, `scripts/build-bundles.sh`: a compilação. `.github/workflows/release.yml`: um
  dispatch manual que recompila os binários, comprova que são iguais aos commitados, zipa a árvore e publica
  a release. Essa é a release do upstream; as releases deste fork saem de `.forgejo/module-ci.sh` e `.forgejo/module-ci.conf`, os workflows do GitHub não rodam aqui.

## Ciclo de vida do daemon (instância única)

`vddb_start` carrega a configuração, garante que exista uma chave de host, encerra qualquer
listener em execução, inicia um daemon e espera que ele suba. Cada sessão aberta é um fork do listener com o
mesmo nome de processo, por isso o listener é identificado pelo seu arquivo de pid. Um reinício substitui só o
listener e as sessões abertas sobrevivem, enquanto `vddb_stop_all` (o **Parar** da WebUI, ou `ENABLED=0`) também
as encerra. Quando uma configuração que nunca iniciou falha, o daemon é iniciado de novo com as opções de início da última que
funcionou (`config.good`), tanto no boot quanto pelo Action e pela WebUI. O binário é distribuído como `vddropbear`, de modo que seu nome de
processo corresponde exatamente a `pgrep -x` (o `mksh` do Android não tem `exec -a`). Ele é iniciado
com `setsid` para se desacoplar do grupo de processos do chamador: é isso que impede que o botão
Action do gerenciador bloqueie.

`setsid` nunca cobriu os cgroups, e essa lacuna era uma regressão de verdade: o botão Action e a WebUI
rodam dentro do app do gerenciador, então um daemon iniciado por qualquer um dos dois herdava o
freezer cgroup do app (`/apps/uid_<uid>/pid_<pid>`). O `CachedAppOptimizer` do Android congela esse
cgroup assim que coloca o app em cache, e o daemon é congelado junto enquanto ainda segura seu socket
de escuta. As conexões TCP continuam se completando porque o backlog vive no kernel, mas nada chama
`accept()`, de modo que os clientes travam em "Connection established ... Local version string" sem
erro em nenhum dos lados, e `/proc/<pid>/wchan` mostra `do_freezer_trap` em vez de `do_select`. Agora o
`vddb_escape_freezer` move o shell que faz o spawn para o cgroup raiz (que o freezer nunca toca) antes
do fork, para que o daemon herde essa saída. É um no-op no boot (já está em `/`) e em plataformas sem o
freezer, não "simplifique" o spawn de volta para um `setsid` pelado.

Um início no boot que falha, ou que deixa um endereço de `LISTEN_ADDRESSES` sem vínculo, é tentado de novo em segundo plano, com intervalos cada vez maiores, até todos os endereços estarem vinculados ou alguém parar o daemon. Endereços IPv6 não são verificados. Inícios e paradas nunca se sobrepõem: uma única trava põe em fila a nova tentativa do boot, o botão Action e a WebUI. O log do daemon é reduzido à sua parte mais recente quando passa de 1 MiB.

## O cofre de segredos (CE vs DE, BFU vs AFU)

As configurações não são segredo e ficam no armazenamento criptografado por dispositivo
(`/data/adb/vddropbear`), legível no boot. Os segredos (chave de host, `authorized_keys`, hashes de
senha) por padrão vão para o armazenamento **criptografado por credencial**
(`/data/misc_ce/0/vddropbear`), que só desbloqueia depois que o usuário se autentica. Ativar
`START_IN_BFU` move os segredos para o armazenamento criptografado por dispositivo, para que o daemon
possa rodar antes do primeiro desbloqueio, ao custo de esses segredos ficarem legíveis mais cedo. Quando a WebUI
muda essa opção, ela leva os segredos para o novo cofre e remove a cópia antiga.

## O conjunto de patches

O servidor SSH continua sendo o Dropbear upstream, nossas mudanças são alguns patches revisáveis (veja
[patches/README.md](../../patches/README.md)):

- um banner de identidade neutro e configurável em tempo de execução;
- `authorized_keys` lido de um caminho definido por ambiente (para que as chaves fiquem no cofre de segredos);
- autenticação por senha contra um arquivo de hash PBKDF2 em vez do `crypt()`/shadow do sistema, que o
  Android não possui (veja [BUILDING.md](BUILDING.md));
- um patch de home de sessão e shell de login para que `HOME_DIR` e `LOGIN_SHELL` tenham efeito (a
  bionic não tem `/etc/passwd`, então sem ele o home e o shell do root ficavam fixos);
- `/system/bin/sh` aceito como shell de login no Android, que não tem `/etc/shells`;
- uma `\"` escapada dentro de `command="..."` no `authorized_keys` não encerra mais a lista de opções;
- a pasta das ferramentas incluídas, entregue como descritor aberto a uma sessão que não é root e não pode entrar em `/data/adb`.

## A WebUI

Uma página estática na WebUI do gerenciador (KernelSU / APatch / WebUI-X). Ela controla
`module/common/vddb-webui.sh` por meio da ponte `ksu.exec`: status, start/stop/restart, leitura/escrita
de configuração e gerenciamento de chaves e contas de senha. Os dados cruzam a ponte codificados
em base64 ou com aspas de shell, de modo que o shell nunca os interpreta, os hashes de senha são calculados no navegador com
WebCrypto, de modo que a senha em texto claro nunca sai da página.

<!-- doc-footer -->

---

> _Esta documentação foi gerada com o Claude (Anthropic) e é mantida por VD171. Correções e melhorias são bem-vindas, veja [CONTRIBUTING.md](CONTRIBUTING.md)._
