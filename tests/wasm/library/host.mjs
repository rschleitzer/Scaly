// tests/wasm/library/host.mjs -- a library called by its host: store.scaly,
// built with `scaly build --library`, in ONE instance of library.mjs.
//
//   node host.mjs <store.wasm> <web-dir of the standard library>
//
// Says `wasm: library PASS (...)` or what failed, exit code 0 or 1.
import { readFileSync } from 'node:fs';
import { join, resolve } from 'node:path';
import process from 'node:process';
import { pathToFileURL } from 'node:url';

const [wasm, web] = process.argv.slice(2);
if (!wasm || !web) {
  console.log('usage: node host.mjs <store.wasm> <web-dir>');
  process.exit(2);
}
const { MemoryFiles } = await import(pathToFileURL(resolve(web, 'wasi.mjs')));
const { Library } = await import(pathToFileURL(resolve(web, 'library.mjs')));
const module = await WebAssembly.compile(readFileSync(wasm));

const failures = [];
const check = (what, got, want) => { if (got !== want) failures.push(`${what}: ${JSON.stringify(got)}, not ${JSON.stringify(want)}`); };

// a library has no start of its own, and exports what its source exports
const exported = WebAssembly.Module.exports(module).map(e => e.name);
check('_start', exported.includes('_start'), false);
check('_initialize', exported.includes('_initialize'), true);

// the working directory is there because a file lies in it
const files = new MemoryFiles({ '/work/there.txt': '' });
const lib = new Library(module, { cwd: '/work', files });
const value = async (routine, ...args) => {
  const r = await lib.call(routine, ...args);
  if (r.status !== 0) failures.push(`${routine}: status ${r.status} ${r.stderr.slice(0, 200)}`);
  if (r.stderr !== '') failures.push(`${routine}: says ${JSON.stringify(r.stderr.slice(0, 200))}`);
  return r.value;
};

check('routines', lib.routines().join(' '), 'add_seven bump begin note joined joined_length say save churn leave divide stray');
check('add_seven(35)', await value('add_seven', 35), 42);

// a global keeps its value from call to call
check('bump(40)', await value('bump', 40), 40);
check('bump(2)', await value('bump', 2), 42);

// what lives on the library's own page stays: text the host hands in, kept
// as lines, and handed back joined
check('begin', await value('begin'), 0);
const words = ['one', 'zwei', 'trois: äöü €', 'x'.repeat(3000)];
for (let i = 0; i < words.length; i++) {
  const w = lib.put(words[i]);
  check(`note ${i}`, await value('note', w.at, w.length), i + 1);
}
check('begin again', await value('begin'), words.length);
const at = await value('joined');
check('joined', lib.text(at, await value('joined_length')), words.join(', '));

// the standard output of a call is that call's
const said = await lib.call('say', 7);
check('say', said.stdout, 'said 7\n');
check('say after say', (await lib.call('say', 8)).stdout, 'said 8\n');

// a file, over WASI, in the host's files
const name = lib.put('notes.txt');
check('save', await value('save', name.at, name.length), 1);
check('the file', new TextDecoder().decode(files.read('/work/notes.txt') ?? new Uint8Array()), words.join('\n') + '\n');

// what a call builds on its way it gives back: the memory after ten rounds
// is the memory after a thousand
let settled = 0;
for (let round = 1; round <= 1000; round++) {
  const w = lib.put('some bytes of the host, every round the same place');
  if (round === 2 && w.at !== lib.base) failures.push('the host\'s bytes did not go where the last call\'s were');
  const sum = await value('churn', 500);
  if (round === 1 && !(sum > 500 * 50)) failures.push(`churn: ${sum}`);
  if (round === 10) settled = lib.memory_bytes();
}
if (lib.memory_bytes() > settled) failures.push(`the memory grew from ${settled} bytes after round 10 to ${lib.memory_bytes()} after round 1000`);
check('one instance', lib.instances, 1);
const largest = lib.memory_bytes();

// a call that ends the program: its code, and the instance is gone -- the
// next call has a new one, whose globals are as the source writes them
const left = await lib.call('leave', 3);
check('leave: status', left.status, 3);
check('leave: value', left.value, undefined);
check('after leave: bump(1)', await value('bump', 1), 1);
check('after leave: instances', lib.instances, 2);

// ... or a failure Scaly notices, with its own code
const failed = await lib.call('divide', 1, 0);
check('divide by zero: status', failed.status, 26);
check('after a failure: divide', await value('divide', 84, 2), 42);
check('after a failure: instances', lib.instances, 3);

// ... and a trap of the machine
const trapped = await lib.call('stray', 0xfffffff0);
if (typeof trapped.status !== 'string' || !trapped.status.startsWith('trap: ')) failures.push(`a stray read: status ${trapped.status}`);
check('after a trap: divide', await value('divide', 84, 2), 42);
check('after a trap: instances', lib.instances, 4);

// a routine the library does not have
let refused = false;
try { await lib.call('no_such_routine'); } catch { refused = true; }
check('a routine it does not export', refused, true);

if (failures.length > 0) {
  for (const f of failures.slice(0, 12)) console.log('wasm: library FAIL ' + f);
  process.exit(1);
}
console.log(`wasm: library PASS (${lib.routines().length} routines, 1000 rounds in one instance, at most ${(largest / 1048576).toFixed(1)} MB)`);
