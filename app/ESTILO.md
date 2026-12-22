# Estilo Marin Kitagawa v.1 (CSS padrão do VThemes)

Tema visual padrão **deste app** (Terminal Studio). A interface usa como
fundo real e como tema o Custom CSS original do skin **Marin Kitagawa v.1**
do VThemes — não um estilo genérico nem uma paleta "inspirada".

Fonte do CSS: <https://vsthemes.org/en/skins/discord/51368-marin-kitagawa-v1.html>

## O que veio do CSS original

| Variável do UserCSS (VThemes) | Valor | Uso no app |
|---|---|---|
| `--background` | wallpaper oficial do tema (2880×1800) | `.bg` em `cover`, centro, sem blur (`marin-bg.webp`) |
| `--backdrop` | `rgba(0,0,0,0.2)` | véu escuro sobre o wallpaper (`.bg::after`) |
| `--backgroundblur` / `--backdropblur` / `--popoutblur` | `0px` | sem desfoque no fundo |
| `--accentcolor` | `238,237,154` (`#EEED9A`) | acento do app (`--neon` / `--neon-rgb`) |
| `--transparencycolor` | `0,0,0` | base dos painéis translúcidos |
| `--transparencyalpha` | `0.15` | painéis/controles translúcidos |
| `--messagetransparency` | `0.5` | cartões e conteúdo |
| `--guildchanneltransparency` | `0.25` | barras/linhas |
| `--memberlistransparency` | `0` | listas laterais |

O CSS original é um `@import BasicBackground.css` + `:root` com essas
variáveis. No app, o wallpaper é o fundo real da janela e o acento
`rgb(238,237,154)` é a cor do tema; os painéis usam preto translúcido
(`rgba(0,0,0,.5)`–`.6`) com borda `rgba(238,237,154,.18)` no lugar do
vidro claro do Discord.

## Escopo (não confundir)

- **Marin Kitagawa v.1 é o tema padrão DESTE APP** — a identidade visual
  da interface do Terminal Studio (`body[data-ui="marin-kitagawa"]`,
  `localStorage` `ts-ui-v3`). Vive em `index.html`, `style.css`, `app.js`
  e `marin-bg.webp`.
- **Não é tema de terminal.** Não existe pasta em `Themes\`, esquema no
  Windows Terminal, `.omp.json` em `Themes\posh\`, fundo, logo ou snapshot
  com esse nome. O terminal real permanece em `Themes\active.txt` (Bloom)
  e não muda ao abrir o app.
- Na interface o rótulo diz "tema do app: Marin Kitagawa v.1" e "CSS padrão
  do VThemes: fundo + acento".

## Janela sem a barra branca do Windows

`app/desktop/host.cs` cria a janela com `FormBorderStyle.None` e fundo
`#050504`: a barra de título branca padrão não aparece. A barra superior do
próprio HTML faz o papel de barra de título:

- arrastar pela `.topbar` → `janela:arrastar` (via `WM_NCLBUTTONDOWN`);
- duplo clique → maximizar/restaurar;
- botões minimizar / maximizar / fechar no canto direito (`data-win`),
  falando com o host por `window.chrome.webview.postMessage`
  (`app/janela.js`), com ícones SVG próprios;
- redimensionar pelas bordas de 5px (`WM_NCHITTEST`) e maximizar dentro da
  área de trabalho (`MaximizedBounds`).

O mesmo script `janela.js` é incluído no `conversor.html` (ASCII Lab).

## Outros temas da interface

O drawer "Tema do app" continua com os demais temas (`data-ui`: verde,
tokyo, ambar, sangue, gelo, violeta, mono, dark-matter, spirit-blossom,
your-name, basic, loly, gojo, darling, saber, evangelion, ocean, astolfo,
black-city, terminal, custom). Trocar o tema muda só a interface do app;
`marin-kitagawa` é o padrão e o único que carrega o wallpaper do VThemes.
