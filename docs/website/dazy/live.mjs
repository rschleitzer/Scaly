// The letter at the head of the page: a picture of it until the reader
// asks, then the editor itself -- dazy's modules and the two libraries
// (the core that holds the document, dazzle's engine that sets the pages),
// fetched from where the portal keeps them (data-pieces), with the letter's
// own files from beside this page (data-document). Nothing is fetched
// before the reader asks but a HEAD request that says whether the pieces
// are there; where they are not, the picture stays and the link under it
// leads to pages where the editor can be tried.
const box = document.getElementById('live');
const pieces = new URL(box.dataset.pieces, location.href);
const own = new URL(box.dataset.document, location.href);
const desk = box.querySelector('.live-desk');
const poster = box.querySelector('.live-poster');
const said = box.querySelector('.live-said');
const start = box.querySelector('.live-start');
const bar_box = box.querySelector('.live-bar');
const source = box.querySelector('.live-source code');
const NAMES = ['xml.dcl', 'letter.dtd', 'letter.xml', 'letter.dsl'];
// the page of the letter in points (letter.dsl: 130mm), and how wide a
// point is drawn where the desk is as wide as it is now
const PAGE_WIDTH = 130 / 25.4 * 72;
const scale_now = () => Math.min(1.4, (desk.clientWidth - 2) / (PAGE_WIDTH * 96 / 72));

const say = (text, wrong = false) => { said.textContent = text; said.classList.toggle('wrong', wrong); };

async function bytes(url) {
  const answer = await fetch(url);
  if (!answer.ok) throw new Error(`${url.pathname}: ${answer.status}`);
  return new Uint8Array(await answer.arrayBuffer());
}

let begun = false;
async function begin(at) {
  if (begun) return;
  begun = true;
  start.disabled = true;
  box.classList.add('is-loading');
  say('Loading the editor: the core that holds the document, and the engine that sets it \u2026');
  const began = performance.now();
  try {
    const from = name => import(new URL(name, pieces).href);
    const [{ MemoryFiles }, { Core }, { Engine }, { Editor, prolog_of }, { View }, { bar }, core_module, engine_module, handles, ...read] = await Promise.all([
      from('wasi.mjs'), from('core.mjs'), from('engine.mjs'), from('editor.mjs'), from('view.mjs'), from('bar.mjs'),
      WebAssembly.compileStreaming(fetch(new URL('core.wasm', pieces))),
      WebAssembly.compileStreaming(fetch(new URL('engine.wasm', pieces))),
      fetch(new URL('letter.json', own)).then(answer => answer.json()),
      ...NAMES.map(name => bytes(new URL(name, own))),
    ]);
    const files = {};
    NAMES.forEach((name, i) => { files['/work/' + name] = read[i]; });
    // the core holds the document, the engine sets it; the editor stands between
    const core = new Core(core_module, { cwd: '/work', files: new MemoryFiles(files) });
    const engine = new Engine(engine_module, { env: { DAZZLE_FONTS: '', SP_CHARSET_FIXED: 'YES', SP_ENCODING: 'XML' }, cwd: '/work', files: new MemoryFiles(files) });
    const text = new TextDecoder().decode(files['/work/letter.xml']);
    const editor = new Editor({ core, engine, prolog: prolog_of(text), stylesheet: 'letter.dsl', declaration: 'xml.dcl', ...handles });
    const opened = await editor.open('letter.xml');
    if (opened.status !== 0) throw new Error(`letter.xml is not opened (${opened.status}) ${opened.messages}`);
    // the pages in the place of the picture, as large as it was
    const pages = document.createElement('div');
    pages.className = 'live-pages';
    const scale = scale_now();
    const view = new View(editor, pages, { scale, label: 'The letter', roles: handles.roles ?? {} });
    desk.replaceChild(pages, poster);
    await view.refresh();
    const told = [];
    let waiting = 0;
    view.on_change = async () => {
      for (const tell of told) await tell();
      const path = (await editor.path()).map(step => step.name).join(' \u203a ');
      const count = editor.description.pages.length;
      say(`${path || 'letter'} \u2014 ${count} page${count === 1 ? '' : 's'}`);
      // the document as it is written, with the element of the caret marked
      clearTimeout(waiting);
      waiting = setTimeout(() => view.run(async () => {
        const { xml, from, to } = await editor.source();
        const mark = document.createElement('mark');
        mark.textContent = xml.slice(from, to);
        source.replaceChildren(xml.slice(0, from), mark, xml.slice(to));
      }), 120);
    };
    view.on_refused = () => say('The document type does not take that here.', true);
    bar_box.replaceChildren();
    bar(bar_box, editor, view, handles, told);
    // the letter as a PDF: the engine that set these pages writes it
    const pdf = document.createElement('button');
    pdf.type = 'button';
    pdf.textContent = 'PDF';
    pdf.title = 'The letter as it stands, as a PDF: written here by the engine that set the page, and handed to the browser';
    pdf.addEventListener('mousedown', event => event.preventDefault());
    pdf.addEventListener('click', () => view.run(async () => {
      const made = await editor.pdf();
      if (!made) return say('The PDF is not written.', true);
      const link = document.createElement('a');
      link.href = URL.createObjectURL(new Blob([made], { type: 'application/pdf' }));
      link.download = 'letter.pdf';
      link.click();
      setTimeout(() => URL.revokeObjectURL(link.href), 10000);
    }));
    bar_box.appendChild(pdf);
    box.classList.remove('is-loading');
    box.classList.add('is-on');
    start.hidden = true;
    // the caret where the reader clicked the picture, else behind the heading
    const k = scale * 96 / 72 / 1000;
    await view.run(() => at ? editor.click(0, at.x / k, at.y / k) : editor.click(0, 300000, 52000));
    view.input.focus({ preventScroll: true });
    await view.on_change();
    box.dataset.ready = String(Math.round(performance.now() - began));
    // for a look from the console
    globalThis.dazy = { core, engine, editor, view };
  } catch (error) {
    begun = false;
    start.disabled = false;
    box.classList.remove('is-loading');
    say(`The editor did not start here (${String(error && error.message || error).split('\n')[0]}).`, true);
    box.classList.add('still');
    throw error;
  }
}

// Are the pieces there? Then the picture is a button.
try {
  const answer = await fetch(new URL('core.wasm', pieces), { method: 'HEAD' });
  if (answer.ok && typeof WebAssembly === 'object' && WebAssembly.compileStreaming) {
    box.classList.add('can');
    start.hidden = false;
    start.addEventListener('click', () => begin(null));
    poster.addEventListener('click', event => {
      const frame = poster.getBoundingClientRect();
      begin({ x: event.clientX - frame.left, y: event.clientY - frame.top });
    });
  }
} catch { /* the picture stays */ }
