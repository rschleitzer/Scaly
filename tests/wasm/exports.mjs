// The exports of a module (tests/wasm/exports.scaly): run the program under
// node's WASI, then call the routines it exports -- `extern` with a body --
// in the same instance.
//
//   node exports.mjs <exports.wasm>
//
// Says `wasm: exports PASS` or what failed, exit code 0 or 1.
import { readFile } from 'node:fs/promises';
import { WASI } from 'node:wasi';
import process, { argv, cwd, env } from 'node:process';

const wasi = new WASI({ version: 'preview1', args: [argv[2]], env: { ...env, PWD: cwd() }, preopens: { '/': '/' }, returnOnExit: true });
const module = await WebAssembly.compile(await readFile(argv[2]));
const scaly_gpu = { forced: () => 0, run: () => 0, kept: () => { } };
const instance = await WebAssembly.instantiate(module, { ...wasi.getImportObject(), scaly_gpu });

const failures = [];
const check = (what, got, want) => { if (got !== want) failures.push(`${what}: ${got}, not ${want}`); };

const names = WebAssembly.Module.exports(module).filter(e => e.kind === 'function').map(e => e.name);
for (const name of ['add_seven', 'wide_product', 'bump', 'fill', 'sum_bytes'])
  if (!names.includes(name)) failures.push(`no export ${name}`);
for (const name of names)
  if (name.includes('not_exported')) failures.push(`${name} is exported`);

// the program first: it writes PASS (the profile checks that) and has
// bumped the counter to 40
check('the program', wasi.start(instance), 0);

if (failures.length === 0) {
  const x = instance.exports;
  check('add_seven(35)', x.add_seven(35), 42);
  check('add_seven(-7)', x.add_seven(-7), 0);
  // 64 bits in and out: a BigInt on this side
  check('wide_product(2^33, 3)', x.wide_product(8589934592n, 3n), 25769803776n);
  // the global the program left at 40 keeps its value from call to call
  check('bump(1)', x.bump(1), 41);
  check('bump(1) again', x.bump(1), 42);
  // bytes of the module's memory, on a page the host adds to it
  const at = x.memory.grow(1) * 65536;
  x.fill(at, 4, 10);
  const bytes = new Uint8Array(x.memory.buffer, at, 4);
  check('fill', Array.from(bytes).join(','), '10,11,12,13');
  bytes[3] = 200;
  check('sum_bytes', x.sum_bytes(at, 4), 233);
}

if (failures.length > 0) {
  for (const f of failures) console.log('wasm: exports FAIL ' + f);
  process.exit(1);
}
console.log('wasm: exports PASS');
