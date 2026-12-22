/* ============================================================
   Layouts de prompt (Oh My Posh) - Terminal Studio
   Cada layout recebe a paleta do tema:
   c = { bg, fg, ac, ac2, ok, err, surf, dim }
   e devolve um .omp.json v4 valido.
   ============================================================ */
(function () {
  'use strict';

  const SCHEMA = 'https://raw.githubusercontent.com/JanDeDobbeleer/oh-my-posh/main/themes/schema.json';

  const seg = (type, props) => Object.assign({ type, style: 'plain' }, props || {});
  const txt = (template, props) => seg('text', Object.assign({ template }, props || {}));
  const blk = (alignment, segments, newline) => ({ type: 'prompt', alignment, newline: !!newline, segments });
  const omp = (blocks, extra) => Object.assign({ $schema: SCHEMA, version: 4, final_space: true, blocks }, extra || {});

  const status = (c, tpl, props) => seg('status', Object.assign({
    foreground: c.ok,
    foreground_templates: ['{{ if gt .Code 0 }}' + c.err + '{{ end }}'],
    options: { always_enabled: true },
    template: tpl || '\u276f'
  }, props || {}));

  const pathSeg = (c, props) => seg('path', Object.assign({
    foreground: c.fg,
    options: { style: 'folder', home_icon: '~', folder_icon: '..', folder_separator_icon: '/' },
    template: ' {{ .Path }} '
  }, props || {}));

  const gitSeg = (c, props) => seg('git', Object.assign({
    foreground: c.ac2,
    options: { branch_icon: '\ue0a0 ', fetch_status: true, fetch_stash_count: false, fetch_worktree_count: false },
    template: ' {{ .HEAD }}{{ if .Working.Changed }} \u25cf{{ end }} '
  }, props || {}));

  const timeSeg = (c, props) => seg('time', Object.assign({
    foreground: c.dim,
    options: { time_format: '15:04' },
    template: '{{ .CurrentDate | date .Format }}'
  }, props || {}));

  const osSeg = (c, props) => seg('os', Object.assign({
    foreground: c.ac,
    options: { windows: '\ue62a', linux: '\uf17c', macos: '\uf179' },
    template: '{{ .Icon }}'
  }, props || {}));

  const P = (type, props) => Object.assign({ style: 'powerline', powerline_symbol: '\ue0b0' }, props || {});

  window.LAYOUTS = [
    {
      id: 'sakura',
      nome: 'Sakura',
      desc: 'Powerline rosado e suave: usuario, caminho, branch e hora a direita.',
      tags: ['powerline', 'colorido'],
      build: (c) => omp([
        blk('left', [
          seg('session', P({ leading_powerline_symbol: '\ue0b6', background: c.ac, foreground: c.bg, template: ' {{ .UserName }} ' })),
          pathSeg(c, P({ background: c.surf, foreground: c.fg })),
          gitSeg(c, P({ background: c.ac2, foreground: c.bg }))
        ]),
        blk('right', [timeSeg(c)]),
        blk('left', [status(c, '\u276f', { foreground: c.ac })], true)
      ])
    },
    {
      id: 'essential',
      nome: 'Essential',
      desc: 'Uma linha limpa: caminho em destaque, branch discreto e seta.',
      tags: ['minimal'],
      build: (c) => omp([
        blk('left', [
          pathSeg(c, { foreground: c.ac, template: '{{ .Path }}' }),
          gitSeg(c, { foreground: c.dim, template: ' {{ .HEAD }}{{ if .Working.Changed }} \u25cf{{ end }}' }),
          status(c, ' \u276f')
        ])
      ])
    },
    {
      id: 'capsule',
      nome: 'Capsule',
      desc: 'Pílulas arredondadas em dois tons com shell e caminho.',
      tags: ['powerline', 'colorido'],
      build: (c) => omp([
        blk('left', [
          txt('\ue0b6', { background: c.ac, foreground: c.bg }),
          seg('shell', { background: c.ac, foreground: c.bg, template: ' {{ .Name }} ' }),
          txt('\ue0b4', { background: c.ac, foreground: c.bg }),
          txt(' ', { foreground: c.fg }),
          txt('\ue0b6', { background: c.ac2, foreground: c.bg }),
          pathSeg(c, { background: c.ac2, foreground: c.bg, options: { style: 'folder', home_icon: '~', folder_separator_icon: ' \ue0b1 ' }, template: ' {{ .Path }} ' }),
          txt('\ue0b4', { background: c.ac2, foreground: c.bg })
        ]),
        blk('left', [status(c, '\u276f')], true)
      ])
    },
    {
      id: 'aurora',
      nome: 'Aurora',
      desc: 'Duas linhas com usuario@host, caminho, branch, hora e execucao.',
      tags: ['colorido', 'info'],
      build: (c) => omp([
        blk('left', [
          txt('{{ .UserName }}', { foreground: c.ac }),
          txt('@', { foreground: c.dim }),
          txt('{{ .HostName }}', { foreground: c.ac2 }),
          pathSeg(c, { foreground: c.fg, template: '  {{ .Path }}' }),
          gitSeg(c, { foreground: c.ok, template: '  {{ .HEAD }} ' })
        ]),
        blk('right', [
          seg('executiontime', { foreground: c.dim, options: { style: 'austin', threshold: 0 }, template: '{{ .FormattedMs }} ' }),
          timeSeg(c)
        ]),
        blk('left', [status(c, '\u276f')], true)
      ])
    },
    {
      id: 'midnight',
      nome: 'Midnight',
      desc: 'Minimalista de verdade: caminho, git e seta, nada mais.',
      tags: ['minimal'],
      build: (c) => omp([
        blk('left', [
          pathSeg(c, { foreground: c.fg, template: '{{ .Path }}' }),
          gitSeg(c, { foreground: c.ac, template: '  {{ .HEAD }} ' }),
          status(c, '\u276f', { foreground: c.ac })
        ])
      ])
    },
    {
      id: 'glass-box',
      nome: 'Glass Box',
      desc: 'Caixa aberta em duas linhas com caminho e branch.',
      tags: ['caixa'],
      build: (c) => omp([
        blk('left', [
          txt('\u256d\u2500 ', { foreground: c.ac }),
          txt('{{ .UserName }}', { foreground: c.fg }),
          txt('@', { foreground: c.dim }),
          txt('{{ .HostName }}', { foreground: c.ac2 })
        ]),
        blk('left', [
          txt('\u2502 ', { foreground: c.ac }),
          pathSeg(c, { foreground: c.fg, template: '{{ .Path }}' }),
          gitSeg(c, { foreground: c.ac2, template: '  {{ .HEAD }} ' })
        ], true),
        blk('left', [txt('\u2570\u2500 ', { foreground: c.ac }), status(c, '\u276f', { foreground: c.ac })], true)
      ])
    },
    {
      id: 'powerline-duo',
      nome: 'Powerline Duo',
      desc: 'Faixa dupla: SO, shell, caminho e git com hora na direita.',
      tags: ['powerline', 'colorido', 'info'],
      build: (c) => omp([
        blk('left', [
          osSeg(c, P({ leading_powerline_symbol: '\ue0b6', background: c.surf, foreground: c.ac, template: ' {{ .Icon }} ' })),
          seg('shell', P({ background: c.ac2, foreground: c.bg, template: ' {{ .Name }} ' })),
          pathSeg(c, P({ background: c.ac, foreground: c.bg })),
          gitSeg(c, P({ background: c.ok, foreground: c.bg }))
        ]),
        blk('right', [timeSeg(c)]),
        blk('left', [status(c, '\u276f')], true)
      ])
    },
    {
      id: 'tokyo',
      nome: 'Tokyo',
      desc: 'Azul noturno com bloco de sessao e caminho completo.',
      tags: ['powerline', 'colorido'],
      build: (c) => omp([
        blk('left', [
          seg('session', P({ leading_powerline_symbol: '\ue0b6', background: c.ac, foreground: c.bg, template: ' {{ .UserName }} ' })),
          pathSeg(c, P({ background: c.surf, foreground: c.fg, options: { style: 'full' } }))
        ]),
        blk('right', [timeSeg(c, { foreground: c.ac2 })]),
        blk('left', [gitSeg(c, { foreground: c.ac2 }), status(c, ' \u276f')], true)
      ])
    },
    {
      id: 'double-box',
      nome: 'Double Box',
      desc: 'Moldura de linha dupla ao redor do caminho e do branch.',
      tags: ['caixa'],
      build: (c) => omp([
        blk('left', [
          txt('\u2554\u2550[ ', { foreground: c.ac }),
          pathSeg(c, { foreground: c.fg, template: '{{ .Path }}' }),
          gitSeg(c, { foreground: c.ac2, template: ' \u2502{{ .HEAD }} ' }),
          txt(']', { foreground: c.ac })
        ]),
        blk('left', [txt('\u255a\u2550 ', { foreground: c.ac }), status(c, '\u276f')], true)
      ])
    },
    {
      id: 'neon',
      nome: 'Neon',
      desc: 'Linha dupla com destaque neon no usuario e no branch.',
      tags: ['neon', 'colorido'],
      build: (c) => omp([
        blk('left', [
          txt('\u2726 ', { foreground: c.ac }),
          txt('{{ .UserName }}', { foreground: c.ac }),
          txt(' \u2502 ', { foreground: c.dim }),
          pathSeg(c, { foreground: c.fg, template: '{{ .Folder }}' }),
          gitSeg(c, { foreground: c.ac2, template: '  {{ .HEAD }} ' })
        ]),
        blk('right', [timeSeg(c, { foreground: c.dim })]),
        blk('left', [status(c, '\u03bb', { foreground: c.ac })], true)
      ])
    },
    {
      id: 'root-shell',
      nome: 'Root Shell',
      desc: 'Prompt de operador: usuario e host entre colchetes e cifrao.',
      tags: ['hacker'],
      build: (c) => omp([
        blk('left', [
          txt('[', { foreground: c.dim }),
          txt('{{ .UserName }}', { foreground: c.ac }),
          txt('@', { foreground: c.dim }),
          txt('{{ .HostName }}', { foreground: c.ac2 }),
          txt(']', { foreground: c.dim }),
          pathSeg(c, { foreground: c.fg, template: ' {{ .Path }}' }),
          gitSeg(c, { foreground: c.ok, template: ' \u2502{{ .HEAD }} ' }),
          status(c, ' $')
        ])
      ])
    },
    {
      id: 'matrix',
      nome: 'Matrix',
      desc: 'Classico em duas linhas: usuario@maquina, caminho e seta.',
      tags: ['hacker'],
      build: (c) => omp([
        blk('left', [txt('{{ .UserName }}@{{ .HostName }}', { foreground: c.ok })]),
        blk('left', [
          pathSeg(c, { foreground: c.ok, template: '{{ .Path }}' }),
          gitSeg(c, { foreground: c.ac, template: ' ::{{ .HEAD }}' })
        ], true),
        blk('left', [status(c, '> ', { foreground: c.ok })], true)
      ])
    },
    {
      id: 'blood',
      nome: 'Blood',
      desc: 'Vermelho dominante com marca de erro e branch a direita.',
      tags: ['colorido'],
      build: (c) => omp([
        blk('left', [
          txt('\u2716 ', { foreground: c.err }),
          txt('{{ .UserName }}', { foreground: c.err }),
          pathSeg(c, { foreground: c.fg, template: ' {{ .Path }}' })
        ]),
        blk('right', [gitSeg(c, { foreground: c.err, template: ' {{ .HEAD }} ' })]),
        blk('left', [status(c, '\u276f', { foreground: c.err })], true)
      ])
    },
    {
      id: 'retro-dos',
      nome: 'Retro DOS',
      desc: 'C:\\> no comeco e caminho atual, como nos anos 90.',
      tags: ['retro'],
      build: (c) => omp([
        blk('left', [
          txt('C:\\> ', { foreground: c.ok }),
          pathSeg(c, { foreground: c.fg, template: '{{ .Path }}' }),
          gitSeg(c, { foreground: c.ac2, template: ' {{ .HEAD }} ' }),
          status(c, ' $', { foreground: c.ok })
        ])
      ])
    },
    {
      id: 'whisper',
      nome: 'Whisper',
      desc: 'Discreto: apenas icone, caminho, branch e seta fina.',
      tags: ['minimal'],
      build: (c) => omp([
        blk('left', [
          txt('\u25c8 ', { foreground: c.ac }),
          pathSeg(c, { foreground: c.fg, template: '{{ .Path }}' }),
          gitSeg(c, { foreground: c.dim, template: ' {{ .HEAD }}' }),
          status(c, ' \u25c8', { foreground: c.ac })
        ])
      ])
    },
    {
      id: 'rose-line',
      nome: 'Rose Line',
      desc: 'Sessao e caminho em fita, seta dupla e hora discreta.',
      tags: ['powerline', 'colorido'],
      build: (c) => omp([
        blk('left', [
          seg('session', P({ leading_powerline_symbol: '\ue0b6', background: c.ac2, foreground: c.bg, template: ' {{ .UserName }} ' })),
          pathSeg(c, P({ background: c.surf, foreground: c.fg })),
          gitSeg(c, P({ background: c.ac, foreground: c.bg }))
        ]),
        blk('left', [status(c, '\u276f\u276f', { foreground: c.ac })], true)
      ])
    }
  ];
})();
