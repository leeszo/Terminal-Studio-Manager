/* Terminal Studio - janela sem barra branca do Windows.
   Botoes minimize/maximizar/fechar e arrasto da barra superior falam com o host
   (host.cs) por window.chrome.webview.postMessage. No navegador comum (sem
   WebView2) o script nao faz nada e a janela segue normal. */
(function () {
  var wv = window.chrome && window.chrome.webview;
  if (!wv) return;

  var ICONE_MAX = '<svg><use href="#i-max"/></svg>';
  var ICONE_REST = '<svg><use href="#i-rest"/></svg>';

  function botaoMax() { return document.querySelector('[data-win="maximizar"]'); }

  function atualizarMax(maximizada) {
    document.body.classList.toggle('janela-max', !!maximizada);
    var b = botaoMax();
    if (!b) return;
    b.innerHTML = maximizada ? ICONE_REST : ICONE_MAX;
    b.title = maximizada ? 'Restaurar' : 'Maximizar';
    b.setAttribute('aria-label', maximizada ? 'Restaurar' : 'Maximizar');
  }

  try {
    wv.addEventListener('message', function (ev) {
      var d = ev.data;
      if (!d || typeof d !== 'object') return;
      if (d.janela) atualizarMax(d.janela === 'maximizada');
    });
  } catch (e) { }

  document.addEventListener('click', function (ev) {
    var b = ev.target && ev.target.closest ? ev.target.closest('[data-win]') : null;
    if (!b) return;
    ev.preventDefault();
    ev.stopPropagation();
    wv.postMessage('janela:' + b.dataset.win);
  });

  function interativo(alvo) {
    return !!(alvo && alvo.closest && alvo.closest('button, a, input, select, textarea, label, .nav-item, .win-ctrl'));
  }

  var topbar = document.querySelector('.topbar');
  if (topbar) {
    topbar.addEventListener('mousedown', function (ev) {
      if (ev.button !== 0 || interativo(ev.target)) return;
      wv.postMessage('janela:arrastar');
    });
    topbar.addEventListener('dblclick', function (ev) {
      if (interativo(ev.target)) return;
      wv.postMessage('janela:maximizar');
    });
  }
})();
