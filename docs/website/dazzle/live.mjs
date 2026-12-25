// The stylesheet at the head of the page, and the page it sets: a picture
// until the reader asks -- by the button, or by changing a character --,
// then dazzle itself, the engine as a library for WebAssembly, kept in one
// instance and run again for every change (engine.mjs), its pages drawn on
// a canvas where the layout put every character (pages.mjs). The pieces
// are fetched from where the portal keeps them (data-pieces); where they
// are not, the picture stays.
const box = document.getElementById('live');
const pieces = new URL(box.dataset.pieces, location.href);
const own = new URL(box.dataset.sample, location.href);
const desk = box.querySelector('.live-desk');
const poster = box.querySelector('.live-poster');
const said = box.querySelector('.live-said');
const start = box.querySelector('.live-start');
const messages = box.querySelector('.live-messages');
const texts = { 'notice.dsl': box.querySelector('#live-dsl'), 'notice.xml': box.querySelector('#live-xml') };
// the page in points (notice.dsl: 148mm), and how wide a point is drawn
const PAGE_WIDTH = 148 / 25.4 * 72;
const scale_now = () => Math.min(1, (desk.clientWidth - 32) / (PAGE_WIDTH * 96 / 72));

const say = (text, wrong = false) => { said.textContent = text; said.classList.toggle('wrong', wrong); };

// ---- the two texts, one shown at a time
const tabs = [...box.querySelectorAll('[role="tab"]')];
function show(tab) {
  for (const t of tabs) {
    const on = t === tab;
    t.setAttribute('aria-selected', String(on));
    t.tabIndex = on ? 0 : -1;
    document.getElementById(t.getAttribute('aria-controls')).hidden = !on;
  }
}
tabs.forEach((tab, i) => {
  tab.addEventListener('click', () => show(tab));
  tab.addEventListener('keydown', event => {
    const to = event.key === 'ArrowRight' ? tabs[(i + 1) % tabs.length] : event.key === 'ArrowLeft' ? tabs[(i + tabs.length - 1) % tabs.length] : null;
    if (to) { event.preventDefault(); show(to); to.focus(); }
  });
});
let engine = null, files = null, drawing = null, loading = null;

async function load() {
  start.disabled = true;
  box.classList.add('is-loading');
  say('Loading the engine \u2026');
  const from = name => import(new URL(name, pieces).href);
  const [{ MemoryFiles }, { Engine }, pages, module, declaration] = await Promise.all([
    from('wasi.mjs'), from('engine.mjs'), from('pages.mjs'),
    WebAssembly.compileStreaming(fetch(new URL('engine.wasm', pieces))),
    fetch(new URL('xml.dcl', own)).then(answer => { if (!answer.ok) throw new Error('xml.dcl: ' + answer.status); return answer.arrayBuffer(); }),
  ]);
  files = new MemoryFiles({ '/work/xml.dcl': new Uint8Array(declaration) });
  // (no font files: the standard fonts of a PDF, which have none)
  engine = new Engine(module, { env: { DAZZLE_FONTS: '', SP_CHARSET_FIXED: 'YES', SP_ENCODING: 'XML' }, cwd: '/work', files });
  drawing = pages;
  box.classList.remove('is-loading');
  box.classList.add('is-on');
  start.hidden = true;
}

// One run of the engine over the two texts as they stand, and its pages drawn.
async function set() {
  for (const [name, area] of Object.entries(texts)) files.write('/work/' + name, area.value);
  files.remove('/work/pages.json');
  const began = performance.now();
  const { status, stderr } = await engine.run(['-t', 'canvas', '-o', 'pages.json', '-d', 'notice.dsl', 'xml.dcl', 'notice.xml']);
  const took = performance.now() - began;
  const out = files.text('/work/pages.json');
  messages.textContent = stderr.trim();
  messages.hidden = stderr.trim() === '';
  if (out === null) return say(`No page: the engine ended with ${status}. What it said stands under the texts.`, true);
  const description = JSON.parse(out);
  const faces = await drawing.load_fonts(description, () => null);
  const scale = scale_now();
  const sheets = description.pages.map((_, i) => {
    const canvas = document.createElement('canvas');
    canvas.setAttribute('role', 'img');
    canvas.setAttribute('aria-label', `Page ${i + 1} of ${description.pages.length}, as the stylesheet sets it`);
    drawing.draw_page(canvas, description, i, { faces, scale });
    return canvas;
  });
  desk.replaceChildren(...sheets);
  const count = description.pages.length;
  say(`${count} page${count === 1 ? '' : 's'}, set in ${took < 10 ? took.toFixed(1) : Math.round(took)} ms` + (status === 0 ? '' : ` \u2014 with messages (exit ${status})`), status !== 0);
  box.dataset.set = String((Number(box.dataset.set) || 0) + 1);
}

// One run at a time; a change that comes while one is going sets once more
// behind it, so a hand that types fast waits for one run at most.
let running = false, again = false;
async function changed() {
  if (running) { again = true; return; }
  running = true;
  try {
    loading ??= load();
    await loading;
    do { again = false; await set(); } while (again);
  } catch (error) {
    loading = null;
    start.disabled = false;
    box.classList.remove('is-loading');
    say(`The engine did not start here (${String(error && error.message || error).split('\n')[0]}).`, true);
    throw error;
  } finally {
    running = false;
  }
}

// the pages as a PDF: the same engine, the other backend
box.querySelector('.live-pdf').addEventListener('click', async () => {
  await changed();
  files.remove('/work/notice.pdf');
  await engine.run(['-t', 'pdf', '-o', 'notice.pdf', '-d', 'notice.dsl', 'xml.dcl', 'notice.xml']);
  const made = files.read('/work/notice.pdf');
  if (made === null) return say('The PDF is not written: see the messages.', true);
  const link = document.createElement('a');
  link.href = URL.createObjectURL(new Blob([made.slice()], { type: 'application/pdf' }));
  link.download = 'notice.pdf';
  link.click();
  setTimeout(() => URL.revokeObjectURL(link.href), 10000);
});

// Are the pieces there? Then a change sets the page.
try {
  const answer = await fetch(new URL('engine.wasm', pieces), { method: 'HEAD' });
  if (answer.ok && typeof WebAssembly === 'object' && WebAssembly.compileStreaming) {
    box.classList.add('can');
    start.hidden = false;
    start.addEventListener('click', () => changed());
    for (const area of Object.values(texts)) {
      area.readOnly = false;
      area.addEventListener('input', () => changed());
    }
    let waiting = 0;
    addEventListener('resize', () => { clearTimeout(waiting); if (engine) waiting = setTimeout(changed, 200); });
  }
} catch { /* the picture stays */ }
