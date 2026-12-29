// book.js -- what the pages of Scaly's books do beside what the dazy
// stylesheets for DocBook give them (docs/dsssl/scaly-html.dsl writes the
// pages and names this file; the search of the index is the stylesheets'
// own script): the site's icon, a copy button on every listing and Scaly
// coloured in it with the words of words.js (generated from scaly.sgm), and
// a Run button on every listing runnable.js names (docs/runnable.py ran it)
// that runs it in the page with the compiler of /play/. The arrow keys turn
// the page.
(function () {
  'use strict';
  const german = (document.documentElement.lang || '').startsWith('de');
  const say = german
    ? { copy: 'Kopieren', copied: 'Kopiert', select: 'Markieren und kopieren', run: 'Ausführen', stop: 'Anhalten',
        run_title: 'Dieses Programm in der Seite ausführen', loading: 'Der Compiler wird geladen …',
        once: ' (einmal für diese Seite)', running: 'Übersetzen und ausführen …', stopped: 'Angehalten.',
        ran: ms => `Lief ${ms} ms.`, ran_silent: ms => `Lief ${ms} ms und gab nichts aus.`,
        ended: (status, ms) => `Endete mit Status ${status} nach ${ms} ms.`, failed: 'Der Lauf schlug fehl: ',
        no_compiler: 'Der Compiler ließ sich nicht laden: ' }
    : { copy: 'Copy', copied: 'Copied', select: 'Select and copy', run: 'Run', stop: 'Stop',
        run_title: 'Run this program in the page', loading: 'Loading the compiler…',
        once: ' (once for this page)', running: 'Compiling and running…', stopped: 'Stopped.',
        ran: ms => `Ran in ${ms} ms.`, ran_silent: ms => `Ran in ${ms} ms and printed nothing.`,
        ended: (status, ms) => `Ended with status ${status} after ${ms} ms.`, failed: 'The run failed: ',
        no_compiler: 'Could not load the compiler: ' };

  // The top of the site, as the link to it at the head of the page says it
  // (docs/dsssl/scaly-html.dsl, %site%): one directory up, and for the pages
  // of a set in another language, which lie in a directory of their own, two.
  const site = (document.querySelector('.page-top a.portal') || { getAttribute: () => '../' }).getAttribute('href');

  // ------------------------------------------------------------- the icon
  // (the site's own; the stylesheets name none)

  for (const [rel, href, more] of [['icon', site + 'favicon.svg', { type: 'image/svg+xml' }],
                                   ['icon', site + 'favicon.ico', { sizes: '16x16 32x32' }],
                                   ['apple-touch-icon', site + 'apple-touch-icon.png', {}]]) {
    const link = document.createElement('link');
    link.rel = rel;
    link.href = href;
    for (const name in more) link.setAttribute(name, more[name]);
    document.head.appendChild(link);
  }

  // -------------------------------------------------------- the contents
  // (the first page's table of contents had this name on the site before)

  const contents = document.querySelector('body.book main nav.toc');
  if (contents && !contents.id && !document.getElementById('contents')) {
    contents.id = 'contents';
    if (location.hash === '#contents') contents.scrollIntoView();
  }

  // --------------------------------------------------- a place that moved
  // An address of the site may name a section that stands in another
  // chapter by now (tutorial.htm#tut-production is in the appendix on the
  // tools): where this page has no such place, the titles of the book --
  // the file the search reads, a script that sets one variable -- say where
  // it is, and the page goes there.

  const wanted = decodeURIComponent(location.hash.slice(1));
  const source = document.querySelector('.search[data-source]');
  if (wanted && wanted !== 'contents' && !document.getElementById(wanted) && source) {
    const data = document.createElement('script');
    data.src = source.getAttribute('data-source');
    data.addEventListener('load', () => {
      const moved = ((window.dazyIndex || {}).titles || []).find(t => String(t[2]).endsWith('#' + wanted));
      if (moved) location.replace(moved[2]);
    });
    document.head.appendChild(data);
  }

  // ------------------------------------------------------- listings: Scaly

  const words = window.SCALY_WORDS || { keywords: [], operators: [], values: [] };
  const keywords = new Set(words.keywords);
  const operators = new Set(words.operators);
  const values = new Set(words.values);
  // a block comment, a line comment, a string, a quoted name, a fragment, a
  // number, a sigil before a name, a name
  const token = /(;\*[\s\S]*?\*;)|(;[^\n]*)|("(?:\\.|[^"\\\n])*")|('(?:\\.|[^'\\\n])*')|(`[^`\n]*`)|(\b0x[0-9A-Fa-f]+\b|\b\d+(?:\.\d+)?\b)|([#^!](?=[A-Za-z]))|([A-Za-z][A-Za-z0-9_]*)/g;

  function span(cls, text) {
    const s = document.createElement('span');
    s.className = cls;
    s.textContent = text;
    return s;
  }

  function highlight(code) {
    const text = code.textContent;
    const out = document.createDocumentFragment();
    let last = 0;
    for (const m of text.matchAll(token)) {
      if (m.index > last) out.appendChild(document.createTextNode(text.slice(last, m.index)));
      const [all, block, line, string, quoted, fragment, number, sigil, word] = m;
      if (block || line) out.appendChild(span('hl-comment', all));
      else if (string || fragment) out.appendChild(span('hl-string', all));
      else if (quoted) out.appendChild(document.createTextNode(all));
      else if (number) out.appendChild(span('hl-number', all));
      else if (sigil) out.appendChild(span('hl-sigil', all));
      else if (keywords.has(word)) out.appendChild(span('hl-keyword', all));
      else if (operators.has(word)) out.appendChild(span('hl-operator', all));
      else if (values.has(word)) out.appendChild(span('hl-value', all));
      else if (/^[A-Z]/.test(word)) out.appendChild(span('hl-type', all));
      else out.appendChild(document.createTextNode(all));
      last = m.index + all.length;
    }
    if (last < text.length) out.appendChild(document.createTextNode(text.slice(last)));
    code.replaceChildren(out);
  }

  // JSON, a shell session or a configuration file is left as it is
  function looks_like_scaly(text) {
    const t = text.trimStart();
    if (/^[{[]\s*"/.test(t)) return false;
    if (/^\$ /m.test(t) || /^(git|cd|curl|brew|apt|sudo|scaly|scalyc|code|export|winget|irm|iwr)\b/.test(t)) return false;
    return true;
  }

  // the hash docs/runnable.py gives a listing it ran: FNV-1a over the UTF-8
  // bytes of its text
  function fnv1a(text) {
    let h = 0x811c9dc5;
    for (const b of new TextEncoder().encode(text)) h = Math.imul(h ^ b, 0x01000193) >>> 0;
    return h.toString(16).padStart(8, '0');
  }
  const runnable = new Set(window.SCALY_RUNNABLE || []);

  function tool(label, action) {
    const b = document.createElement('button');
    b.type = 'button';
    b.textContent = label;
    b.addEventListener('click', action);
    return b;
  }

  // a listing with numbered lines or callout marks (div.listing) has its
  // columns beside it and is left alone
  for (const pre of document.querySelectorAll('main pre.programlisting, main pre.screen')) {
    if (pre.parentElement.classList.contains('listing')) continue;
    const listing = pre.classList.contains('programlisting');
    const code = pre.querySelector('code') || pre;
    // a listing begun on the line after its tag keeps no empty first line
    const text = code.textContent.replace(/^[\r\n]+/, '').replace(/\s+$/, '');
    // A listing that says its language is coloured by the stylesheets
    // (spans in it), and one may hold marks of the document: such a listing
    // is left as it was written -- no listing is coloured twice. Any other
    // is its text, and coloured here where it reads as Scaly.
    if (code.children.length === 0) {
      code.textContent = text;
      if (listing && looks_like_scaly(text)) highlight(code);
    }
    const tools = document.createElement('div');
    tools.className = 'tools';
    const copy = tool(say.copy, async () => {
      try {
        await navigator.clipboard.writeText(text);
        copy.textContent = say.copied;
      } catch (e) {
        copy.textContent = say.select;
      }
      setTimeout(() => { copy.textContent = say.copy; }, 1500);
    });
    copy.className = 'copy';
    tools.appendChild(copy);
    if (listing && !pre.classList.contains('fragment') && runnable.has(fnv1a(text))) {
      const run = tool(say.run, () => run_listing(pre, text, run));
      run.className = 'run';
      run.title = say.run_title;
      tools.appendChild(run);
      pre.classList.add('runnable');
    }
    pre.appendChild(tools);
  }

  // --------------------------------------------- running a listing in the page
  // The compiler built for WebAssembly, from the REPL's directory (/play/):
  // loaded on the first Run of a page, compiled once, a worker of its own for
  // every run -- `scaly run main.scaly`, the program as /work/main.scaly. No
  // standard input: the page is not cross-origin isolated, and needs not be.

  let compiler = null;
  function load_compiler(status) {
    if (!compiler) {
      compiler = import(new URL(site + 'play/load.mjs', location.href).href)
        .then(m => m.loadCompiler(status, { base: new URL(site + 'play/', location.href).href, isolated: false }))
        .catch(e => { compiler = null; throw e; });
    }
    return compiler;
  }

  function output_for(pre) {
    let box = pre.nextElementSibling;
    if (box && box.classList.contains('run-output')) return box;
    box = document.createElement('div');
    box.className = 'run-output';
    box.innerHTML = '<div class="run-status"></div><pre><code></code></pre>';
    pre.after(box);
    return box;
  }

  // The drawings a run showed (scaly/draw.scaly: drawing-<n>.svg), below
  // its output.
  function show_drawings(box, drawings) {
    const url = d => URL.createObjectURL(new Blob([d.text], { type: 'image/svg+xml' }));
    for (const d of drawings) {
      const img = document.createElement('img');
      img.className = 'run-drawing';
      img.alt = d.name;
      img.src = url(d);
      box.appendChild(img);
      box.classList.add('has-output');
    }
  }

  function run_listing(pre, text, button) {
    if (button._worker) {
      button._worker.terminate();
      button._worker = null;
      button.textContent = say.run;
      output_for(pre).querySelector('.run-status').textContent = say.stopped;
      return;
    }
    const box = output_for(pre);
    const status = box.querySelector('.run-status');
    const out = box.querySelector('code');
    const tell = (t, cls = '') => { status.textContent = t; status.className = 'run-status ' + cls; };
    out.textContent = '';
    for (const img of box.querySelectorAll('img.run-drawing')) img.remove();
    box.classList.remove('has-output');
    button.textContent = say.stop;
    tell(say.loading);
    load_compiler(t => tell(t + say.once)).then(({ module, files }) => {
      if (button.textContent !== say.stop) return;
      const worker = new Worker(new URL(site + 'play/worker.mjs', location.href), { type: 'module' });
      button._worker = worker;
      const decoders = { out: new TextDecoder(), err: new TextDecoder() };
      const t0 = performance.now();
      tell(say.running);
      const show = (bytes, kind) => {
        const s = document.createElement('span');
        if (kind === 'err') s.className = 'stderr';
        s.textContent = decoders[kind].decode(bytes, { stream: true });
        out.appendChild(s);
        box.classList.add('has-output');
      };
      const finish = (t, cls) => {
        worker.terminate();
        button._worker = null;
        button.textContent = say.run;
        tell(t, cls);
      };
      worker.onmessage = ({ data }) => {
        if (data.type === 'out' || data.type === 'err') show(data.bytes, data.type);
        else if (data.type === 'exit') {
          show_drawings(box, data.drawings || []);
          const ms = Math.round(performance.now() - t0);
          if (data.status === 0)
            finish(box.classList.contains('has-output') ? say.ran(ms) : say.ran_silent(ms), 'ok');
          else finish(say.ended(data.status, ms), 'bad');
        } else if (data.type === 'crash') finish(say.failed + data.text, 'bad');
      };
      worker.onerror = e => finish(say.failed + e.message, 'bad');
      worker.postMessage({ module, files: { ...files, '/work/main.scaly': text }, args: ['scaly', 'run', 'main.scaly'] });
    }, e => {
      button.textContent = say.run;
      tell(say.no_compiler + (e.message || e), 'bad');
    });
  }

  // --------------------------------------------------------------- the keys
  // (the search has its own: / goes to its box)

  document.addEventListener('keydown', e => {
    if (e.ctrlKey || e.metaKey || e.altKey || e.shiftKey) return;
    if (/^(INPUT|TEXTAREA|SELECT)$/.test(document.activeElement?.tagName || '')) return;
    const way = e.key === 'ArrowLeft' ? 'prev' : e.key === 'ArrowRight' ? 'next' : null;
    const link = way && document.querySelector('.page-top .page-steps a.' + way);
    if (link) location.href = link.href;
  });
})();
