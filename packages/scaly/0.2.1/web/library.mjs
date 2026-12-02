// A Scaly library in a web page: the module that stays and is called.
//
// `scaly build --target wasm32-wasip1 --library` writes a module without a
// program: no `_start`, but `_initialize` and the routines its source
// exports (`extern` with a body). Where wasi.mjs runs an instance once, this
// keeps one: its constructors run once, every call after that is a call of
// an export, and what the library holds in its globals it still holds at
// the next call. What a call allocated on its way it has given back when it
// returns (a Scaly routine's regions end with it), so the memory a thousand
// calls take is the memory the largest of them took.
//
//   import { MemoryFiles } from './wasi.mjs';
//   import { Library } from './library.mjs';
//   const files = new MemoryFiles({ '/work/doc.xml': text });
//   const lib = new Library(module, { cwd: '/work', files });
//   const name = lib.put('doc.xml');                 // { at, length }: the host's bytes, for this call
//   const { value, status, stdout, stderr } = await lib.call('open_document', name.at, name.length);
//   lib.text(at, length)                             // what the library points at, read before the next call
//
// The numbers of a call are WebAssembly's: an i32 or a pointer is a number,
// an i64 a BigInt. Text and bytes cross as an address and a length:
//  - the host's go into memory the HOST holds in the module (put, reserve):
//    theirs for the one call that follows, taken back when it returns;
//  - the library's stay the library's: a routine answers an address in its
//    own memory (and says how long what stands there is, as another result
//    or another export), and the host reads it (bytes, text) before it
//    calls again.
//
// What ends an instance, on purpose:
//  - a call that ends the program -- `exit`, a trap, a Scaly panic -- leaves
//    the instance where it stopped, its stack not unwound. It is dropped,
//    and the next call gets a new one, whose globals are as the source
//    writes them: `status` is the exit code, or the string `trap: ...`;
//  - a memory grows and never shrinks. With `recycle_above` (bytes) an
//    instance whose memory has grown past that is dropped after its call --
//    for a library that keeps nothing between calls.
// The environment and the working directory are read when an instance is
// made (the C library reads them once), so they are the constructor's.
//
// Not for the threads profile (wasm32-wasip1-threads), whose memory is the
// host's: threads.mjs has that.
import { MemoryFiles, Wasi, WasiExit } from './wasi.mjs';

const encoder = new TextEncoder();
const decoder = new TextDecoder();
const PAGE = 65536;

export class Library {
  constructor(module, { name = 'library', env = {}, cwd = '/', files = new MemoryFiles(), stdin = new Uint8Array(),
                        gpu = null, recycle_above = 0 } = {}) {
    this.module = module;
    this.name = name;
    this.env = env;
    this.cwd = cwd;
    this.files = files;
    this.stdin = stdin;
    this.gpu = gpu;
    this.recycle_above = recycle_above;
    this.wasi = null;
    this.instance = null;
    // how many instances there were, and how many calls the one there is has answered
    this.instances = 0;
    this.calls = 0;
    // the host's memory in the module: [base, base + size), `used` of it handed out
    this.base = 0;
    this.size = 0;
    this.used = 0;
  }

  // the instance, made when a call needs one
  async ready() {
    if (this.instance) return this.instance;
    const wasi = new Wasi({ args: [this.name], env: this.env, cwd: this.cwd, files: this.files, stdin: this.stdin, gpu: this.gpu });
    const instance = await WebAssembly.instantiate(this.module, wasi.imports(this.module));
    if (typeof instance.exports._initialize !== 'function' || typeof instance.exports._start === 'function')
      throw new Error('the module is no library (build it with scaly build --library)');
    wasi.initialize(instance);
    this.wasi = wasi;
    this.instance = instance;
    this.instances++;
    this.calls = 0;
    this.base = this.size = this.used = 0;
    return instance;
  }

  // the routines the library exports, by name (after ready())
  routines() {
    return WebAssembly.Module.exports(this.module).filter(e => e.kind === 'function' && e.name !== '_initialize').map(e => e.name);
  }

  // the bytes of the library's memory, 0 without an instance
  memory_bytes() {
    return this.instance ? this.instance.exports.memory.buffer.byteLength : 0;
  }

  // drop the instance; the next call makes a new one
  drop() {
    this.instance = null;
    this.wasi = null;
    this.base = this.size = this.used = 0;
  }

  // `n` bytes of the module's memory that are the host's until the call
  // that follows returns: their address (a multiple of 8). After ready().
  // The memory is grown for them -- pages the library's own allocator never
  // hands out -- and kept: the next call's bytes go where these were.
  reserve(n) {
    if (!this.instance) throw new Error('reserve() before ready()');
    const memory = this.instance.exports.memory;
    const need = (n + 7) & ~7;
    if (this.used + need > this.size) {
      if (this.size > 0 && memory.buffer.byteLength === this.base + this.size) {
        // still the end of the memory: the stretch gets longer
        const pages = Math.ceil((this.used + need - this.size) / PAGE);
        memory.grow(pages);
        this.size += pages * PAGE;
      } else {
        // the first bytes, or the library grew its memory in between: a
        // new stretch at the end (what this call already holds stays where
        // it is)
        const pages = Math.ceil(need / PAGE);
        this.base = memory.grow(pages) * PAGE;
        this.size = pages * PAGE;
        this.used = 0;
      }
    }
    const at = this.base + this.used;
    this.used += need;
    return at;
  }

  // bytes or a string (as UTF-8, a 0 behind it that `length` does not
  // count) into the host's memory: { at, length }
  put(data) {
    const bytes = typeof data === 'string' ? encoder.encode(data) : data;
    const at = this.reserve(bytes.length + 1);
    const into = new Uint8Array(this.instance.exports.memory.buffer, at, bytes.length + 1);
    into.set(bytes);
    into[bytes.length] = 0;
    return { at, length: bytes.length };
  }

  // a copy of `n` bytes of the library's memory at `at`, and the same as text
  bytes(at, n) {
    return new Uint8Array(this.instance.exports.memory.buffer, at, n).slice();
  }
  text(at, n) {
    return decoder.decode(new Uint8Array(this.instance.exports.memory.buffer, at, n));
  }

  // Call an exported routine. Answers { value, status, stdout, stderr }:
  // what the routine answered (undefined where it answers nothing), status
  // 0, and what it wrote to the standard streams during this call. Where
  // the call ended the program: no value, its exit code or `trap: ...` as
  // status, and the instance is gone.
  async call(routine, ...args) {
    const x = (await this.ready()).exports;
    const wasi = this.wasi;
    if (typeof x[routine] !== 'function') throw new Error(`the library exports no routine ${routine}`);
    wasi.out = [[], []];
    let value;
    try {
      value = x[routine](...args);
      this.calls++;
    } catch (e) {
      const status = e instanceof WasiExit ? e.code : 'trap: ' + (e && e.message || e);
      const result = { value: undefined, status, stdout: wasi.stdout_text(), stderr: wasi.stderr_text() };
      this.drop();
      return result;
    }
    this.used = 0;
    const result = { value, status: 0, stdout: wasi.stdout_text(), stderr: wasi.stderr_text() };
    if (this.recycle_above > 0 && this.memory_bytes() > this.recycle_above) this.drop();
    return result;
  }
}
