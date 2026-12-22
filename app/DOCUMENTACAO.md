# Terminal Studio — documentação

Aplicativo local para customizar o terminal PowerShell no Windows: tema, fundo, logo, cores, prompt
(Oh My Posh), layouts, ASCII Lab, backups e reversão.

- **Repositório**: [leeszo/Terminal-Studio-Manager](https://github.com/leeszo/Terminal-Studio-Manager)
- **Onde fica instalado**: `%LOCALAPPDATA%\Programs\Terminal Studio\` (atalhos na Área de Trabalho e no Menu Iniciar)
- **Executável**: `Terminal Studio.exe` é autônomo — leva embutidos o servidor (`server.ps1`) e a interface
  (HTML/CSS/JS/imagens) e extrai tudo em `%LOCALAPPDATA%\Terminal Studio\run\` na primeira execução.
- **Como abrir**: atalho **Terminal Studio**, `Instalar.cmd` (na raiz do repositório) ou `app\Iniciar.cmd`
  (roda pelo PowerShell, sem instalar). O app desktop abre sem navegador, em janela própria.
- **Endereço local**: `http://localhost:8765/` (se ocupada, escolhe a próxima porta livre).
- **Relação com o projeto**: a cópia instalada lê os dados do repositório pelo `dados.txt` (que aponta
  para a pasta onde estão `Themes\`, `bin\` e `logos\`). Se mover a pasta, rode `Instalar.cmd` de novo
  ou use **Consertar caminhos** na tela Início.
- **Privacidade**: tudo roda na sua máquina; a internet só é usada para baixar prompts do catálogo do
  Oh My Posh (e há lista de reserva offline em `omp-list.js`).

---

## Janela nativa e tema do app

O host `app/desktop/host.cs` cria uma janela **sem bordas** (`FormBorderStyle.None`) com WebView2 e
fundo `#050504`: a barra de título branca do Windows não aparece. A barra superior do próprio HTML faz
esse papel:

- arrastar pela barra superior → `janela:arrastar` (via `WM_NCLBUTTONDOWN`);
- duplo clique → maximizar/restaurar;
- botões minimizar / maximizar / fechar no canto direito (`data-win`), enviados por
  `window.chrome.webview.postMessage` (`app/janela.js`), com ícones SVG próprios;
- redimensionar pelas bordas de 5 px (`WM_NCHITTEST`) e maximizar dentro da área de trabalho.

O tema padrão da interface é o **Marin Kitagawa v.1**, baseado no Custom CSS do VThemes: wallpaper
oficial em `cover` sem blur (`app/marin-bg.webp`), véu `rgba(0,0,0,0.2)`, acento `rgb(238,237,154)`
(`#EEED9A`) e painéis de preto translúcido. Os detalhes estão em [`ESTILO.md`](ESTILO.md).

> **Marin Kitagawa v.1 é tema do app, não tema de terminal.** Não existe pasta em `Themes\`, esquema no
> Windows Terminal, `.omp.json`, fundo, logo ou snapshot com esse nome. O terminal real permanece no
> tema ativo (`Themes\active.txt`, atualmente **Bloom**) e não muda ao abrir o app.

---

## Telas

### Início

![Início](docs/inicio.jpeg)

- Cartões com tema ativo, quantidade de temas, layouts e combinações possíveis.
- Prévia ao vivo do tema ativo (paleta, prompt e fundo).
- **Caminhos do sistema**: mostra se perfil, PATH, Windows Terminal e WezTerm apontam para a pasta
  atual do projeto; **Consertar caminhos** reaponta os quatro de uma vez.
- **Atividade**: histórico do que foi feito nesta sessão.
- **Acesso rápido** para todas as telas.

### Meus temas

![Meus temas](docs/temas.jpeg)

- Cada pasta de `Themes\` com `theme.json` vira um cartão, com mini-paleta, prompt, fundo e logo.
- Filtros: **Todos**, **Completos**, **Com fundo**, **Com ASCII**, **Com prompt** e busca por nome.
- **Aplicar**: troca paleta, fundo, logo, prompt e opacidade no terminal (com snapshot antes).
- **Editar**: abre o tema em Aparência. **Prompt**: abre o editor do `.omp.json` do tema.
- **Criar tema**: escolhe nome, fundo, logo e layout. A paleta sai da média de cores da imagem; o
  prompt é gerado no layout escolhido. Se já existir um tema com o nome, cria com um número em vez de
  sobrescrever.

### Layouts de prompt

![Layouts](docs/layouts.jpeg)

- 16 modelos prontos: Sakura, Essential, Capsule, Aurora, Midnight, Glass Box, Powerline Duo, Tokyo,
  Double Box, Neon, Root Shell, Matrix, Blood, Retro DOS, Whisper e Rose Line — com filtros por estilo
  (minimal, powerline, caixa, colorido, info, neon, retrô, hacker).
- Cada layout pega as cores do tema escolhido e gera um `.omp.json` novo em `Themes\posh\`.
  **Salvar** só grava; **Aplicar** grava e já coloca no terminal. Nada é sobrescrito até você escolher.
- **Editor de prompt**: carrega o prompt do tema, lista cada elemento com caixa para habilitar/desabilitar
  e campos de cor (texto e fundo), e permite adicionar elementos novos. O original fica guardado em
  `.bak` e pode ser restaurado pelo botão **Restaurar original**.

### Outros temas (Oh My Posh)

![Outros temas](docs/posh.jpeg)

- Catálogo oficial do Oh My Posh com busca (123 prompts na lista; usa cache local e a lista de reserva
  `omp-list.js` se estiver sem internet).
- **Importar**: baixa o prompt, cria uma pasta nova em `Themes\` e um tema com a paleta tirada das
  cores do próprio prompt. Elementos de "informação do PC" (idiomas, memória, nuvem etc.) são
  removidos; caminho, git, status, hora e tempo ficam. Nada existente é sobrescrito.

### ASCII Lab

![ASCII Lab](docs/ascii-lab.jpeg)

- Abre em `conversor.html`, na mesma janela do app.
- Converte **imagens e GIFs** em arte ASCII: modos **Image to ASCII** e **GIF to ASCII** (até 30 MB, o
  arquivo não sai da máquina).
- Controles de estilo, detalhe, contraste, brilho, cor, recorte, caracteres, inverter e simulador de
  terminal com zoom e logo.
- Permite copiar o texto ou baixar o resultado.

### Aparência

![Aparência](docs/aparencia.jpeg)

Organizada em painéis:

| Painel | Opções | Onde grava |
|---|---|---|
| Tema | qual tema editar | — |
| Fundo | imagem, opacidade da imagem, opacidade da janela, alinhamento, encaixe | `theme.json` (`fundo`, `imagemOpacidade`, `opacidade`, `fundoAlinhamento`, `fundoModo`) e `settings.json` do WT |
| Logo e prompt | ASCII art/logo, padding, mostrar fastfetch, prompt Oh My Posh | `theme.json` (`logo`, `logoPaddingTop`, `fastfetch`, `omp`) |
| Cores do esquema | 20 cores (fundo, texto, cursor, seleção, 16 ANSI) | `theme.json` (`esquema`), `settings.json` do WT e `.wezterm.lua` |
| Prévias | mostra as cores e o prompt em edição | — |
| Terminal | fonte, tamanho, cursor, padding, barra, opacidade, acrílico, título da aba, antialiasing, texto intenso, abas | `settings.json` do WT |

**Salvar** grava no `theme.json`; **Salvar e aplicar** grava e aplica no terminal com fundo e logo juntos.

### Backup e reversão

![Backup](docs/backup.jpeg)

- Cada aplicação de tema cria um snapshot antes de mexer (`Themes\_backup\`).
- **Reverter**: restaura Windows Terminal e WezTerm do snapshot escolhido; **+ perfil** inclui o perfil
  do PowerShell na reversão.
- **Restaurar original (`_orig`)**: volta ao estado guardado antes de tudo.

### Tutorial

![Tutorial](docs/tutorial.jpeg)

Guia rápido dentro do app: o que cada tela faz, comandos `tema` e `ff`, mapa das pastas e dicas
(`tema padding`, `fflogo`, `ffbg`, etc.).

### Ajuda contextual

Em cada configuração existe um botão discreto **?**. Ao clicar, aparece uma explicação daquela opção
(e exemplo, quando faz sentido) — nada fica "na cara".

---

## Onde cada coisa é gravada

### Em cada tema (`Themes\<Tema>\theme.json`)

| Chave | O que é |
|---|---|
| `nome` | nome exibido |
| `esquema` | paleta completa (background, foreground, cursor, 16 cores ANSI + bright) |
| `logo` | ASCII art/imagem da logo (relativo à pasta do tema ou caminho relativo) |
| `logoPaddingTop` | quantas linhas descer a logo |
| `fundo` | GIF/imagem de fundo (relativo à pasta do tema) |
| `imagemOpacidade` | opacidade do fundo (0 a 1) |
| `fundoAlinhamento` / `fundoModo` | posição e encaixe do fundo |
| `opacidade` | opacidade da janela em % |
| `fastfetch` | `false` esconde o bloco de informações do PC na abertura |
| `omp` | arquivo de prompt em `Themes\posh\` |
| `icone` | ícone da aba (ou `null`) |

### No Windows Terminal

`%LOCALAPPDATA%\Packages\Microsoft.WindowsTerminal_8wekyb3d8bbwe\LocalState\settings.json`

- `profiles.defaults`: fonte (`font.face`/`font.size`), `cursorShape`, `padding`, `scrollbarState`,
  `opacity`, `useAcrylic`, `tabTitle`, `antialiasingMode`, `intenseTextStyle`, `colorScheme`,
  `backgroundImage*`.
- Raiz: `showTabsInTitlebar`, `alwaysShowTabs`.
- Esquemas de cor em `schemes` (cada tema aplicado escreve o seu).

### No WezTerm

`%USERPROFILE%\.wezterm.lua`: paleta e caminho do fundo.

### No PowerShell

`%USERPROFILE%\Documents\WindowsPowerShell\Microsoft.PowerShell_profile.ps1` (ou
`Documents\PowerShell\...`): carrega o prompt do tema ativo, o fastfetch e os comandos
`fflogo`/`ffbg`. O PATH do usuário inclui `Terminal-Studio-Manager\bin` (comandos `ff` e `tema`).
O perfil precisa ficar em UTF-8 **com BOM** no PowerShell 5.1 (o servidor grava assim).

### Estrutura de pastas

```text
Terminal-Studio-Manager\
|- app\             interface + servidor local (server.ps1, index.html, style.css,
|                   app.js, janela.js, layouts.js, omp-list.js, conversor.html/.js)
|  |- docs\         capturas desta documentação e do README
|  |- desktop\      host.cs, Terminal Studio.exe, DLLs do WebView2,
|  |                Compilar.ps1, Instalar.ps1
|  |- cache\        cache do catálogo do Oh My Posh (fora do Git)
|- bin\             ff e tema
|- Themes\
|  |- <Tema>\       theme.json, Aplicar.cmd e assets do tema
|  |- posh\         prompts .omp.json
|  |- prompts\      prompt .ps1 antigo (fallback)
|  |- _backup\      snapshots automáticos (fora do Git)
|  |- _orig\        estado original (fora do Git)
|  |- active.txt    tema ativo
|- logos\           ASCII/imagens da logo (active.txt, padding.txt)
|- backgrounds\     fundo atual do terminal (fora do Git)
|- Media\           acervo de imagens e ASCII (fora do Git)
|- Instalar.cmd     instala e abre o app
```

---

## Procedência do que está no projeto

- **HTML, CSS, JavaScript, PowerShell e C# do app**: escritos para este projeto.
- **Tema da interface**: CSS original do skin *Marin Kitagawa v.1* do VThemes, adaptado para o app.
- **Mídias** (`Media\`, `logos\`, `Themes\CreateNewsThems\`, GIFs dentro dos temas): arquivos do autor
  do projeto, vindos do setup anterior de terminal; a origem original de cada imagem não é rastreada.
- **Prompts do Oh My Posh** (`Themes\posh\*.omp.json`): repositório oficial
  [`JanDeDobbeleer/oh-my-posh`](https://github.com/JanDeDobbeleer/oh-my-posh), baixados quando você
  importa.
- **Rosa ASCII do tema Bloom**: repositório [`edwardjones7/ascii-art`](https://github.com/edwardjones7/ascii-art) (MIT).
- **Fontes**: instaladas no Windows (CaskaydiaCove NFM, Cascadia Code/Mono, Consolas...).

---

## Limitações conhecidas

- GIF de **fundo** anima no Windows Terminal; GIF de **logo** mostra 1 quadro nele (o WezTerm anima os dois).
- Fundos grandes entram por hardlink, sem duplicar espaço.
- Wallpapers de sites externos podem bloquear download automático (ex.: vsthemes.org respondeu 429):
  salve a imagem manualmente e coloque na pasta do tema.
- Arquivos de mídia grandes (`Themes/**/*.gif`, `backgrounds/`, `Media/`) ficam fora do Git para
  respeitar o limite de 100 MB por arquivo do GitHub; sem eles, os temas funcionam com paleta, prompt
  e logo ASCII, e o card indica "sem fundo".
