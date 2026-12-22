<div align="center">

<img src="app/docs/inicio.jpeg" alt="Terminal Studio — tela inicial com o tema Marin Kitagawa v.1" width="100%">

# Terminal Studio

**Gerencie o visual do seu terminal PowerShell no Windows — tema, fundo, logo ASCII, cores, prompt Oh My Posh, layouts e backups — em uma janela própria com o tema Marin Kitagawa v.1.**

![Windows 10/11](https://img.shields.io/badge/Windows-10%20%7C%2011-EEED9A?style=for-the-badge&logo=windows&logoColor=111111)
![PowerShell 5.1](https://img.shields.io/badge/PowerShell-5.1-EEED9A?style=for-the-badge&logo=powershell&logoColor=111111)
![WebView2](https://img.shields.io/badge/WebView2-Runtime-EEED9A?style=for-the-badge&logo=microsoftedge&logoColor=111111)
[![Licença MIT](https://img.shields.io/badge/Licen%C3%A7a-MIT-EEED9A?style=for-the-badge&logo=opensourceinitiative&logoColor=111111)](LICENSE)

</div>

## Sobre

O **Terminal Studio** (repositório `Terminal-Studio-Manager`) é um aplicativo desktop local para
customizar o terminal PowerShell no Windows. Ele reúne, em uma interface só:

- **33 temas de terminal** com paleta completa, fundo, logo ASCII e prompt Oh My Posh
- **16 layouts de prompt** prontos (Sakura, Essential, Capsule, Aurora, Powerline Duo, Tokyo…)
- **Editor de prompt**: habilitar/desabilitar elementos e trocar cores de cada parte do `.omp.json`
- **Catálogo Oh My Posh** com 123 prompts oficiais para importar em um tema novo — nada existente é sobrescrito
- **Ajustes do Windows Terminal**: fonte, tamanho, cursor, padding, abas, acrílico, opacidade e as 20 cores ANSI
- **ASCII Lab**: converte imagens e GIFs em arte ASCII, com simulador de terminal
- **Backup e reversão**: snapshot automático antes de cada mudança, reversão de Windows Terminal / WezTerm / perfil e restauração do `_orig`
- **Terminal intacto**: o tema do app é só da interface — o terminal real permanece com o tema ativo (`Themes\active.txt`)

A interface é feita em HTML/CSS/JS e servida localmente por `server.ps1`. O executável desktop abre uma
**janela nativa com WebView2, sem bordas**: a barra branca padrão do Windows não aparece, e a barra
superior do próprio app faz o papel de barra de título (arrastar, duplo clique para maximizar e botões
minimizar / maximizar / fechar integrados). Nada sai da sua máquina; a internet só é usada para baixar
prompts do catálogo do Oh My Posh.

## Tema da interface: Marin Kitagawa v.1

O tema padrão do app é o **Marin Kitagawa v.1**, baseado no Custom CSS original do
[VThemes](https://vsthemes.org/en/skins/discord/51368-marin-kitagawa-v1.html): wallpaper oficial como
fundo real (`cover`, sem blur), véu `rgba(0,0,0,0.2)`, acento `#EEED9A` (`rgb(238,237,154)`) e painéis
de preto translúcido. Os detalhes de cada variável estão em [`app/ESTILO.md`](app/ESTILO.md).

> **Marin Kitagawa v.1 é tema do app, não tema de terminal.** Não existe pasta em `Themes\`, esquema no
> Windows Terminal nem `.omp.json` com esse nome. Abrir o app não altera o terminal.

O botão de paleta na barra superior abre o seletor **Tema do app**, com outras opções de interface
(verde, Tokyo, âmbar, sangue, gelo, violeta, mono, entre outras). Trocar o tema da interface não mexe
no terminal.

## Telas

| Layouts de prompt | Aparência |
|---|---|
| ![Layouts de prompt](app/docs/layouts.jpeg) | ![Aparência](app/docs/aparencia.jpeg) |
| **16 modelos prontos** com prévia ao vivo; o layout usa as cores do tema escolhido e vira um `.omp.json` novo. | **Fundo, logo, prompt, cores e terminal** — edite e salve no `theme.json` ou aplique direto no Windows Terminal. |

| Outros temas (Oh My Posh) | ASCII Lab |
|---|---|
| ![Outros temas](app/docs/posh.jpeg) | ![ASCII Lab](app/docs/ascii-lab.jpeg) |
| **Catálogo oficial** com busca; importar cria uma pasta nova em `Themes\` com a paleta tirada do prompt. | **Imagem ou GIF para ASCII**, com estilos, contraste, brilho e simulador do terminal. |

| Meus temas | Backup e reversão |
|---|---|
| ![Meus temas](app/docs/temas.jpeg) | ![Backup e reversão](app/docs/backup.jpeg) |
| **33 temas** com filtros (completos, com fundo, com ASCII, com prompt), busca e criação de tema novo. | **Snapshots automáticos** antes de cada mudança; reverta Windows Terminal, WezTerm e o perfil, ou restaure o `_orig`. |

| Tutorial | |
|---|---|
| ![Tutorial](app/docs/tutorial.jpeg) | Guia rápido dentro do app: comandos do terminal, mapa das pastas e o que cada tela faz. |

## Baixar e instalar

### Pelo instalador (recomendado)

Baixe o repositório (ou clone) e dê **duplo clique em `Instalar.cmd`**. O script:

1. copia o executável e as DLLs do WebView2 para `%LOCALAPPDATA%\Programs\Terminal Studio\`;
2. grava `dados.txt` apontando para a pasta do repositório (onde ficam `Themes\`, `bin\`, `logos\`);
3. cria os atalhos **Terminal Studio** na Área de Trabalho e no Menu Iniciar;
4. abre o app.

```powershell
git clone https://github.com/leeszo/Terminal-Studio-Manager.git
cd Terminal-Studio-Manager
.\Instalar.cmd
```

Para instalar sem abrir o app:

```powershell
powershell -ExecutionPolicy Bypass -File app\desktop\Instalar.ps1 -SemIniciar
```

### Rodar direto do código-fonte (sem instalar)

```powershell
powershell -ExecutionPolicy Bypass -File app\server.ps1
```

Ou dê duplo clique em `app\Iniciar.cmd`. O servidor sobe em `http://localhost:8765/` (se a porta
estiver ocupada, escolhe a próxima livre) e abre o navegador — a interface é a mesma do app.

### Compilar o executável

O executável é gerado com o `csc.exe` do .NET Framework 4.8 usando as DLLs do WebView2 que já estão
em `app\desktop\`:

```powershell
powershell -ExecutionPolicy Bypass -File app\desktop\Compilar.ps1
```

O resultado é `app\desktop\Terminal Studio.exe`: autônomo, com o servidor e a interface embutidos
como recursos. Na primeira execução ele extrai os arquivos para `%LOCALAPPDATA%\Terminal Studio\run\`.

## Requisitos

- **Windows 10 ou 11 (x64)**
- **PowerShell 5.1** (já vem no Windows)
- **Windows Terminal** e **Oh My Posh** para aplicar temas e prompts (o Oh My Posh é opcional)
- **Microsoft Edge WebView2 Runtime** para o executável (já vem no Windows 11; no Windows 10 é
  instalável gratuitamente pela Microsoft)
- Apenas para compilar: **.NET Framework 4.8** (`csc.exe`)

## Estrutura do repositório

```text
Terminal-Studio-Manager/
├─ app/                      interface + servidor local
│  ├─ index.html             tela principal (SPA)
│  ├─ style.css              tema Marin Kitagawa v.1 e componentes
│  ├─ app.js                 estado, telas, chamadas à API local
│  ├─ janela.js              controles da janela borderless (WebView2)
│  ├─ layouts.js             16 layouts de prompt
│  ├─ omp-list.js            lista de reserva do catálogo Oh My Posh
│  ├─ conversor.html/.js     ASCII Lab
│  ├─ server.ps1             servidor local + API (HttpListener)
│  ├─ Iniciar.cmd            atalho para rodar pelo PowerShell
│  ├─ marin-bg.webp          wallpaper oficial do tema do app
│  ├─ icone.ico/.jpg         ícone do executável e do app
│  ├─ ESTILO.md              variáveis do tema Marin Kitagawa v.1
│  ├─ DOCUMENTACAO.md        documentação detalhada de cada tela
│  ├─ LEIA-ME.txt            guia rápido do app
│  ├─ docs/                  capturas usadas neste README
│  └─ desktop/               host nativo (C#)
│     ├─ host.cs             janela borderless + WebView2 + recursos embutidos
│     ├─ Terminal Studio.exe executável compilado
│     ├─ *WebView2*.dll      runtime do WebView2
│     ├─ Compilar.ps1        compila o executável
│     └─ Instalar.ps1        instalador do usuário
├─ bin/                      comandos ff e tema (PowerShell)
├─ Themes/                   33 temas (theme.json + Aplicar.cmd + assets leves)
│  ├─ posh/                  159 prompts .omp.json
│  ├─ prompts/               prompt antigo (fallback)
│  ├─ _aplicar.ps1           motor que aplica tema no WT, WezTerm e perfil
│  ├─ active.txt             tema ativo do terminal (Bloom)
│  └─ LEIA-ME.txt            campos do theme.json e comandos
├─ logos/                    logos ASCII / imagens
├─ Instalar.cmd              instala e abre o app
├─ LEIA-ME.txt               guia rápido do terminal (pastas, comandos, temas)
├─ LICENSE                   MIT © 2026 leeszo
└─ README.md
```

### O que fica fora do Git

Para manter o repositório leve (o GitHub recusa arquivos acima de 100 MB), ficam **fora do controle de
versão** — mas continuam funcionando na sua pasta local se estiverem lá:

- `Themes/**/*.gif` — wallpapers e logos animados dos temas (alguns passam de 200 MB)
- `Themes/CreateNewsThems/` — cópia de arquivos originais dos temas
- `backgrounds/` e `Media/` — fundo atual e acervo de mídias
- `Themes/_backup/`, `Themes/_orig/` — snapshots locais de backup
- `app/cache/`, `app/porta.txt` — cache do catálogo e porta do servidor

O clone já traz os 33 `theme.json`, os prompts, os arquivos ASCII e a interface completa. Os cards de
tema aparecem como "sem fundo" até você colocar seus próprios GIFs em `Themes\<Tema>\`.

## Backup e segurança

Antes de aplicar qualquer tema, o `Themes\_aplicar.ps1` salva um snapshot em `Themes\_backup\` e o
estado original em `Themes\_orig\`. A tela **Backup** lista os snapshots e permite reverter Windows
Terminal e WezTerm (e opcionalmente o perfil do PowerShell) com um clique, sem depender de memória.

## Créditos

- **App, interface, servidor e host nativo**: escritos para este projeto.
- **Tema da interface**: CSS original do skin *Marin Kitagawa v.1* do VThemes, adaptado para o app.
- **Prompts do catálogo Oh My Posh**: repositório oficial [`JanDeDobbeleer/oh-my-posh`](https://github.com/JanDeDobbeleer/oh-my-posh), baixados quando você importa.
- **Rosa ASCII do tema Bloom**: [`edwardjones7/ascii-art`](https://github.com/edwardjones7/ascii-art) (MIT).
- **Mídias e temas locais**: arquivos do próprio autor do projeto.

Mais detalhes de procedência em [`app/DOCUMENTACAO.md`](app/DOCUMENTACAO.md#procedência-do-que-está-no-projeto).

## Licença

[MIT](LICENSE) © 2026 leeszo.
