/* ============================================================
   ASCII Lab - conversor Image to ASCII / GIF to ASCII
   Tudo roda localmente no navegador (canvas). Nada é enviado.
   ============================================================ */
(function () {
  'use strict';

  const RAMPAS = {
    classic: ' .,:;i1tfLCG08@',
    typography: ' .\'`^",:;Il!i><~+_-?][}{1)(|\\/tfjrxnuvczXYUJCLQ0OZmwqpdbkhao*#MW&8%B@$',
    blocks: ' ░▒▓█'
  };

  const S = {
    modo: 'image',
    arquivo: null,
    cols: 72,
    contraste: 12,
    brilho: 0,
    colorMode: 'mono',
    fit: 'contain',
    invert: false,
    rampa: RAMPAS.classic,
    cor: '#7aa2f7',
    fundo: '#05070a',
    estilo: 'classic',
    zoom: 14,
    logo: 'terminal',
    logoImg: null,
    frames: [],
    gifW: 0, gifH: 0,
    tocando: true,
    frameIdx: 0,
    timer: null,
    imagem: null
  };

  const $ = (s, el = document) => el.querySelector(s);
  const $$ = (s, el = document) => Array.from(el.querySelectorAll(s));
  const clamp = (v, a, b) => Math.max(a, Math.min(b, v));
  const hexRgb = (h) => { h = (h || '#000000').replace('#', ''); return [parseInt(h.slice(0, 2), 16) || 0, parseInt(h.slice(2, 4), 16) || 0, parseInt(h.slice(4, 6), 16) || 0]; };
  const rgbHex = (r, g, b) => '#' + [r, g, b].map((v) => clamp(Math.round(v), 0, 255).toString(16).padStart(2, '0')).join('');
  const lum = (r, g, b) => (0.2126 * r + 0.7152 * g + 0.0722 * b) / 255;

  // ---------- simulador ----------
  function canvasPreview() { return $('#saida'); }

  function dimensoesSaida() {
    const cv = canvasPreview();
    const cols = S.cols;
    const rows = Math.max(4, Math.round(cols * (9 / 16) * 0.5));
    return { cols, rows, w: cv.width, h: cv.height };
  }

  function desenharASCII(ctx, w, h, chars, cores, cols, rows) {
    const cw = w / cols, ch = h / rows;
    const fontPx = Math.max(4, Math.min(ch * 1.02, cw / 0.55));
    ctx.font = fontPx + 'px "Cascadia Code", Consolas, monospace';
    ctx.textBaseline = 'top';
    for (let y = 0; y < rows; y++) {
      for (let x = 0; x < cols; x++) {
        const i = y * cols + x;
        const c = chars[i];
        if (!c || c === ' ') continue;
        ctx.fillStyle = cores[i];
        ctx.fillText(c, x * cw, y * ch);
      }
    }
  }

  function pintarPreview(frame) {
    const cv = canvasPreview();
    if (!cv || !frame) return;
    const ctx = cv.getContext('2d');
    const dpr = window.devicePixelRatio || 1;
    const w = cv.width / dpr, h = cv.height / dpr;
    ctx.setTransform(dpr, 0, 0, dpr, 0, 0);
    ctx.fillStyle = S.fundo;
    ctx.fillRect(0, 0, w, h);
    desenharASCII(ctx, w, h, frame.chars, frame.cores, frame.cols, frame.rows);
  }

  // ---------- conversão de pixels em ASCII ----------
  function fonteParaGrid(fonte, cols, rows, fit) {
    const off = document.createElement('canvas');
    off.width = cols;
    off.height = rows * 2;
    const ctx = off.getContext('2d');
    const iw = fonte.width, ih = fonte.height;
    let dw, dh, dx, dy;
    if (fit === 'crop') {
      const escala = Math.max(off.width / iw, off.height / ih);
      dw = iw * escala; dh = ih * escala;
      dx = (off.width - dw) / 2; dy = (off.height - dh) / 2;
    } else {
      const escala = Math.min(off.width / iw, off.height / ih);
      dw = iw * escala; dh = ih * escala;
      dx = (off.width - dw) / 2; dy = (off.height - dh) / 2;
    }
    ctx.imageSmoothingEnabled = true;
    ctx.imageSmoothingQuality = 'high';
    ctx.drawImage(fonte, dx, dy, dw, dh);
    return ctx.getImageData(0, 0, off.width, off.height).data;
  }

  function gerarFrame(fonte, cols, rows, fit) {
    const data = fonteParaGrid(fonte, cols, rows, fit);
    const chars = [];
    const cores = [];
    const rampa = S.rampa && S.rampa.length ? S.rampa : RAMPAS.classic;
    const fator = 1 + S.contraste / 100;
    for (let y = 0; y < rows; y++) {
      for (let x = 0; x < cols; x++) {
        const p1 = (y * 2 * cols + x) * 4;
        const p2 = ((y * 2 + 1) * cols + x) * 4;
        const r = (data[p1] + data[p2]) / 2;
        const g = (data[p1 + 1] + data[p2 + 1]) / 2;
        const b = (data[p1 + 2] + data[p2 + 2]) / 2;
        let l = lum(r, g, b);
        if (S.invert) l = 1 - l;
        l = (l - 0.5) * fator + 0.5 + S.brilho / 100;
        l = clamp(l, 0, 1);
        const idx = Math.round(l * (rampa.length - 1));
        chars.push(rampa[clamp(idx, 0, rampa.length - 1)] || ' ');
        cores.push(S.colorMode === 'original' ? rgbHex(r, g, b) : S.cor);
      }
    }
    return { chars, cores, cols, rows, delay: 100 };
  }

  // ---------- imagem ----------
  function carregarImagem(file) {
    const url = URL.createObjectURL(file);
    const img = new Image();
    img.onload = () => {
      S.imagem = img;
      S.arquivo = file.name;
      $('#nome-arquivo').textContent = file.name;
      renderImagem();
      URL.revokeObjectURL(url);
    };
    img.onerror = () => { aviso('Não consegui ler essa imagem.', true); URL.revokeObjectURL(url); };
    img.src = url;
  }

  function renderImagem() {
    if (!S.imagem) return;
    const d = dimensoesSaida();
    const fr = gerarFrame(S.imagem, d.cols, d.rows, S.fit);
    S.frames = [fr];
    pintarPreview(fr);
    atualizarTexto();
    atualizarInfo();
  }

  function atualizarTexto() {
    const fr = S.frames[0];
    if (!fr) { $('#txt-saida').value = ''; return; }
    let t = '';
    for (let y = 0; y < fr.rows; y++) t += fr.chars.slice(y * fr.cols, (y + 1) * fr.cols).join('') + '\n';
    $('#txt-saida').value = t;
  }

  // ---------- gif ----------
  async function carregarGif(file) {
    if (typeof ImageDecoder === 'undefined') {
      aviso('Seu navegador não suporta ler GIF animado aqui. Use o Windows Terminal/Edge atualizado.', true);
      return;
    }
    aviso('Lendo o GIF...');
    const buf = await file.arrayBuffer();
    const dec = new ImageDecoder({ data: buf, type: 'image/gif' });
    await dec.tracks.ready;
    const track = dec.tracks.selectedTrack;
    const total = Math.min(track.frameCount, 300);
    S.gifW = track.videoWidth || 0;
    S.gifH = track.videoHeight || 0;
    const canvas = document.createElement('canvas');
    canvas.width = S.gifW; canvas.height = S.gifH;
    const ctx = canvas.getContext('2d');
    const frames = [];
    const d = dimensoesSaida();
    for (let i = 0; i < total; i++) {
      const res = await dec.decode({ frameIndex: i });
      const img = res.image;
      ctx.clearRect(0, 0, canvas.width, canvas.height);
      ctx.drawImage(img, 0, 0);
      const fr = gerarFrame(canvas, d.cols, d.rows, S.fit);
      fr.delay = Math.max(20, (img.duration || 100000) / 1000);
      frames.push(fr);
      if (i % 10 === 0) aviso('Convertendo quadros... ' + (i + 1) + '/' + total);
    }
    S.frames = frames;
    S.frameIdx = 0;
    $('#nome-arquivo').textContent = file.name;
    S.arquivo = file.name;
    aviso(`GIF convertido: ${frames.length} quadros · ${S.gifW}x${S.gifH}`);
    tocar();
    atualizarInfo();
  }

  function tocar() {
    if (S.timer) clearTimeout(S.timer);
    if (!S.frames.length) return;
    const passo = () => {
      if (!S.tocando) return;
      const fr = S.frames[S.frameIdx] || S.frames[0];
      pintarPreview(fr);
      const atraso = S.modo === 'gif' ? clamp(fr.delay || 100, 30, 1000) : 250;
      S.frameIdx = (S.frameIdx + 1) % S.frames.length;
      S.timer = setTimeout(passo, atraso);
    };
    passo();
  }

  // ---------- avisos / estado ----------
  function aviso(msg, erro) {
    const el = $('#aviso');
    if (!el) return;
    el.textContent = msg;
    el.className = erro ? 'bad' : 'ok';
    el.style.display = msg ? 'block' : 'none';
  }

  function atualizarInfo() {
    const fr = S.frames[0];
    $('#info').textContent = fr
      ? `${S.cols} colunas · ${fr.rows} linhas · ${S.frames.length} quadro(s) · ${S.rampa.length} níveis`
      : 'Upload a file to start';
  }

  function atualizarControles() {
    $('#detalhe').value = S.cols; $('#detalhe-val').textContent = S.cols;
    $('#contraste').value = S.contraste; $('#contraste-val').textContent = (S.contraste > 0 ? '+' : '') + S.contraste;
    $('#brilho').value = S.brilho; $('#brilho-val').textContent = S.brilho;
    $('#caracteres').value = S.rampa;
    $('#cor').value = S.cor;
    $('#fundo').value = S.fundo;
    $('#zoom').value = S.zoom; $('#zoom-val').textContent = S.zoom;
  }

  // ---------- GIF de saída ----------
  function lzwEncode(indices, minCodeSize) {
    const clear = 1 << minCodeSize, end = clear + 1;
    let codeSize = minCodeSize + 1, next = end + 1;
    let dict = new Map();
    const reiniciar = () => {
      dict = new Map();
      for (let i = 0; i < clear; i++) dict.set(String(i), i);
      next = end + 1; codeSize = minCodeSize + 1;
    };
    reiniciar();
    const out = [];
    let cur = 0, bits = 0;
    const emitir = (code) => {
      cur |= code << bits; bits += codeSize;
      while (bits >= 8) { out.push(cur & 255); cur >>= 8; bits -= 8; }
    };
    emitir(clear);
    let prefixo = String(indices[0]);
    for (let i = 1; i < indices.length; i++) {
      const k = String(indices[i]);
      const junto = prefixo + ',' + k;
      if (dict.has(junto)) { prefixo = junto; continue; }
      emitir(dict.get(prefixo));
      dict.set(junto, next++);
      if (next === (1 << codeSize) && codeSize < 12) codeSize++;
      if (next > 4095) { emitir(clear); reiniciar(); }
      prefixo = k;
    }
    emitir(dict.get(prefixo));
    emitir(end);
    if (bits > 0) out.push(cur & 255);
    return new Uint8Array(out);
  }

  function montarGif(W, H, quadros) {
    const partes = [];
    const push = (arr) => partes.push(new Uint8Array(arr));
    const texto = (s) => { const a = []; for (let i = 0; i < s.length; i++) a.push(s.charCodeAt(i)); return a; };
    push(texto('GIF89a'));
    push([W & 255, (W >> 8) & 255, H & 255, (H >> 8) & 255, 0xF7, 0, 0]);
    // paleta 6x6x6 + 40 cinzas
    const pal = [];
    for (let r = 0; r < 6; r++) for (let g = 0; g < 6; g++) for (let b = 0; b < 6; b++) pal.push([r * 51, g * 51, b * 51]);
    for (let i = 0; i < 40; i++) { const v = Math.round(255 * i / 39); pal.push([v, v, v]); }
    for (let i = 0; i < 256; i++) { const c = pal[i] || [0, 0, 0]; push([c[0], c[1], c[2]]); }
    push([0x21, 0xFF, 0x0B]); push(texto('NETSCAPE2.0')); push([0x03, 0x01, 0x00, 0x00, 0x00]);
    for (const q of quadros) {
      push([0x21, 0xF9, 0x04, 0x04, q.delay & 255, (q.delay >> 8) & 255, 0, 0]);
      push([0x2C, 0, 0, 0, 0, W & 255, (W >> 8) & 255, H & 255, (H >> 8) & 255, 0]);
      push([8]);
      const d = q.lzw;
      for (let i = 0; i < d.length; i += 255) {
        const n = Math.min(255, d.length - i);
        push([n]);
        push(Array.prototype.slice.call(d, i, i + n));
      }
      push([0]);
    }
    push([0x3B]);
    let total = 0; for (const p of partes) total += p.length;
    const saida = new Uint8Array(total);
    let o = 0; for (const p of partes) { saida.set(p, o); o += p.length; }
    return saida;
  }

  async function baixarGif() {
    if (!S.frames.length) { aviso('Converta um GIF primeiro.', true); return; }
    const cellW = 8, cellH = 14;
    const W = S.cols * cellW, H = S.frames[0].rows * cellH;
    const cv = document.createElement('canvas');
    cv.width = W; cv.height = H;
    const ctx = cv.getContext('2d');
    const quadros = [];
    const max = Math.min(S.frames.length, 150);
    for (let i = 0; i < max; i++) {
      const fr = S.frames[i];
      ctx.fillStyle = S.fundo; ctx.fillRect(0, 0, W, H);
      desenharASCII(ctx, W, H, fr.chars, fr.cores, fr.cols, fr.rows);
      const img = ctx.getImageData(0, 0, W, H).data;
      const idx = new Uint8Array(W * H);
      for (let p = 0, k = 0; k < idx.length; k++, p += 4) {
        idx[k] = Math.round(img[p] / 51) * 36 + Math.round(img[p + 1] / 51) * 6 + Math.round(img[p + 2] / 51);
      }
      quadros.push({ lzw: lzwEncode(idx, 8), delay: clamp(Math.round((fr.delay || 100) / 10), 2, 100) });
      if (i % 15 === 0) aviso('Montando o GIF... ' + (i + 1) + '/' + max);
      await new Promise((r) => setTimeout(r, 0));
    }
    const gif = montarGif(W, H, quadros);
    const blob = new Blob([gif], { type: 'image/gif' });
    const a = document.createElement('a');
    a.href = URL.createObjectURL(blob);
    a.download = 'ascii-' + Date.now() + '.gif';
    a.click();
    setTimeout(() => URL.revokeObjectURL(a.href), 4000);
    aviso(`GIF gerado: ${quadros.length} quadros · ${W}x${H} · ${(gif.length / 1024).toFixed(0)} KB`);
  }

  // ---------- logo do simulador ----------
  const LOGOS = {
    terminal: '<svg viewBox="0 0 24 24"><rect x="3" y="4" width="18" height="16" rx="1"/><path d="m7 9 3 3-3 3"/><path d="M12.5 15H17"/></svg>',
    caveira: '<svg viewBox="0 0 24 24"><path d="M12 2a8 8 0 0 0-8 8c0 3 1.5 5 3 6v3h10v-3c1.5-1 3-3 3-6a8 8 0 0 0-8-8Z"/><circle cx="9" cy="10" r="1.4"/><circle cx="15" cy="10" r="1.4"/><path d="M10 17h4"/></svg>',
    rosa: '<svg viewBox="0 0 24 24"><path d="M12 3a4 4 0 0 0-4 4c0 1 .4 2 1 2.6A4 4 0 0 0 12 17a4 4 0 0 0 3-7.4c.6-.6 1-1.6 1-2.6a4 4 0 0 0-4-4Z"/><path d="M12 17v4M9 21h6"/></svg>',
    raio: '<svg viewBox="0 0 24 24"><path d="M13 2 4 14h6l-1 8 9-12h-6l1-8Z"/></svg>',
    nenhuma: ''
  };

  function atualizarLogo() {
    const box = $('#logo-sim');
    if (!box) return;
    if (S.logo === 'upload' && S.logoImg) box.innerHTML = `<img src="${S.logoImg}" alt="logo">`;
    else box.innerHTML = LOGOS[S.logo] || '';
    box.style.display = box.innerHTML ? 'inline-flex' : 'none';
  }

  // ---------- inicialização ----------
  function ligarDrop(area) {
    ['dragenter', 'dragover'].forEach((ev) => area.addEventListener(ev, (e) => { e.preventDefault(); area.classList.add('sobre'); }));
    ['dragleave', 'drop'].forEach((ev) => area.addEventListener(ev, (e) => { e.preventDefault(); area.classList.remove('sobre'); }));
    area.addEventListener('drop', (e) => {
      const f = e.dataTransfer.files && e.dataTransfer.files[0];
      if (f) receberArquivo(f);
    });
    area.addEventListener('click', () => $('#arquivo').click());
  }

  function receberArquivo(f) {
    if (!f) return;
    if (f.type === 'image/gif' || /\.gif$/i.test(f.name)) {
      trocarModo('gif');
      carregarGif(f);
    } else if (f.type.startsWith('image/')) {
      trocarModo('image');
      carregarImagem(f);
    } else {
      aviso('Formato não suportado. Use imagem ou GIF.', true);
    }
  }

  function trocarModo(modo) {
    S.modo = modo;
    $$('.tab').forEach((b) => b.classList.toggle('ativo', b.dataset.modo === modo));
    $$('[data-so]').forEach((el) => { el.style.display = el.dataset.so.includes(modo) ? '' : 'none'; });
    if (modo === 'image' && S.imagem) renderImagem();
    if (modo === 'gif' && S.frames.length) tocar();
  }

  function ligarEventos() {
    $('#arquivo').addEventListener('change', (e) => receberArquivo(e.target.files[0]));
    ligarDrop($('#drop'));

    $$('.tab').forEach((b) => b.addEventListener('click', () => trocarModo(b.dataset.modo)));

    $('#estilo').addEventListener('change', (e) => {
      S.estilo = e.target.value;
      S.rampa = RAMPAS[S.estilo] || RAMPAS.classic;
      $('#caracteres').value = S.rampa;
      renderTudo();
    });
    $('#detalhe').addEventListener('input', (e) => { S.cols = +e.target.value; $('#detalhe-val').textContent = S.cols; renderTudo(); });
    $('#contraste').addEventListener('input', (e) => { S.contraste = +e.target.value; $('#contraste-val').textContent = (S.contraste > 0 ? '+' : '') + S.contraste; renderTudo(); });
    $('#brilho').addEventListener('input', (e) => { S.brilho = +e.target.value; $('#brilho-val').textContent = S.brilho; renderTudo(); });
    $('#modo-cor').addEventListener('change', (e) => { S.colorMode = e.target.value; renderTudo(); });
    $('#fit').addEventListener('change', (e) => { S.fit = e.target.value; renderTudo(); });
    $('#inverter').addEventListener('change', (e) => { S.invert = e.target.checked; renderTudo(); });
    $('#caracteres').addEventListener('input', (e) => { S.rampa = e.target.value || ' '; renderTudo(); });
    $('#cor').addEventListener('input', (e) => { S.cor = e.target.value; renderTudo(); });
    $('#fundo').addEventListener('input', (e) => { S.fundo = e.target.value; document.documentElement.style.setProperty('--fundo-preview', S.fundo); renderTudo(); });
    $('#zoom').addEventListener('input', (e) => { S.zoom = +e.target.value; $('#zoom-val').textContent = S.zoom; ajustarCanvas(); renderTudo(); });
    $('#logo-select').addEventListener('change', (e) => {
      if (e.target.value === 'upload') { $('#logo-file').click(); return; }
      S.logo = e.target.value; atualizarLogo();
    });
    $('#logo-file').addEventListener('change', (e) => {
      const f = e.target.files[0];
      if (!f) return;
      const leitor = new FileReader();
      leitor.onload = () => { S.logoImg = leitor.result; S.logo = 'upload'; atualizarLogo(); };
      leitor.readAsDataURL(f);
    });
    $('#copiar').addEventListener('click', async () => {
      try { await navigator.clipboard.writeText($('#txt-saida').value); aviso('Texto copiado.'); }
      catch (e) { $('#txt-saida').select(); document.execCommand('copy'); aviso('Texto copiado.'); }
    });
    $('#baixar-txt').addEventListener('click', () => {
      const blob = new Blob([$('#txt-saida').value], { type: 'text/plain' });
      const a = document.createElement('a'); a.href = URL.createObjectURL(blob); a.download = 'ascii.txt'; a.click();
    });
    $('#baixar-gif').addEventListener('click', baixarGif);
    $('#play-pause').addEventListener('click', () => {
      S.tocando = !S.tocando;
      $('#play-pause').textContent = S.tocando ? 'Pausar' : 'Tocar';
      if (S.tocando) tocar(); else clearTimeout(S.timer);
    });
    $('#como-funciona').addEventListener('click', () => {
      const b = $('#explica');
      b.hidden = !b.hidden;
    });
    window.addEventListener('resize', () => { ajustarCanvas(); renderTudo(); });
  }

  function ajustarCanvas() {
    const cv = canvasPreview();
    if (!cv) return;
    const r = cv.parentElement.getBoundingClientRect();
    const dpr = window.devicePixelRatio || 1;
    const escala = S.zoom / 14;
    const w = Math.max(280, (r.width - 24) * escala);
    const h = Math.round(w * 9 / 16);
    cv.style.width = w + 'px';
    cv.style.height = h + 'px';
    cv.width = Math.round(w * dpr);
    cv.height = Math.round(h * dpr);
  }

  function renderTudo() {
    if (S.modo === 'image') renderImagem();
    else { if (S.frames.length) pintarPreview(S.frames[S.frameIdx % S.frames.length]); atualizarInfo(); }
  }

  function iniciar() {
    ajustarCanvas();
    atualizarControles();
    atualizarLogo();
    ligarEventos();
    trocarModo('image');
    atualizarInfo();
    document.documentElement.style.setProperty('--fundo-preview', S.fundo);
  }

  if (typeof document !== 'undefined') {
    if (document.readyState === 'loading') document.addEventListener('DOMContentLoaded', iniciar);
    else iniciar();
  }

  // exposto para teste no node
  if (typeof module !== 'undefined' && module.exports) module.exports = { lzwEncode, montarGif };
})();
