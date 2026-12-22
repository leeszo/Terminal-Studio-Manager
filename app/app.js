/* ============================================================
   Terminal Studio - interface AMOLED
   Temas com fundo, logo ASCII e prompt OMP; layouts; catálogo;
   aparência; backup/reversão; criação e ASCII Lab.
   ============================================================ */
'use strict';

const S = {
  data: null,
  gallery: [],
  locais: [],
  buscaPosh: '',
  buscaTemas: '',
  filtroTemas: 'todos',
  filtroLayout: 'todos',
  apSlug: null,
  apTheme: null,
  editor: null,
  criarEsq: null,
  criarSimbolo: '\u276f',
  logoReq: 0,
  prevFundo: null,
  prevLogo: null,
  logoTextos: {}
};

const CORES = [
  'background', 'foreground', 'cursorColor', 'selectionBackground',
  'black', 'red', 'green', 'yellow', 'blue', 'purple', 'cyan', 'white',
  'brightBlack', 'brightRed', 'brightGreen', 'brightYellow',
  'brightBlue', 'brightPurple', 'brightCyan', 'brightWhite'
];

const SELOS = {
  background: 'fundo', foreground: 'texto', cursorColor: 'cursor', selectionBackground: 'seleção'
};

// ---------- utilidades ----------
const $ = (sel, el = document) => el.querySelector(sel);
const $$ = (sel, el = document) => Array.from(el.querySelectorAll(sel));
const esc = (s) => String(s === null || s === undefined ? '' : s).replace(/[&<>"']/g, (c) => ({ '&': '&amp;', '<': '&lt;', '>': '&gt;', '"': '&quot;', "'": '&#39;' }[c]));
const nomeCurto = (p) => {
  if (!p) return '(nenhum)';
  const partes = String(p).split(/[\\/]/);
  return partes[partes.length - 1];
};
const encurtar = (s, n) => {
  s = String(s || '');
  return s.length > n ? s.slice(0, Math.max(1, n - 1)) + '\u2026' : s;
};
const hora = () => new Date().toLocaleTimeString('pt-BR', { hour: '2-digit', minute: '2-digit', second: '2-digit' });

function hexRgb(h) {
  h = String(h || '#000000').replace('#', '');
  if (h.length === 3) h = h.split('').map((c) => c + c).join('');
  if (!/^[0-9a-fA-F]{6}$/.test(h)) return [0, 0, 0];
  return [parseInt(h.slice(0, 2), 16), parseInt(h.slice(2, 4), 16), parseInt(h.slice(4, 6), 16)];
}
function mix(a, b, t) {
  const A = hexRgb(a), B = hexRgb(b);
  const c = A.map((v, i) => Math.round(v + (B[i] - v) * t));
  return '#' + c.map((v) => Math.max(0, Math.min(255, v)).toString(16).padStart(2, '0')).join('').toUpperCase();
}
const rgbDe = (hex) => hexRgb(hex).join(', ');
const corSeg = (v) => (/^#[0-9a-fA-F]{6}$/.test(String(v || '')) ? String(v) : '');
const palette = (e) => {
  e = e || {};
  const bg = corSeg(e.background) || '#080B11';
  const fg = corSeg(e.foreground) || '#E9EDF4';
  return {
    bg, fg,
    ac: corSeg(e.cursorColor) || corSeg(e.green) || '#1ED760',
    ac2: corSeg(e.purple) || corSeg(e.blue) || '#5865F2',
    ok: corSeg(e.green) || corSeg(e.brightGreen) || '#1ED760',
    err: corSeg(e.red) || corSeg(e.brightRed) || '#FF5C8A',
    surf: mix(bg, fg, 0.16),
    dim: mix(bg, fg, 0.45)
  };
};
function swatches(e, n) {
  e = e || {};
  const arr = [e.background, e.foreground, e.cursorColor, e.red, e.green, e.blue, e.purple, e.cyan, e.yellow]
    .filter((v) => corSeg(v));
  return Array.from(new Set(arr)).slice(0, n || 6);
}
function asciiPreview(texto, maxLinhas, maxCols) {
  if (!texto) return '';
  let linhas = String(texto).replace(/\r/g, '').split('\n');
  while (linhas.length && !linhas[0].trim()) linhas.shift();
  while (linhas.length && !linhas[linhas.length - 1].trim()) linhas.pop();
  linhas = linhas.slice(0, maxLinhas).map((l) => (l.length > maxCols ? l.slice(0, maxCols) : l.replace(/\s+$/, '')));
  return linhas.join('\n');
}
function assetUrl(slug, tipo) {
  return `/api/asset?slug=${encodeURIComponent(slug)}&tipo=${encodeURIComponent(tipo)}`;
}
function assetPathUrl(p) {
  return `/api/asset?path=${encodeURIComponent(p)}`;
}
function log(texto, tipo = 'ok') {
  const box = $('#log');
  if (!box) return;
  const ph = box.querySelector('.log-line.dim');
  if (ph) ph.remove();
  const linha = document.createElement('div');
  linha.className = 'log-line ' + tipo;
  linha.innerHTML = `<span class="h">${hora()}</span><span>${esc(texto)}</span>`;
  box.prepend(linha);
}

let toastTimer = null;
function toast(msg, err = false) {
  const el = $('#toast');
  if (!el) return;
  el.textContent = msg;
  el.className = 'toast show' + (err ? ' err' : '');
  clearTimeout(toastTimer);
  toastTimer = setTimeout(() => { el.className = 'toast'; }, 3600);
}

async function api(path, body) {
  const opt = body === undefined ? {} : {
    method: 'POST',
    headers: { 'Content-Type': 'application/json' },
    body: JSON.stringify(body)
  };
  const r = await fetch(path, opt);
  let j = {};
  try { j = await r.json(); } catch (e) { }
  if (!r.ok) throw new Error(j.erro || ('Falha HTTP ' + r.status));
  return j;
}

// ---------- tema da interface ----------
const UI_TEMAS = ['marin-kitagawa', 'verde', 'tokyo', 'ambar', 'sangue', 'gelo', 'violeta', 'mono', 'dark-matter', 'spirit-blossom', 'your-name', 'basic', 'loly', 'gojo', 'darling', 'saber', 'evangelion', 'ocean', 'astolfo', 'black-city', 'terminal', 'custom'];
const UI_NOMES = {
  'marin-kitagawa': 'Marin Kitagawa', 'verde': 'Verde fósforo', 'tokyo': 'Tokyo Night', 'ambar': 'Âmbar',
  'sangue': 'Sangue', 'gelo': 'Gelo', 'violeta': 'Violeta', 'mono': 'Monocromado', 'dark-matter': 'Dark Matter',
  'spirit-blossom': 'Spirit Blossom', 'your-name': 'Your Name', 'basic': 'Basic Background', 'loly': 'Loly',
  'gojo': 'Gojo Purple', 'darling': 'Darling', 'saber': 'Saber', 'evangelion': 'Evangelion', 'ocean': 'Ocean',
  'astolfo': 'Astolfo', 'black-city': 'Black City', 'terminal': 'Seguir o terminal', 'custom': 'Personalizado'
};
let matrixRgb = '238, 237, 154';
let UI_ATUAL = 'marin-kitagawa';

function setVar(nome, valor) { document.body.style.setProperty(nome, valor); }
const VARS_CUSTOM = ['--bg', '--bg-2', '--surface', '--surface-2', '--surface-3', '--neon', '--neon-rgb', '--cyan', '--cyan-rgb', '--red', '--red-rgb', '--line', '--line-2', '--text', '--muted', '--dim', '--ok', '--accent-ink', '--accent-text'];
function limparCustom() { VARS_CUSTOM.forEach((n) => document.body.style.removeProperty(n)); }

function setCustomTheme(ac, bg, tx, extras) {
  extras = extras || {};
  document.body.dataset.ui = 'custom';
  limparCustom();
  ac = corSeg(ac) || '#eeed9a';
  bg = corSeg(bg) || '#0b0b07';
  tx = corSeg(tx) || '#faf7ee';
  const cy = mix(ac, '#ffffff', 0.45);
  const red = corSeg(extras.red) || '#ff4d7d';
  const vars = {
    '--bg': bg,
    '--bg-2': mix(bg, '#000000', 0.25),
    '--surface': mix(bg, tx, 0.06),
    '--surface-2': mix(bg, tx, 0.11),
    '--surface-3': mix(bg, tx, 0.17),
    '--neon': ac,
    '--neon-rgb': rgbDe(ac),
    '--cyan': cy,
    '--cyan-rgb': rgbDe(cy),
    '--red': red,
    '--red-rgb': rgbDe(red),
    '--line': mix(bg, tx, 0.18),
    '--line-2': mix(bg, tx, 0.30),
    '--text': tx,
    '--muted': mix(bg, tx, 0.58),
    '--dim': mix(bg, tx, 0.38),
    '--ok': corSeg(extras.ok) || '#74ce93',
    '--accent-ink': mix(bg, '#000000', 0.35),
    '--accent-text': mix(bg, tx, 0.58)
  };
  Object.keys(vars).forEach((k) => setVar(k, vars[k]));
  matrixRgb = rgbDe(ac);
}

function aplicarUITema(t) {
  if (!UI_TEMAS.includes(t)) t = 'marin-kitagawa';
  UI_ATUAL = t;
  const box = $('#ui-custom');
  if (box) box.hidden = !(t === 'custom');

  if (t === 'terminal' || t === 'custom') {
    let ac = '#7aa2f7', bg = '#0b0e14', tx = '#d6def7', extras = {};
    if (t === 'terminal' && S.data && S.data.temas && S.data.temas.length) {
      const tema = S.data.temas.find((x) => x.ativo) || S.data.temas[0];
      const e = tema.esquema || {};
      bg = e.background || bg;
      tx = e.foreground || tx;
      ac = e.cursorColor || e.green || ac;
      extras = { red: e.red || '#ff3d6e', ok: e.green || '#74ce93' };
    } else if (t === 'custom') {
      ac = ($('#ui-c1') && $('#ui-c1').value) || ac;
      bg = ($('#ui-c2') && $('#ui-c2').value) || bg;
      tx = ($('#ui-c3') && $('#ui-c3').value) || tx;
      try { localStorage.setItem('ts-ui-custom', JSON.stringify({ ac, bg, tx })); } catch (e) { }
    }
    setCustomTheme(ac, bg, tx, extras);
  } else {
    document.body.dataset.ui = t;
    limparCustom();
    try {
      const v = getComputedStyle(document.body).getPropertyValue('--neon-rgb').trim();
      if (v) matrixRgb = v;
    } catch (e) { }
  }

  try { localStorage.setItem('ts-ui-v3', t); } catch (e) { }
  renderUILista();
}

function renderUILista() {
  const box = $('#lista-ui-temas');
  if (!box) return;
  box.innerHTML = UI_TEMAS.map((t) => `<button class="chip ${t === UI_ATUAL ? 'ativo' : ''}" data-uitema="${esc(t)}">${esc(UI_NOMES[t] || t)}</button>`).join('');
}

// ---------- modal ----------
let modalResolve = null;
function confirmar(titulo, texto) {
  return new Promise((resolve) => {
    modalResolve = resolve;
    $('#modal-title').textContent = titulo;
    $('#modal-text').textContent = texto;
    $('#modal').hidden = false;
  });
}
function fecharModal(v) {
  const m = $('#modal');
  if (m) m.hidden = true;
  if (modalResolve) { modalResolve(v); modalResolve = null; }
}

// ---------- navegação ----------
async function irPara(view) {
  $$('.nav-item').forEach((b) => b.classList.toggle('active', b.dataset.view === view));
  $$('.view').forEach((v) => v.classList.toggle('active', v.id === 'view-' + view));
  const dr = $('#drawer-tema');
  if (dr) dr.hidden = true;
  fecharAjuda();
  try { window.scrollTo(0, 0); } catch (e) { }
  if (view === 'aparencia') {
    if (!S.apSlug) {
      const slug = ($('#ap-tema') && $('#ap-tema').value) || (S.data && S.data.ativo);
      if (slug) await carregarTemaAp(slug);
    }
  }
  if (view === 'layouts') {
    const sel = $('#lay-tema');
    if (sel && !sel.value && S.data && S.data.ativo) sel.value = S.data.ativo;
    renderLayouts();
    await abrirEditorOmp(false, true);
  }
}

// ---------- carregamento ----------
async function carregarTudo() {
  try {
    S.data = await api('/api/state');
    const d = S.data;
    if ($('#pill-ativo')) $('#pill-ativo').textContent = d.ativo ? 'ativo: ' + d.ativo : 'nenhum tema ativo';
    if ($('#badge-temas')) $('#badge-temas').textContent = d.temas.length;
    if ($('#badge-backups')) $('#badge-backups').textContent = d.backups.length;
    if ($('#badge-layouts')) $('#badge-layouts').textContent = (window.LAYOUTS || []).length;
    renderInicio();
    renderTemas();
    renderBackups();
    preencherSeletorTemas();
    preencherWT();
    preencherCriar();
    if (UI_ATUAL === 'terminal') aplicarUITema('terminal');
  } catch (e) {
    toast('Não consegui carregar o estado: ' + e.message, true);
  }
}

async function carregarCatalogo() {
  try {
    const g = await api('/api/omp-gallery');
    S.gallery = (g.nomes && g.nomes.length) ? g.nomes : (window.OMP_FALLBACK || []);
    S.locais = g.local || [];
  } catch (e) {
    S.gallery = window.OMP_FALLBACK || [];
  }
  renderPosh();
  renderInicio();
  if (S.data) renderLayouts();
}

// ---------- início ----------
function renderHero(ativo) {
  const box = $('#inicio-preview');
  if (!box) return;
  if (!ativo) {
    box.innerHTML = '<div class="empty">Nenhum tema ativo. Escolha um em Meus temas.</div>';
    return;
  }
  const e = ativo.esquema || {};
  const sw = swatches(e, 6);
  const bgUrl = ativo.fundoOk ? assetUrl(ativo.slug, 'fundo') : '';
  let logoHtml = '';
  if (ativo.logoOk && ativo.logoTexto && ativo.logoPreview) {
    logoHtml = `<pre class="hp-logo">${esc(asciiPreview(ativo.logoPreview, 10, 74))}</pre>`;
  } else if (ativo.logoOk && !ativo.logoTexto) {
    logoHtml = `<img class="hp-logo" src="${assetUrl(ativo.slug, 'logo')}" alt="logo ${esc(ativo.nome)}" style="flex:1;min-width:0;width:0;height:82px;object-fit:contain;object-position:left bottom">`;
  } else if (ativo.logoOk) {
    logoHtml = `<div class="hp-logo dim" style="font-size:9px;align-self:center">ASCII grande demais para prévia</div>`;
  }
  const meta = [ativo.omp || 'sem prompt', ativo.fundoOk ? 'com fundo' : 'sem fundo', ativo.logoOk ? (ativo.logoTexto ? 'com ASCII' : 'com logo') : 'sem logo'].join(' · ');
  const cur = corSeg(e.cursorColor) || corSeg(e.green) || '#ff5c8a';
  const promptCor = cur;
  box.innerHTML = `
    <div class="hp">
      ${bgUrl ? `<img class="hp-bg" src="${bgUrl}" alt="">` : ''}
      <div class="hp-top">
        <span class="pill ok">${ativo.ativo ? 'tema ativo' : 'tema da casa'}</span>
        <div class="hp-swatches">${sw.map((c) => `<span class="swatch" style="background:${esc(c)}"></span>`).join('')}</div>
      </div>
      <div class="hp-main">
        ${logoHtml}
        <div class="hp-info">
          <div class="hp-name">${esc(ativo.nome)}</div>
          <div class="hp-meta">${esc(meta)}</div>
          <div class="hp-prompt">
            <span style="color:${esc(promptCor)};font-weight:700">&#10095;</span>
            <span style="color:${esc(e.foreground || '#fff')}">~/${esc(ativo.slug)}</span>
            <span style="color:${esc(e.purple || e.blue || promptCor)};opacity:.85">main</span>
          </div>
        </div>
      </div>
      <div class="hp-actions">
        <button class="btn small" data-action="aplicar" data-slug="${esc(ativo.slug)}"><svg><use href="#i-play"/></svg> Aplicar</button>
        <button class="ghost small" data-action="editar" data-slug="${esc(ativo.slug)}"><svg><use href="#i-sliders"/></svg> Editar</button>
        <button class="ghost small" data-action="prompt-tema" data-slug="${esc(ativo.slug)}"><svg><use href="#i-code"/></svg> Prompt</button>
      </div>
    </div>`;
}

function renderInicio() {
  const d = S.data;
  if (!d) return;
  const ativo = d.temas.find((t) => t.ativo) || d.temas[0];
  const layouts = (window.LAYOUTS || []).length;
  const combos = d.temas.length * Math.max(layouts, 1) * Math.max(S.gallery.length, 1);
  const completos = d.temas.filter((t) => t.completo).length;
  const comFundo = d.temas.filter((t) => t.fundoOk).length;
  const cards = $('#cards-resumo');
  if (cards) {
    cards.innerHTML = `
      <div class="stat"><div class="k">Tema ativo</div><div class="v">${esc(ativo ? ativo.nome : 'nenhum')}</div><div class="s">${esc(ativo && ativo.esquema && ativo.esquema.background ? ativo.esquema.background : 'aplique um tema')}</div></div>
      <div class="stat"><div class="k">Temas</div><div class="v">${d.temas.length}</div><div class="s">${completos} completos · ${comFundo} com fundo</div></div>
      <div class="stat"><div class="k">Layouts</div><div class="v">${layouts}</div><div class="s">modelos de prompt</div></div>
      <div class="stat"><div class="k">Combinações</div><div class="v">${combos.toLocaleString('pt-BR')}</div><div class="s">tema x layout x prompt</div></div>`;
  }

  const c = d.caminhos || {};
  const linhas = [
    ['Perfil do PowerShell', c.perfil && c.perfil.ok, c.perfil && c.perfil.arquivo],
    ['PATH do usuário', c.path && c.path.ok, (c.path && c.path.valor) || '(sem entrada)'],
    ['Windows Terminal', c.wt && c.wt.ok, c.wt && c.wt.arquivo],
    ['WezTerm', c.wezterm && c.wezterm.ok, c.wezterm && c.wezterm.arquivo]
  ];
  const boxCaminhos = $('#lista-caminhos');
  if (boxCaminhos) {
    boxCaminhos.innerHTML = linhas.map(([nome, ok, arq]) => `
      <div class="path-row">
        <div class="icon">${ok ? '<svg><use href="#i-check"/></svg>' : '<svg><use href="#i-alert"/></svg>'}</div>
        <div class="txt"><b>${esc(nome)}</b><span>${esc(arq || '')}</span></div>
        <span class="pill ${ok ? 'ok' : 'bad'}">${ok ? 'ok' : 'desatualizado'}</span>
      </div>`).join('');
  }

  renderHero(ativo);
}

// ---------- meus temas ----------
function logoBoxTema(t) {
  if (t.logoOk) {
    if (t.logoTexto) {
      if (t.logoPreview) return `<div class="ascii-box">${esc(asciiPreview(t.logoPreview, 9, 88))}</div>`;
      return '<div class="ascii-box vazio">ASCII grande demais para a prévia</div>';
    }
    return `<div class="ascii-box"><img src="${assetUrl(t.slug, 'logo')}" alt="logo ${esc(t.nome)}" loading="lazy"></div>`;
  }
  return '<div class="ascii-box vazio">sem logo ASCII</div>';
}

function atualizarChipsTemas() {
  const d = S.data;
  if (!d) return;
  const cnt = {
    todos: d.temas.length,
    completos: d.temas.filter((t) => t.completo).length,
    fundo: d.temas.filter((t) => t.fundoOk).length,
    logo: d.temas.filter((t) => t.logoOk).length,
    omp: d.temas.filter((t) => t.ompOk).length
  };
  const rot = { todos: 'Todos', completos: 'Completos', fundo: 'Com fundo', logo: 'Com ASCII', omp: 'Com prompt' };
  $$('#filtros-temas .chip').forEach((c) => {
    const f = c.dataset.filter;
    if (f && rot[f]) {
      c.textContent = `${rot[f]} ${cnt[f] || 0}`;
      c.classList.toggle('ativo', f === S.filtroTemas);
    }
  });
}

function renderTemas() {
  const d = S.data;
  if (!d) return;
  const box = $('#grade-temas');
  if (!box) return;
  atualizarChipsTemas();
  const busca = S.buscaTemas.trim().toLowerCase();
  let lista = d.temas.filter((t) => (t.nome + ' ' + t.slug + ' ' + (t.omp || '')).toLowerCase().includes(busca));
  const filtros = {
    completos: (t) => !!t.completo,
    fundo: (t) => !!t.fundoOk,
    logo: (t) => !!t.logoOk,
    omp: (t) => !!t.ompOk
  };
  if (filtros[S.filtroTemas]) lista = lista.filter(filtros[S.filtroTemas]);
  if (!lista.length) {
    box.innerHTML = '<div class="empty">Nenhum tema com esse filtro.</div>';
    return;
  }
  box.innerHTML = lista.map((t) => {
    const e = t.esquema || {};
    const sw = swatches(e, 6);
    const coverImg = t.fundoOk ? `<img src="${assetUrl(t.slug, 'fundo')}" alt="fundo de ${esc(t.nome)}" loading="lazy">` : '';
    let coverStyle = '';
    if (!t.fundoOk) {
      const bg = corSeg(e.background) || '#0d1017';
      const cur = corSeg(e.cursorColor) || corSeg(e.green) || '#ff5c8a';
      const ac2 = corSeg(e.purple) || corSeg(e.blue) || cur;
      coverStyle = ` style="background:linear-gradient(135deg, ${esc(bg)} 0%, ${esc(mix(bg, cur, 0.45))} 58%, ${esc(mix(bg, ac2, 0.55))} 100%)"`;
    }
    const coverPill = t.ativo ? '<span class="pill ok">ativo</span>' : (t.completo ? '<span class="pill ok">completo</span>' : '');
    const ompTag = t.ompOk
      ? `<span class="pill" title="${esc(t.omp || '')}">${esc(encurtar((t.omp || '').replace(/\.omp\.json$/i, ''), 20))}</span>`
      : '<span class="pill bad">sem prompt</span>';
    const fundoTag = t.fundoOk
      ? `<span class="pill ok" title="${esc(t.fundo || '')}">fundo</span>`
      : '<span class="pill">sem fundo</span>';
    const logoTag = t.logoOk
      ? `<span class="pill ok" title="${esc(t.logo || '')}">${t.logoTexto ? 'ASCII' : 'logo'}</span>`
      : '<span class="pill">sem logo</span>';
    return `
      <article class="theme-card${t.ativo ? ' ativo' : ''}">
        <div class="tc-cover"${coverStyle}>
          ${coverImg}
          ${coverPill}
          <div class="tc-name">${esc(t.nome)}</div>
        </div>
        <div class="tc-body">
          ${logoBoxTema(t)}
          <div class="tc-tags">${ompTag}${fundoTag}${logoTag}</div>
          <div class="tc-foot">
            <div class="swatches">${sw.map((c) => `<span class="swatch" style="background:${esc(c)}"></span>`).join('')}</div>
            <span class="mini" style="margin:0">${t.opacidade != null ? esc(t.opacidade) + '%' : ''}</span>
          </div>
          <div class="tc-acoes">
            <button class="btn small" data-action="aplicar" data-slug="${esc(t.slug)}"><svg><use href="#i-play"/></svg> Aplicar</button>
            <button class="ghost small" data-action="editar" data-slug="${esc(t.slug)}"><svg><use href="#i-sliders"/></svg> Editar</button>
            <button class="ghost small" data-action="prompt-tema" data-slug="${esc(t.slug)}" title="Abrir o prompt no editor" aria-label="Abrir o prompt no editor"><svg><use href="#i-code"/></svg></button>
          </div>
        </div>
      </article>`;
  }).join('');
}

// ---------- layouts ----------
const LAY_LABEL = {
  session: 'gabri@desktop', path: '~/projeto', git: 'main', status: '\u276f', time: '14:30',
  executiontime: '120ms', os: '\u25a3', shell: 'pwsh', text: 'texto', exit: 'ok'
};

function paletaDosLayouts() {
  const sel = $('#lay-tema');
  const slug = (sel && sel.value) || (S.data && S.data.ativo);
  const t = S.data && S.data.temas ? (S.data.temas.find((x) => x.slug === slug) || S.data.temas.find((x) => x.ativo)) : null;
  return palette(t && t.esquema);
}

function previewLayout(lay, pal) {
  let omp;
  try { omp = lay.build(pal); } catch (e) { return `<span class="lp-t">${esc(e.message)}</span>`; }
  const blk = (omp.blocks || []).find((b) => b.alignment === 'left') || (omp.blocks || [])[0];
  const segs = ((blk && blk.segments) || []).slice(0, 5);
  const partes = [];
  segs.forEach((sg) => {
    let txt = LAY_LABEL[sg.type];
    if (!txt && sg.type === 'text') {
      const raw = String(sg.template || '').replace(/\{\{[^}]*\}\}/g, '').replace(/<[^>]+>/g, '').trim();
      txt = raw || '\u00b7';
    }
    if (!txt) txt = sg.type || '?';
    txt = encurtar(txt, 15);
    const bg = corSeg(sg.background);
    const fg = corSeg(sg.foreground) || pal.fg;
    if (bg) partes.push(`<span class="lp-b" style="background:${esc(bg)};width:12px"></span>`);
    partes.push(`<span class="lp-t" style="color:${esc(fg)}">${esc(txt)}</span>`);
  });
  return partes.join('') || '<span class="lp-t">(vazio)</span>';
}

function renderLayouts() {
  const grid = $('#grade-layouts');
  if (!grid) return;
  const layouts = window.LAYOUTS || [];
  if ($('#badge-layouts')) $('#badge-layouts').textContent = layouts.length;
  const pal = paletaDosLayouts();
  const lista = layouts.filter((l) => S.filtroLayout === 'todos' || (l.tags || []).includes(S.filtroLayout));
  if (!lista.length) {
    grid.innerHTML = '<div class="empty">Nenhum layout com esse filtro.</div>';
    return;
  }
  grid.innerHTML = lista.map((l) => `
    <article class="layout-card">
      <div class="lc-head">
        <span class="lc-nome">${esc(l.nome)}</span>
        <span class="pill">${esc(l.id)}</span>
      </div>
      <div class="lc-desc">${esc(l.desc)}</div>
      <div class="lp">${previewLayout(l, pal)}</div>
      <div class="lc-tags">${(l.tags || []).map((t) => `<span class="chip">${esc(t)}</span>`).join('')}</div>
      <div class="lc-acoes">
        <button class="ghost small" data-action="layout-salvar" data-layout="${esc(l.id)}"><svg><use href="#i-check"/></svg> Salvar</button>
        <button class="btn small" data-action="layout-aplicar" data-layout="${esc(l.id)}"><svg><use href="#i-play"/></svg> Aplicar</button>
      </div>
    </article>`).join('');
}

async function aplicarLayout(id, aplicar) {
  const lay = (window.LAYOUTS || []).find((l) => l.id === id);
  if (!lay) return;
  const sel = $('#lay-tema');
  const slug = (sel && sel.value) || (S.data && S.data.ativo);
  if (!slug) { toast('Escolha um tema primeiro.', true); return; }
  const tema = S.data && S.data.temas ? S.data.temas.find((t) => t.slug === slug) : null;
  if (!tema) { toast('Tema não encontrado.', true); return; }
  try {
    const omp = lay.build(palette(tema.esquema));
    await api('/api/omp/save', { slug, id: lay.id, omp, aplicar });
    toast(`Layout ${lay.nome} ${aplicar ? 'aplicado' : 'salvo'} em ${tema.nome}.`);
    log(`Layout "${lay.nome}" ${aplicar ? 'aplicado' : 'salvo'} no tema ${slug}.`);
    await carregarTudo();
    renderLayouts();
    if (S.apSlug === slug) await carregarTemaAp(slug);
    await abrirEditorOmp(false, true);
  } catch (e) {
    toast('Erro no layout: ' + e.message, true);
    log('Erro no layout: ' + e.message, 'err');
  }
}

// ---------- editor de prompt ----------
const TIPOS_SEG = ['path', 'git', 'status', 'time', 'executiontime', 'text', 'os', 'shell', 'session'];
const corHex = (v) => /^#[0-9a-fA-F]{6}$/.test(String(v || ''));

async function abrirEditorOmp(bak, silencioso) {
  const sel = $('#lay-tema');
  const slug = (sel && sel.value) || (S.data && S.data.ativo);
  if (!slug) { if (!silencioso) toast('Escolha um tema primeiro.', true); return; }
  try {
    const r = await api('/api/omp?slug=' + encodeURIComponent(slug) + (bak ? '&bak=1' : ''));
    if (!r.omp) {
      S.editor = null;
      renderEditorOmp();
      if ($('#editor-info')) $('#editor-info').textContent = '';
      if (!silencioso) toast('Esse tema não tem prompt .omp.json.', true);
      return;
    }
    S.editor = { slug, arquivo: r.arquivo, omp: r.omp, temBackup: r.temBackup, removidos: new Set() };
    renderEditorOmp();
    if ($('#editor-info')) $('#editor-info').textContent = `${r.arquivo}${bak ? ' (original)' : ''}`;
    if (!silencioso) toast(bak ? 'Prompt original carregado.' : 'Prompt carregado.');
  } catch (e) {
    if (!silencioso) toast('Erro ao carregar o prompt: ' + e.message, true);
  }
}

function renderEditorOmp() {
  const box = $('#editor-omp');
  if (!box) return;
  if (!S.editor) {
    box.innerHTML = '<div class="empty">Escolha um tema acima e clique em Carregar para editar o prompt.</div>';
    instalarAjuda();
    return;
  }
  const omp = S.editor.omp;
  const linhas = [];
  (omp.blocks || []).forEach((b, bi) => {
    (b.segments || []).forEach((sg, si) => {
      const key = bi + '-' + si;
      const bg = sg.background || '';
      const fg = sg.foreground || '';
      linhas.push(`
        <div class="path-row" data-bi="${bi}" data-si="${si}">
          <label class="switch" style="margin:0" title="usar este elemento">
            <input type="checkbox" data-seg-ativo ${S.editor.removidos.has(key) ? '' : 'checked'}>
            <span class="track"></span>
          </label>
          <div class="txt">
            <b>${esc(sg.type || 'text')} <span class="dim" style="font-weight:400">bloco ${bi + 1}</span></b>
            <span>${esc(String(sg.template || '').slice(0, 70) || '(sem template)')}</span>
          </div>
          <label class="cor-item" style="margin:0" title="cor do texto">
            ${corHex(fg) ? `<input type="color" data-seg-cor="foreground" value="${esc(fg)}">` : `<input type="text" data-seg-cor="foreground" value="${esc(fg)}" placeholder="texto" style="width:86px;min-height:26px;padding:3px 6px;font-size:10px">`}
            <span>texto</span>
          </label>
          <label class="cor-item" style="margin:0" title="cor do fundo">
            ${corHex(bg) ? `<input type="color" data-seg-cor="background" value="${esc(bg)}">` : `<input type="text" data-seg-cor="background" value="${esc(bg)}" placeholder="fundo" style="width:86px;min-height:26px;padding:3px 6px;font-size:10px">`}
            <span>fundo</span>
          </label>
        </div>`);
    });
  });
  box.innerHTML = `
    <div class="row gap wrap" style="margin-bottom:8px">
      <select id="add-seg" style="max-width:180px">${TIPOS_SEG.map((t) => `<option value="${t}">${t}</option>`).join('')}</select>
      <button class="ghost small" data-action="seg-add"><svg><use href="#i-plus"/></svg> Adicionar elemento</button>
      <span class="mini" style="margin:0">${linhas.length} elemento(s) no prompt</span>
    </div>` + (linhas.join('') || '<div class="empty">Prompt vazio.</div>');
  instalarAjuda();
}

function novoSegmento(tipo) {
  const base = { type: tipo, style: 'plain' };
  if (tipo === 'path') return Object.assign(base, { options: { style: 'folder', home_icon: '~' }, template: '{{.Path}}' });
  if (tipo === 'git') return Object.assign(base, { options: { branch_icon: ' ' }, template: ' {{.HEAD}}' });
  if (tipo === 'status') return Object.assign(base, { foreground_templates: ['{{if gt .Code 0}}#FF2D55{{end}}'], options: { always_enabled: true }, template: S.criarSimbolo || '\u276f' });
  if (tipo === 'time') return Object.assign(base, { options: { time_format: '15:04' }, template: '{{ .CurrentDate | date .Format }}' });
  if (tipo === 'executiontime') return Object.assign(base, { options: { style: 'austin', threshold: 0 }, template: '{{.FormattedMs}}' });
  if (tipo === 'os') return Object.assign(base, { template: '{{.Icon}}' });
  if (tipo === 'shell') return Object.assign(base, { template: ' {{.Name}} ' });
  if (tipo === 'session') return Object.assign(base, { template: ' {{.UserName}} ' });
  return Object.assign(base, { template: ' ' });
}

async function salvarEditorOmp(aplicar) {
  if (!S.editor) { toast('Carregue um prompt primeiro.', true); return; }
  try {
    const omp = JSON.parse(JSON.stringify(S.editor.omp));
    const linhas = $$('#editor-omp .path-row');
    const remover = new Set();
    const cores = {};
    linhas.forEach((row) => {
      const bi = row.dataset.bi, si = row.dataset.si;
      if (row.querySelector('[data-seg-ativo]') && !row.querySelector('[data-seg-ativo]').checked) remover.add(bi + '-' + si);
      const fg = row.querySelector('[data-seg-cor="foreground"]');
      const bg = row.querySelector('[data-seg-cor="background"]');
      cores[bi + '-' + si] = { foreground: fg ? fg.value : '', background: bg ? bg.value : '' };
    });
    omp.blocks.forEach((b, bi) => {
      b.segments = (b.segments || []).filter((sg, si) => !remover.has(bi + '-' + si));
      b.segments.forEach((sg, si) => {
        const c = cores[bi + '-' + si];
        if (!c) return;
        if (c.foreground) sg.foreground = c.foreground; else delete sg.foreground;
        if (c.background) sg.background = c.background; else delete sg.background;
      });
    });
    omp.blocks = omp.blocks.filter((b) => (b.segments || []).length > 0);
    await api('/api/omp/save', { slug: S.editor.slug, id: 'edit', omp, aplicar });
    toast(aplicar ? 'Prompt salvo e aplicado.' : 'Prompt salvo.');
    log(`Prompt de ${S.editor.slug} ${aplicar ? 'salvo e aplicado' : 'salvo'} (${Math.max(0, linhas.length - remover.size)} elementos).`);
    S.editor = null;
    await carregarTudo();
    await carregarCatalogo();
    if (S.apSlug === ($('#lay-tema') && $('#lay-tema').value)) await carregarTemaAp(S.apSlug);
    await abrirEditorOmp(false, true);
  } catch (e) {
    toast('Erro ao salvar o prompt: ' + e.message, true);
    log('Erro ao salvar prompt: ' + e.message, 'err');
  }
}

// ---------- outros temas (catálogo OMP) ----------
function renderPosh() {
  const grid = $('#grade-posh');
  if (!grid) return;
  const q = S.buscaPosh.trim().toLowerCase();
  const lista = S.gallery.filter((n) => n.toLowerCase().includes(q));
  if ($('#posh-contagem')) $('#posh-contagem').textContent = `${lista.length} de ${S.gallery.length} prompts no catálogo`;
  if (!lista.length) {
    grid.innerHTML = '<div class="empty">Nada encontrado. Tente outro nome.</div>';
  } else {
    grid.innerHTML = lista.slice(0, 400).map((n) => `
      <div class="posh-item">
        <span class="n" title="${esc(n)}">${esc(n)}</span>
        <button class="ghost" data-action="importar" data-nome="${esc(n)}" title="Importar como tema em Meus temas" aria-label="Importar ${esc(n)}"><svg><use href="#i-download"/></svg></button>
      </div>`).join('');
  }
  const loc = $('#posh-locais');
  if (loc) {
    const ordenados = S.locais.slice().sort((a, b) => a.localeCompare(b, 'pt-BR', { sensitivity: 'base' }));
    if (!ordenados.length) loc.innerHTML = '<span class="mini" style="margin:0">Nenhum prompt local ainda.</span>';
    else {
      const primeiros = ordenados.slice(0, 36);
      const resto = ordenados.length - primeiros.length;
      loc.innerHTML = primeiros.map((n) => `<span class="chip" title="${esc(n)}">${esc(n)}</span>`).join('') +
        (resto > 0 ? `<span class="pill" title="Use a busca para encontrar os demais">+${resto}</span>` : '');
    }
  }
}

// ---------- backup ----------
function renderBackups() {
  const d = S.data;
  const box = $('#lista-backups');
  if (!d || !box) return;
  if (!d.backups.length) {
    box.innerHTML = '<div class="empty">Nenhum snapshot ainda. Ao aplicar um tema, um backup é criado antes.</div>';
    return;
  }
  box.innerHTML = d.backups.map((b) => `
    <div class="path-row">
      <div class="icon"><svg><use href="#i-archive"/></svg></div>
      <div class="txt">
        <b>${esc(b.nome)}</b>
        <span>${esc(b.criado)} ${b.tema ? '· tema: ' + esc(b.tema) : ''}</span>
      </div>
      <div class="chips" style="margin-right:6px">
        ${b.temWT ? '<span class="pill">WT</span>' : ''}
        ${b.temWez ? '<span class="pill">Wez</span>' : ''}
        ${b.temPerfil ? '<span class="pill">perfil</span>' : ''}
      </div>
      <button class="ghost small" data-action="reverter" data-snap="${esc(b.nome)}"><svg><use href="#i-undo"/></svg> Reverter</button>
      ${b.temPerfil ? `<button class="ghost small danger" data-action="reverter-perfil" data-snap="${esc(b.nome)}">+ perfil</button>` : ''}
    </div>`).join('');
}

// ---------- aparência ----------
function preencherSeletorTemas() {
  const d = S.data;
  if (!d) return;
  const ativo = d.temas.find((t) => t.ativo);
  const opcoes = d.temas.map((t) => `<option value="${esc(t.slug)}">${esc(t.nome)}${t.ativo ? ' (ativo)' : ''}</option>`).join('');
  const selAp = $('#ap-tema');
  const selLay = $('#lay-tema');
  const layAntes = selLay ? selLay.value : '';
  if (selAp) selAp.innerHTML = opcoes;
  if (selLay) selLay.innerHTML = opcoes;
  if (selAp) {
    const alvo = (S.apSlug && d.temas.some((t) => t.slug === S.apSlug)) ? S.apSlug : (ativo ? ativo.slug : d.temas[0] && d.temas[0].slug);
    if (alvo) selAp.value = alvo;
  }
  if (selLay) {
    if (layAntes && d.temas.some((t) => t.slug === layAntes)) selLay.value = layAntes;
    else if (ativo) selLay.value = ativo.slug;
    else if (d.temas[0]) selLay.value = d.temas[0].slug;
  }
}

function opcoesComAtual(lista, atual, vazio) {
  const itens = [];
  if (vazio) itens.push(`<option value="">${esc(vazio)}</option>`);
  if (atual && !lista.includes(atual)) {
    itens.push(`<option value="${esc(atual)}" title="${esc(atual)}">atual: ${esc(nomeCurto(atual))}</option>`);
  }
  itens.push(...lista.map((p) => `<option value="${esc(p)}" title="${esc(p)}">${esc(encurtar(nomeCurto(p), 34))}</option>`));
  return itens.join('');
}

async function carregarTemaAp(slug) {
  if (!slug) return;
  try {
    const r = await api('/api/theme?slug=' + encodeURIComponent(slug));
    S.apSlug = r.slug;
    S.apTheme = r.theme || {};
    const sel = $('#ap-tema');
    if (sel && sel.value !== r.slug) sel.value = r.slug;
    S.prevFundo = null;
    S.prevLogo = null;
    preencherAp();
  } catch (e) {
    toast('Erro ao abrir o tema: ' + e.message, true);
  }
}

function preencherAp() {
  const t = S.apTheme || {};
  const e = t.esquema || {};
  const assets = (S.data && S.data.assets) || { fundos: [], logos: [] };

  const selFundo = $('#ap-fundo');
  selFundo.innerHTML = opcoesComAtual(assets.fundos || [], t.fundo, '(nenhum - só a cor)');
  selFundo.value = t.fundo || '';

  const selLogo = $('#ap-logo');
  selLogo.innerHTML = opcoesComAtual(assets.logos || [], t.logo, '(nenhum - manter o atual)');
  selLogo.value = t.logo || '';

  $('#ap-img-op').value = t.imagemOpacidade != null ? t.imagemOpacidade : 0.45;
  $('#ap-img-op-val').textContent = Number($('#ap-img-op').value).toFixed(2);
  $('#ap-op').value = t.opacidade != null ? t.opacidade : 90;
  $('#ap-op-val').textContent = $('#ap-op').value + '%';
  $('#ap-pad').value = t.logoPaddingTop != null ? t.logoPaddingTop : 0;
  $('#ap-pad-val').textContent = $('#ap-pad').value;
  $('#ap-align').value = t.fundoAlinhamento || 'center';
  $('#ap-stretch').value = t.fundoModo || 'uniformToFill';
  $('#ap-fastfetch').checked = t.fastfetch !== false;

  const omps = (S.locais || []).map((n) => n + '.omp.json');
  const ompAtual = t.omp || '';
  const selOmp = $('#ap-omp');
  selOmp.innerHTML = (ompAtual && !omps.includes(ompAtual) ? `<option value="${esc(ompAtual)}">atual: ${esc(ompAtual)}</option>` : '') +
    (ompAtual && !omps.includes(ompAtual) ? '' : (ompAtual ? `<option value="${esc(ompAtual)}">${esc(ompAtual)}</option>` : '')) +
    omps.filter((n) => n !== ompAtual).map((n) => `<option value="${esc(n)}">${esc(n)}</option>`).join('') +
    '<option value="">(nenhum)</option>';
  selOmp.value = ompAtual;

  $('#ap-cores').innerHTML = CORES.map((k) => `
    <label class="cor-item">
      <input type="color" data-cor="${k}" value="${esc(corSeg(e[k]) || '#000000')}">
      <span>${esc(SELOS[k] || k)}</span>
    </label>`).join('');

  atualizarPreview();
}

function lerCores() {
  const o = {};
  $$('#ap-cores input[data-cor]').forEach((i) => { o[i.dataset.cor] = i.value.toUpperCase(); });
  return o;
}

async function lerAssetTexto(p) {
  if (S.logoTextos[p] !== undefined) return S.logoTextos[p];
  const r = await fetch(assetPathUrl(p));
  if (!r.ok) throw new Error('HTTP ' + r.status);
  const t = await r.text();
  S.logoTextos[p] = t;
  return t;
}

async function atualizarLogoPreview() {
  const el = $('#prev-logo');
  if (!el) return;
  const logo = ($('#ap-logo') && $('#ap-logo').value) || '';
  const req = ++S.logoReq;
  if (!logo) { el.hidden = true; el.textContent = ''; return; }
  if (!/\.txt$/i.test(logo)) { el.hidden = true; return; }
  const t = S.apTheme || {};
  if (t.logo === logo && t.logoTexto && t.logoPreview) {
    el.textContent = asciiPreview(t.logoPreview, 12, 80);
    el.hidden = !el.textContent;
    return;
  }
  try {
    const txt = await lerAssetTexto(logo);
    if (req !== S.logoReq) return;
    el.textContent = asciiPreview(txt, 12, 80);
    el.hidden = !el.textContent;
  } catch (e) {
    if (req === S.logoReq) { el.hidden = true; }
  }
}

function atualizarPreview() {
  const c = lerCores();
  const box = $('#ap-preview');
  if (!box) return;
  const bg = c.background || '#0d1017';
  const fg = c.foreground || '#e9edf4';
  const cur = c.cursorColor || c.green || '#ff5c8a';
  box.style.background = bg;
  box.style.color = fg;
  box.style.borderColor = c.brightBlack || '#2a313c';

  const fundo = ($('#ap-fundo') && $('#ap-fundo').value) || '';
  const img = $('#prev-bg');
  if (img) {
    if (fundo) {
      if (S.prevFundo !== fundo) {
        S.prevFundo = fundo;
        img.onerror = () => { img.hidden = true; };
        img.src = assetPathUrl(fundo);
      }
      img.hidden = false;
    } else {
      S.prevFundo = null;
      img.hidden = true;
    }
  }

  const pp = $('#prev-path');
  if (pp) {
    pp.textContent = '~ ' + (S.data ? nomeCurto(S.data.raiz) : 'projeto');
    pp.style.color = fg;
  }
  const pr = $('#prev-prompt');
  if (pr) {
    pr.textContent = S.criarSimbolo || '\u276f';
    pr.style.color = cur;
  }
  const pl = $('#prev-line');
  if (pl) pl.style.background = `linear-gradient(90deg, ${cur}, ${c.purple || '#c77df0'})`;

  atualizarLogoPreview();
}

function patchAparencia() {
  return {
    fundo: $('#ap-fundo').value || null,
    logo: $('#ap-logo').value || null,
    logoPaddingTop: Number($('#ap-pad').value),
    imagemOpacidade: Number($('#ap-img-op').value),
    opacidade: Number($('#ap-op').value),
    fundoAlinhamento: $('#ap-align').value,
    fundoModo: $('#ap-stretch').value,
    fastfetch: $('#ap-fastfetch').checked,
    omp: $('#ap-omp').value || null,
    esquema: lerCores()
  };
}

async function salvarAparencia(aplicar) {
  if (!S.apSlug) { toast('Escolha um tema primeiro.', true); return; }
  try {
    const patch = patchAparencia();
    patch.aplicar = !!aplicar;
    const r = await api('/api/appearance', { slug: S.apSlug, patch });
    toast(aplicar ? 'Tema salvo e aplicado.' : 'Tema salvo.');
    log(`Aparência de "${S.apSlug}" ${aplicar ? 'salva e aplicada' : 'salva'}.`);
    const slug = S.apSlug;
    await carregarTudo();
    if (r.saida && aplicar) log(String(r.saida).split('\n').filter(Boolean).slice(-1)[0]);
    await carregarTemaAp(slug);
    renderLayouts();
  } catch (e) {
    toast('Erro ao salvar: ' + e.message, true);
    log('Erro ao salvar aparência: ' + e.message, 'err');
  }
}

// ---------- Windows Terminal ----------
function preencherWT() {
  const w = (S.data && S.data.wt) || {};
  $('#wt-face').value = w.fontFace || '';
  $('#wt-size').value = w.fontSize || 14;
  $('#wt-size-val').textContent = $('#wt-size').value;
  $('#wt-cursor').value = w.cursorShape || 'bar';
  $('#wt-pad').value = w.padding != null && w.padding !== '' ? parseInt(w.padding, 10) || 0 : 10;
  $('#wt-pad-val').textContent = $('#wt-pad').value;
  $('#wt-scroll').value = w.scrollbarState || 'hidden';
  $('#wt-op').value = w.opacity != null ? w.opacity : 100;
  $('#wt-op-val').textContent = $('#wt-op').value;
  $('#wt-acrylic').checked = !!w.useAcrylic;
  $('#wt-tabtitle').value = w.tabTitle || '';
  $('#wt-antialias').value = w.antialiasingMode || 'grayscale';
  $('#wt-intense').value = w.intenseTextStyle || 'all';
  $('#wt-tabs-title').checked = w.showTabsInTitlebar !== false;
  $('#wt-always-tabs').checked = w.alwaysShowTabs !== false;
}

async function salvarWT() {
  try {
    const patch = {
      fontFace: $('#wt-face').value.trim(),
      fontSize: Number($('#wt-size').value),
      cursorShape: $('#wt-cursor').value,
      padding: String($('#wt-pad').value),
      scrollbarState: $('#wt-scroll').value,
      opacity: Number($('#wt-op').value),
      useAcrylic: $('#wt-acrylic').checked,
      tabTitle: $('#wt-tabtitle').value.trim(),
      antialiasingMode: $('#wt-antialias').value,
      intenseTextStyle: $('#wt-intense').value,
      showTabsInTitlebar: $('#wt-tabs-title').checked,
      alwaysShowTabs: $('#wt-always-tabs').checked
    };
    await api('/api/wt', patch);
    toast('Configuração do terminal aplicada.');
    log('Windows Terminal: fonte/cursor/padding/opacidade/abas atualizados.');
    await carregarTudo();
  } catch (e) {
    toast('Erro no terminal: ' + e.message, true);
    log('Erro ao configurar o terminal: ' + e.message, 'err');
  }
}

// ---------- ações ----------
async function aplicarTema(slug) {
  try {
    toast('Aplicando ' + slug + '...');
    await api('/api/apply', { name: slug });
    toast('Tema aplicado: ' + slug);
    log('Tema aplicado: ' + slug + ' (paleta, fundo, logo e prompt).');
    await carregarTudo();
    renderLayouts();
    if (S.apSlug) await carregarTemaAp(S.apSlug);
  } catch (e) {
    toast('Erro ao aplicar: ' + e.message, true);
    log('Erro ao aplicar ' + slug + ': ' + e.message, 'err');
  }
}

async function importarOmp(nome) {
  try {
    toast('Importando ' + nome + '...');
    const r = await api('/api/import', { name: nome });
    const res = r.resultado || {};
    const extra = res.removidos ? ` (${res.removidos} elemento(s) de info removidos)` : '';
    toast('Importado como tema "' + res.slug + '" em Meus temas.' + extra);
    log(`Prompt "${nome}" importado -> Themes\\${res.slug} (${res.omp}).`);
    S.filtroTemas = 'todos';
    S.buscaTemas = '';
    if ($('#busca-temas')) $('#busca-temas').value = '';
    await carregarTudo();
    await carregarCatalogo();
    await irPara('temas');
  } catch (e) {
    toast('Erro ao importar: ' + e.message, true);
    log('Erro ao importar ' + nome + ': ' + e.message, 'err');
  }
}

async function reverter(snap, comPerfil) {
  const ok = await confirmar('Reverter backup', `Vou restaurar ${comPerfil ? 'Windows Terminal, WezTerm e o perfil do PowerShell' : 'Windows Terminal e WezTerm'} do snapshot "${snap}". Continuar?`);
  if (!ok) return;
  try {
    const r = await api('/api/restore', { snapshot: snap, comPerfil });
    toast('Revertido: ' + (r.restaurado || []).join(', '));
    log(`Backup "${snap}" revertido (${(r.restaurado || []).join(', ')}).`);
    await carregarTudo();
    if (S.apSlug) await carregarTemaAp(S.apSlug);
    renderLayouts();
  } catch (e) {
    toast('Erro ao reverter: ' + e.message, true);
    log('Erro ao reverter backup: ' + e.message, 'err');
  }
}

async function consertarCaminhos() {
  try {
    const r = await api('/api/fix-paths', {});
    toast((r.feitos || []).join(' · '));
    (r.feitos || []).forEach((f) => log('Caminhos: ' + f));
    await carregarTudo();
  } catch (e) {
    toast('Erro ao consertar caminhos: ' + e.message, true);
    log('Erro ao consertar caminhos: ' + e.message, 'err');
  }
}

// ---------- ajuda contextual ----------
const AJUDA = {
  'busca-temas': { t: 'Filtrar temas', d: 'Filtra a coleção pelo nome. Os chips ao lado limitam a temas completos (fundo + logo + prompt), com fundo, com ASCII ou com prompt Oh My Posh.' },
  'ap-tema': { t: 'Tema em edição', d: 'Escolhe qual theme.json você está editando. O tema ativo do terminal aparece marcado.' },
  'ap-fundo': { t: 'Imagem de fundo', d: 'GIF/imagem desenhada atrás do texto. Ela é ligada em backgrounds\\background.* e aplicada no Windows Terminal e no WezTerm.' },
  'ap-img-op': { t: 'Opacidade da imagem', d: 'O quanto o fundo aparece: 0 = invisível, 1 = totalmente visível. Fundos claros costumam pedir 0.3 a 0.5.' },
  'ap-op': { t: 'Opacidade da janela', d: 'Transparência do terminal inteiro (janela). 100% = sólido.' },
  'ap-align': { t: 'Alinhamento do fundo', d: 'Onde a imagem ancora na janela: centro, cantos, topo ou base.' },
  'ap-stretch': { t: 'Encaixe do fundo', d: 'Como a imagem preenche a janela: preencher (corta as bordas), caber inteiro, esticar ou tamanho real.', ex: 'Preencher: cobre a tela toda, corta o que sobra.\nCaber inteiro: aparece toda, com bordas.' },
  'ap-logo': { t: 'Logo / ASCII art', d: 'Arte mostrada ao lado das informações do fastfetch. Pode ser .txt (ASCII) ou GIF/PNG. "nenhum" mantém o logo atual.' },
  'ap-pad': { t: 'Deslocar logo', d: 'Desce a logo algumas linhas (padding vertical). Útil quando ela encosta no topo.' },
  'ap-fastfetch': { t: 'Mostrar fastfetch', d: 'Liga/desliga o bloco de informações do PC ao abrir o terminal. Desligado = terminal limpo, só fundo e prompt.' },
  'ap-omp': { t: 'Prompt do tema', d: 'Qual arquivo de Themes\\posh\\ vira o seu prompt ao aplicar este tema.' },
  'ap-cores': { t: 'Cores do esquema', d: 'As 20 cores da paleta: fundo, texto, cursor, seleção e as 16 cores ANSI. Elas vão para o Windows Terminal e o WezTerm.' },
  'wt-face': { t: 'Fonte do terminal', d: 'Nome exato da fonte instalada. Para ícones do prompt, use uma Nerd Font (ex.: CaskaydiaCove NFM).' },
  'wt-size': { t: 'Tamanho da fonte', d: 'Tamanho em pontos. 12 a 16 é o usual.' },
  'wt-cursor': { t: 'Forma do cursor', d: 'Desenho do cursor: barra, bloco, sublinhado, etc.', ex: 'barra   \u258f\nbloco   \u2588\nsublinhado \u2581' },
  'wt-pad': { t: 'Padding', d: 'Margem interna entre a borda da janela e o texto. 0 = colado na borda.' },
  'wt-scroll': { t: 'Barra de rolagem', d: 'Mostra ou esconde a barra lateral de rolagem.' },
  'wt-op': { t: 'Opacidade da janela', d: 'Mesma transparência do painel de fundo, mas direto no Windows Terminal.' },
  'wt-acrylic': { t: 'Acrílico', d: 'Efeito de vidro fosco atrás da janela (exige opacidade abaixo de 100).' },
  'wt-tabtitle': { t: 'Título da aba', d: 'Texto fixo no título de cada aba. Vazio = o título padrão (pasta/comando).' },
  'wt-antialias': { t: 'Antialiasing', d: 'Suavização do texto: grayscale, cleartype ou aliased (serrilhado).' },
  'wt-intense': { t: 'Texto intenso', d: 'Como o negrito/cores intensas aparecem: all, bright ou none.' },
  'wt-tabs-title': { t: 'Abas no título', d: 'Se as abas ficam na mesma linha do título da janela.' },
  'wt-always-tabs': { t: 'Sempre mostrar abas', d: 'Mantém a barra de abas visível mesmo com uma aba só.' },
  'lay-tema': { t: 'Tema do layout', d: 'O layout pega as cores deste tema e vira um .omp.json novo no Themes\\posh\\. O prompt anterior não é apagado.' },
  'add-seg': { t: 'Adicionar elemento', d: 'Inclui um segmento novo no fim do prompt: caminho, git, status, hora, tempo, texto, etc.' },
  'busca-posh': { t: 'Buscar prompt', d: 'Filtra o catálogo oficial do Oh My Posh. Ao importar, um tema novo é criado em Meus temas com a paleta tirada daquele prompt.' },
  'cr-nome': { t: 'Nome do tema', d: 'Vira o nome da pasta em Themes\\ e o esquema no terminal. Se já existir, ganha um número.' },
  'cr-fundo': { t: 'Fundo do tema novo', d: 'A paleta é calculada a partir da média de cores desta imagem. A imagem também vira o fundo do tema.' },
  'cr-logo': { t: 'Logo do tema novo', d: 'ASCII art ou imagem que aparece ao lado do fastfetch. Opcional.' },
  'cr-layout': { t: 'Layout do prompt', d: 'Modelo de prompt que será gerado para o tema novo, já nas cores da paleta.' }
};

function instalarAjuda() {
  Object.keys(AJUDA).forEach((chave) => {
    const el = document.getElementById(chave);
    if (!el) return;
    let alvo = null;
    const field = el.closest('.field');
    if (field) alvo = field.querySelector('span') || field;
    else if (el.closest('.search')) alvo = el.closest('.search');
    else {
      const panel = el.closest('.panel');
      alvo = (panel && panel.querySelector('.panel-title')) || el.parentElement;
    }
    if (!alvo || alvo.querySelector('.help-btn')) return;
    const b = document.createElement('button');
    b.type = 'button';
    b.className = 'help-btn';
    b.dataset.help = chave;
    b.title = 'O que é isso?';
    b.setAttribute('aria-label', 'Ajuda: ' + AJUDA[chave].t);
    b.textContent = '?';
    alvo.appendChild(b);
  });
}

function fecharAjuda() { const p = document.getElementById('help-pop'); if (p) p.remove(); }

function mostrarAjuda(chave, ancora) {
  const aberto = document.getElementById('help-pop');
  if (aberto && aberto.dataset.chave === chave) { fecharAjuda(); return; }
  fecharAjuda();
  const a = AJUDA[chave];
  if (!a) return;
  const pop = document.createElement('div');
  pop.className = 'help-pop';
  pop.id = 'help-pop';
  pop.dataset.chave = chave;
  pop.innerHTML = `<b>${esc(a.t)}</b><p>${esc(a.d)}</p>` + (a.ex ? `<pre>${esc(a.ex)}</pre>` : '');
  document.body.appendChild(pop);
  const r = ancora.getBoundingClientRect();
  const top = Math.min(window.innerHeight - pop.offsetHeight - 12, r.bottom + 8);
  const left = Math.min(window.innerWidth - pop.offsetWidth - 12, Math.max(12, r.left - 30));
  pop.style.top = Math.max(12, top) + 'px';
  pop.style.left = Math.max(12, left) + 'px';
}

// ---------- criar tema ----------
const SIMBOLOS = ['\u276f', '\u03bb', '\u03a3', '\u25b8', '\u2593', '\u25c8', '\u26a1', '$', '>', '#'];

async function atualizarSugestoes() {
  const box = $('#cr-sugestoes');
  if (!box) return;
  const fundo = $('#cr-fundo').value;
  S.criarEsq = null;
  if (!fundo) { box.innerHTML = ''; return; }
  box.innerHTML = '<div class="mini" style="margin:0">lendo as cores da imagem...</div>';
  try {
    const r = await api('/api/paleta', { imagem: fundo });
    if ($('#cr-fundo').value !== fundo) return;
    S.criarEsq = r.esquema;
    renderSugestoes();
  } catch (e) {
    box.innerHTML = '<div class="bad">Não consegui ler a imagem: ' + esc(e.message) + '</div>';
  }
}

function renderSugestoes() {
  const box = $('#cr-sugestoes');
  const e = S.criarEsq;
  if (!box || !e) return;
  const bg = corSeg(e.background) || '#0d1017';
  const fg = corSeg(e.foreground) || '#e9edf4';
  const cur = corSeg(e.cursorColor) || '#ff5c8a';
  const nomes = [['background', 'fundo'], ['foreground', 'texto'], ['cursorColor', 'destaque'], ['red', 'vermelho'], ['green', 'verde'], ['yellow', 'amarelo'], ['blue', 'azul'], ['purple', 'roxo'], ['cyan', 'ciano']];
  box.innerHTML = `
    <div class="mini" style="margin:0">Cores sugeridas pela imagem</div>
    <div class="swatches">${nomes.map(([k, n]) => `<span class="swatch" title="${n}: ${esc(e[k] || '')}" style="background:${esc(corSeg(e[k]) || '#000')};color:${esc(corSeg(e[k]) || '#000')}"></span>`).join('')}</div>
    <div class="preview" style="background:${esc(bg)};color:${esc(fg)};min-height:110px;padding:14px">
      <div class="prev-path" style="color:${esc(fg)}">~ {{usuario}}@{{maquina}}</div>
      <div class="prev-prompt" style="color:${esc(cur)}">${esc(S.criarSimbolo)}</div>
      <div class="mini" style="margin:0;color:${esc(fg)}">${esc(bg)} · ${esc(cur)}</div>
    </div>
    <div class="mini" style="margin:0">Símbolo do prompt (clique para escolher antes de criar)</div>
    <div class="chips">${SIMBOLOS.map((s) => `<button class="chip ${s === S.criarSimbolo ? 'ativo' : ''}" data-simbolo="${esc(s)}" ${s === S.criarSimbolo ? '' : `style="color:${esc(cur)}"`}>${esc(s)}</button>`).join('')}</div>`;
}

function preencherCriar() {
  if (!S.data) return;
  const f = $('#cr-fundo'), l = $('#cr-logo'), lay = $('#cr-layout');
  if (!f || !l || !lay) return;
  const fAntes = f.value, lAntes = l.value, layAntes = lay.value;
  const assets = S.data.assets || { fundos: [], logos: [] };
  f.innerHTML = '<option value="">(nenhum - usar o tema ativo)</option>' + (assets.fundos || []).map((p) => `<option value="${esc(p)}" title="${esc(p)}">${esc(encurtar(nomeCurto(p), 38))}</option>`).join('');
  l.innerHTML = '<option value="">(nenhum)</option>' + (assets.logos || []).map((p) => `<option value="${esc(p)}" title="${esc(p)}">${esc(encurtar(nomeCurto(p), 38))}</option>`).join('');
  lay.innerHTML = (window.LAYOUTS || []).map((x) => `<option value="${esc(x.id)}">${esc(x.nome)}</option>`).join('');
  if (fAntes && Array.from(f.options).some((o) => o.value === fAntes)) f.value = fAntes;
  if (lAntes && Array.from(l.options).some((o) => o.value === lAntes)) l.value = lAntes;
  if (layAntes && Array.from(lay.options).some((o) => o.value === layAntes)) lay.value = layAntes;
}

async function criarTema(aplicar) {
  const nome = $('#cr-nome').value.trim();
  if (!nome) { toast('Dê um nome ao tema.', true); return; }
  const fundo = $('#cr-fundo').value || null;
  const logo = $('#cr-logo').value || null;
  const lay = (window.LAYOUTS || []).find((x) => x.id === $('#cr-layout').value) || (window.LAYOUTS || [])[0];
  try {
    let esq = null;
    if (fundo) {
      if (S.criarEsq) esq = S.criarEsq;
      else {
        toast('Lendo as cores da imagem...');
        const r = await api('/api/paleta', { imagem: fundo });
        esq = r.esquema;
      }
    } else {
      const at = S.data.temas.find((t) => t.ativo) || S.data.temas[0];
      esq = at ? at.esquema : null;
    }
    if (!esq) { toast('Escolha um fundo ou aplique um tema antes.', true); return; }
    const omp = lay ? lay.build(palette(esq)) : null;
    if (omp) (omp.blocks || []).forEach((b) => (b.segments || []).forEach((sg) => { if (sg.type === 'status') sg.template = S.criarSimbolo; }));
    const r = await api('/api/criar', { nome, fundo, logo, esquema: esq, omp, aplicar });
    toast(`Tema "${r.resultado.slug}" criado${aplicar ? ' e aplicado' : ''}.`);
    log(`Tema criado: ${r.resultado.slug}${lay ? ' (layout ' + lay.nome + ')' : ''}.`);
    $('#cr-nome').value = '';
    S.criarEsq = null;
    if ($('#cr-sugestoes')) $('#cr-sugestoes').innerHTML = '';
    await carregarTudo();
    await carregarCatalogo();
    renderLayouts();
    await irPara('temas');
  } catch (e) {
    toast('Erro ao criar: ' + e.message, true);
    log('Erro ao criar tema: ' + e.message, 'err');
  }
}

// ---------- eventos ----------
document.addEventListener('click', async (ev) => {
  const btnTema = ev.target.closest('#btn-tema-app');
  if (btnTema) {
    const dr = $('#drawer-tema');
    if (dr) dr.hidden = !dr.hidden;
    return;
  }
  const dr = $('#drawer-tema');
  if (dr && !dr.hidden && !ev.target.closest('#drawer-tema') && !ev.target.closest('#btn-tema-app')) {
    dr.hidden = true;
  }

  const ut = ev.target.closest('[data-uitema]');
  if (ut) { aplicarUITema(ut.dataset.uitema); return; }

  const help = ev.target.closest('.help-btn');
  if (help) { ev.preventDefault(); mostrarAjuda(help.dataset.help, help); return; }
  if (!ev.target.closest('#help-pop')) fecharAjuda();

  const viewEl = ev.target.closest('[data-view]');
  if (viewEl) {
    if (viewEl.tagName === 'A') ev.preventDefault();
    await irPara(viewEl.dataset.view);
    return;
  }

  const chip = ev.target.closest('[data-filter]');
  if (chip) {
    S.filtroTemas = chip.dataset.filter;
    atualizarChipsTemas();
    renderTemas();
    return;
  }

  const lchip = ev.target.closest('[data-ltag]');
  if (lchip) {
    S.filtroLayout = lchip.dataset.ltag;
    $$('#filtros-layouts .chip').forEach((c) => c.classList.toggle('ativo', c === lchip));
    renderLayouts();
    return;
  }

  const simb = ev.target.closest('[data-simbolo]');
  if (simb) {
    S.criarSimbolo = simb.dataset.simbolo;
    renderSugestoes();
    atualizarPreview();
    return;
  }

  const el = ev.target.closest('[data-action]');
  if (!el) return;
  const a = el.dataset.action;

  if (a === 'refresh') {
    await carregarTudo();
    await carregarCatalogo();
    if (S.apSlug) await carregarTemaAp(S.apSlug);
    renderLayouts();
    toast('Atualizado.');
    return;
  }
  if (a === 'fix-paths') { await consertarCaminhos(); return; }
  if (a === 'aplicar') { await aplicarTema(el.dataset.slug); return; }
  if (a === 'editar') {
    S.apSlug = el.dataset.slug;
    await irPara('aparencia');
    if ($('#ap-tema')) $('#ap-tema').value = el.dataset.slug;
    await carregarTemaAp(el.dataset.slug);
    return;
  }
  if (a === 'prompt-tema') {
    const slug = el.dataset.slug;
    await irPara('layouts');
    if ($('#lay-tema')) $('#lay-tema').value = slug;
    renderLayouts();
    await abrirEditorOmp(false, true);
    const ed = $('#editor-omp');
    if (ed && ed.closest('.panel') && ed.closest('.panel').scrollIntoView) ed.closest('.panel').scrollIntoView({ block: 'center' });
    return;
  }
  if (a === 'importar') { await importarOmp(el.dataset.nome); return; }
  if (a === 'layout-salvar') { await aplicarLayout(el.dataset.layout, false); return; }
  if (a === 'layout-aplicar') { await aplicarLayout(el.dataset.layout, true); return; }
  if (a === 'omp-abrir') { await abrirEditorOmp(false); return; }
  if (a === 'omp-restaurar') { await abrirEditorOmp(true); return; }
  if (a === 'omp-salvar') { await salvarEditorOmp(false); return; }
  if (a === 'omp-aplicar') { await salvarEditorOmp(true); return; }
  if (a === 'criar') { await criarTema(false); return; }
  if (a === 'criar-aplicar') { await criarTema(true); return; }
  if (a === 'toggle-criar') {
    const p = $('#painel-criar');
    if (!p) return;
    p.hidden = !p.hidden;
    if (!p.hidden) { preencherCriar(); await atualizarSugestoes(); if ($('#cr-nome')) $('#cr-nome').focus(); }
    return;
  }
  if (a === 'seg-add') {
    if (!S.editor) { toast('Carregue um prompt primeiro.', true); return; }
    const tipo = $('#add-seg') ? $('#add-seg').value : 'text';
    if (!S.editor.omp.blocks || !S.editor.omp.blocks.length) {
      S.editor.omp.blocks = [{ type: 'prompt', alignment: 'left', segments: [] }];
    }
    let bloco = S.editor.omp.blocks[S.editor.omp.blocks.length - 1];
    if (!Array.isArray(bloco.segments)) bloco.segments = [];
    bloco.segments.push(novoSegmento(tipo));
    renderEditorOmp();
    return;
  }
  if (a === 'ap-salvar') { await salvarAparencia(false); return; }
  if (a === 'ap-aplicar') { await salvarAparencia(true); return; }
  if (a === 'wt-aplicar') { await salvarWT(); return; }
  if (a === 'reverter') { await reverter(el.dataset.snap, false); return; }
  if (a === 'reverter-perfil') { await reverter(el.dataset.snap, true); return; }
  if (a === 'restore-orig') {
    const ok = await confirmar('Restaurar original', 'Vou voltar Windows Terminal, WezTerm, perfil e logos para o estado guardado em _orig. Continuar?');
    if (!ok) return;
    try {
      await api('/api/restore-orig', {});
      toast('Estado original restaurado.');
      log('Estado original (_orig) restaurado.');
      await carregarTudo();
      if (S.apSlug) await carregarTemaAp(S.apSlug);
      renderLayouts();
    } catch (e) { toast('Erro: ' + e.message, true); }
    return;
  }
  if (a === 'drawer-fechar') { if (dr) dr.hidden = true; return; }
  if (a === 'modal-cancel') { fecharModal(false); return; }
  if (a === 'modal-ok') { fecharModal(true); return; }
});

const modalEl = $('#modal');
if (modalEl) modalEl.addEventListener('click', (ev) => { if (ev.target.id === 'modal') fecharModal(false); });

document.addEventListener('input', (ev) => {
  const t = ev.target;
  if (t.id === 'busca-temas') { S.buscaTemas = t.value; renderTemas(); return; }
  if (t.id === 'busca-posh') { S.buscaPosh = t.value; renderPosh(); return; }
  if (t.id === 'ap-img-op') $('#ap-img-op-val').textContent = Number(t.value).toFixed(2);
  if (t.id === 'ap-op') $('#ap-op-val').textContent = t.value + '%';
  if (t.id === 'ap-pad') $('#ap-pad-val').textContent = t.value;
  if (t.id === 'wt-size') $('#wt-size-val').textContent = t.value;
  if (t.id === 'wt-pad') $('#wt-pad-val').textContent = t.value;
  if (t.id === 'wt-op') $('#wt-op-val').textContent = t.value;
  if (t.id === 'ui-c1' || t.id === 'ui-c2' || t.id === 'ui-c3') { if (UI_ATUAL === 'custom') aplicarUITema('custom'); return; }
  if (t.dataset && t.dataset.cor) { atualizarPreview(); return; }
});

document.addEventListener('change', async (ev) => {
  const t = ev.target;
  if (t.id === 'ap-tema') { S.apSlug = t.value; await carregarTemaAp(t.value); return; }
  if (t.id === 'ap-fundo') { atualizarPreview(); return; }
  if (t.id === 'ap-logo') { atualizarLogoPreview(); return; }
  if (t.id === 'lay-tema') { renderLayouts(); await abrirEditorOmp(false, true); return; }
  if (t.id === 'cr-fundo') { await atualizarSugestoes(); return; }
});

document.addEventListener('keydown', (ev) => {
  if (ev.key !== 'Escape') return;
  const m = $('#modal');
  if (m && !m.hidden) { fecharModal(false); return; }
  if (document.getElementById('help-pop')) { fecharAjuda(); return; }
  const dr = $('#drawer-tema');
  if (dr && !dr.hidden) dr.hidden = true;
});

// ---------- início ----------
(async function iniciar() {
  let uiSalvo = 'marin-kitagawa';
  try {
    uiSalvo = localStorage.getItem('ts-ui-v3') || 'marin-kitagawa';
    const cc = JSON.parse(localStorage.getItem('ts-ui-custom') || 'null');
    if (cc) {
      if ($('#ui-c1')) $('#ui-c1').value = cc.ac || '#EEED9A';
      if ($('#ui-c2')) $('#ui-c2').value = cc.bg || '#0B0B07';
      if ($('#ui-c3')) $('#ui-c3').value = cc.tx || '#FAF7EE';
    }
  } catch (e) { }
  aplicarUITema(uiSalvo);
  instalarAjuda();
  renderEditorOmp();
  renderLayouts();
  await carregarTudo();
  await carregarCatalogo();
  renderInicio();
  renderLayouts();
  if (S.data && S.data.ativo) {
    if ($('#ap-tema')) $('#ap-tema').value = S.data.ativo;
    S.apSlug = S.data.ativo;
    await carregarTemaAp(S.data.ativo);
  } else if (S.data && S.data.temas && S.data.temas.length) {
    S.apSlug = S.data.temas[0].slug;
    if ($('#ap-tema')) $('#ap-tema').value = S.apSlug;
    await carregarTemaAp(S.apSlug);
  }
})();
