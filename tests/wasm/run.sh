#!/bin/bash
# The wasm profile (W1 slices 4 and 5): programs built for wasm32-wasip1 by the
# tool (`scaly build --target wasm32-wasip1`, the standard library and its
# `_wasm` native files compiled for the target into a scratch cache) and
# run under two WASI hosts: node's own, and the host a web page runs one on
# (packages/scaly/<version>/web/wasi.mjs, its file system in memory, driven from
# the command line by web/run.mjs beside it).
#
#   1. this directory's fixtures: the profile itself -- the program's own entry
#      (WASI's `__main_void` / `__main_argc_argv`, its arguments), allocation,
#      files and clocks over WASI, a parallel `for` run inline on the one core;
#      and the module's exports (exports.scaly: a routine that is `extern`
#      with a body), which tests/wasm/exports.mjs calls after the program ran;
#      and a library (tests/wasm/library/: `scaly build --library`, a module
#      without a program that its host keeps and calls)
#   2. the whole regression corpus, by tests/regress/run.py's rules (stdout says
#      PASS; `; expect-rc:` with `; expect-out:`; an `xfail_` must not
#      compile), every catch point and trap among them -- wasm exception
#      handling through compiler/wasm_eh.cpp and wasi-libc's libsetjmp. Skipped,
#      each with its reason: the IR gates of the host (`; expect-ir:`), what
#      links libLLVM (`; link: llvm`), and the fixtures tests/wasm/skip names
#      (a 64-bit host's layout written down as numbers, an untyped function
#      pointer to a function that answers a pointer).
#   3. two programs of tests/gpu built with --gpu: the module asks its host
#      for a graphics card, and without one writes what it writes without the
#      switch (the card itself is tests/gpu/web/run.sh's, in a browser)
#
# All three run once per host. Then, on the page's host alone (node's WASI
# has no threads):
#
#   4. THE THREADS PROFILE, wasm32-wasip1-threads: the fiber suite's fixtures
#      of parallel loops, the task pool, threads and fork-join (THREADED
#      below), built for it and run on four threads each -- stdout and exit
#      code as their markers say --, and then the whole regression corpus
#      again. Not among them: parallel_read (a thread of a page has no files:
#      packages/scaly/<version>/web/thread.mjs says why) and
#      parallel_spike_no_fork (its verdict rests on windows of a few
#      microseconds, and a clock read through the host costs about that).
#
#   5. A CLUSTER IN ONE PROCESS: the programs of tests/cluster built for the
#      threads profile, their nodes workers of one node process on one
#      network of the host (web/net.mjs: the sockets WASI does not have),
#      and tests/cluster/wasm.mjs runs tests/cluster/run.sh's scenarios over
#      it -- ping-pong, the late frame, kill -9, the stamp mismatch, the
#      distributed trainer's parity and its fault --, and two of its own: a
#      node that falls silent, which only the heartbeat finds, and the render
#      farm of the cluster showcase (web/cluster/render.scaly, a plain `for`
#      built with --cluster), whose picture is the program's alone bit for
#      bit where helpers -- found on the network's group -- render its
#      passes, whatever helper is lost on the way.
#
# Needs a wasi-sdk ($WASI_SDK, else ~/opt/wasi-sdk-*) and node; SKIPPED by name
# without either.
#
# Usage: tests/wasm/run.sh [stage-binary]   (default /tmp/scalyc_stage2; the
#        tool beside it, tools/scaly-of.sh)
#
# A fixture of 4 marked `; Isolated:` counts forks and submits, which follow
# measured time: beside other suites a cold loop measures as heavy and forks
# (parallel_hotspot's "wave1-forked"). With WASM_DEFER=<dir> such a fixture
# is built as always but not run -- its module is left in <dir> -- and
#        tests/wasm/run.sh --deferred <dir>
# runs them later, alone (tools/bar.sh does it after its lanes, beside
# tests/cluster). Without WASM_DEFER they run in their place, as before.
cd "$(dirname "$0")/../.." || exit 1
. tests/platform.sh || exit 1
DEFERRED=""
if [ "${1:-}" = --deferred ]; then
  DEFERRED=${2:?"usage: tests/wasm/run.sh --deferred <dir>"}
  set --
fi
STAGE=${1:-$SCALY_STAGE_DEFAULT}
TOOL=$(tools/scaly-of.sh "$STAGE")
T=wasm32-wasip1

wasi="${WASI_SDK:-}"
if [ -z "$wasi" ]; then
  for cand in "$HOME"/opt/wasi-sdk-*; do [ -d "$cand" ] && wasi="$cand"; done
fi
if [ -z "$wasi" ] || [ ! -x "$wasi/bin/clang" ]; then
  echo "wasm: SKIP (no wasi-sdk: set WASI_SDK)"; exit 0
fi
# a node that STARTS (tools/node.sh): one that is merely there fails every run
NODE=$(tools/node.sh) || { echo "wasm: SKIP (no node that starts, to run a WASI module)"; exit 0; }
PAGE="packages/scaly/$(tools/version.sh scaly)/web/run.mjs"

# a fixture of 4, built: its stdout and exit code as its markers say, on four threads
run_threaded() {
  local n=$1 wasm=$2 src=tests/fiber/$1.scaly want want_rc out rc
  want=$(sed -n 's/^; Expected: //p' "$src")
  want_rc=$(sed -n 's/^; ExpectedExit: //p' "$src" | head -1)
  out=$(SCALY_WORKERS=4 "$NODE" --no-warnings "$PAGE" "$wasm" 2>"$wasm.err"); rc=$?
  if [ "$rc" = "${want_rc:-0}" ] && [ "$out" = "$want" ]; then
    pass=$((pass+1))
  else
    fail=$((fail+1)); failures+=("$n(rc=$rc: $(printf '%s' "$out" | tail -c 100 | tr '\n' ' ')$(tail -c 120 "$wasm.err" | tr '\n' ' '))")
  fi
}

if [ -n "$DEFERRED" ]; then
  pass=0; fail=0; failures=()
  for wasm in "$DEFERRED"/*.wasm; do
    [ -e "$wasm" ] || { echo "wasm (threads, alone): nothing deferred"; exit 0; }
    run_threaded "$(basename "$wasm" .wasm)" "$wasm"
  done
  echo "wasm (threads, alone): fixtures $pass PASS, $fail FAIL ${failures[*]}"
  [ $fail -eq 0 ]; exit
fi
[ -x "$TOOL" ] || { echo "wasm: FAIL — no tool beside $STAGE ($TOOL)"; exit 1; }

WORK=$(mktemp -d)
trap 'rm -rf "$WORK"' EXIT
# the tool's C compiler: the wasi-sdk's clang over its sysroot
# On Windows the clang itself: the tool starts the C compiler through
# cmd.exe, which runs no shell script, and the clang.cfg beside it names
# the same sysroot (the short spelling survives a space in the path)
case "$(uname -s)" in
  MINGW*|MSYS*|CYGWIN*) WASI_CC=$(cygpath -ms "$wasi/bin/clang.exe") ;;
  *) printf '#!/bin/sh\nexec "%s/bin/clang" --sysroot="%s/share/wasi-sysroot" "$@"\n' "$wasi" "$wasi" > "$WORK/cc"
     chmod 755 "$WORK/cc"; WASI_CC="$WORK/cc" ;;
esac
export SCALY_CC="$WASI_CC" SCALY_CACHE="$WORK/cache"
JOBS=${REGRESS_JOBS:-$(getconf _NPROCESSORS_ONLN 2>/dev/null || echo 4)}
PY=$(command -v python3 || command -v python) || { echo "wasm: no python3" >&2; exit 2; }

failed=0
for host in node page; do
  case $host in
    node) RUN="$NODE --no-warnings tests/wasm/run.mjs" ;;
    page) RUN="$NODE --no-warnings $PAGE" ;;
  esac

  # 1. the profile; built first and alone, which also fills the cache with the
  # standard library for the target before the corpus builds in parallel
  pass=0; fail=0; failures=()
  for src in tests/wasm/*.scaly; do
    n=$(basename "$src" .scaly)
    args=$(sed -n 's/^; run-args: *//p' "$src" | head -1)
    if ! "$TOOL" build --target $T "$src" -o "$WORK/$n.wasm" > "$WORK/$n.build" 2>&1; then
      fail=$((fail+1)); failures+=("$n(build: $(grep -m1 -i 'error' "$WORK/$n.build" | cut -c1-120))"); continue
    fi
    # shellcheck disable=SC2086
    out=$($RUN "$WORK/$n.wasm" $args 2>&1); rc=$?
    if [ "$rc" = 0 ] && [ "$(printf '%s\n' "$out" | grep -v '^$' | tail -1)" = PASS ]; then
      pass=$((pass+1))
    else
      fail=$((fail+1)); failures+=("$n(rc=$rc: $(printf '%s' "$out" | tail -c 160 | tr '\n' ' '))")
    fi
  done
  echo "wasm ($host): profile $pass PASS, $fail FAIL ${failures[*]}"
  [ $fail -eq 0 ] || failed=1

  # ... and what a module exports: the routines of exports.scaly that are
  # `extern` with a body, called by the host in the instance the program ran
  # in (once: the calls go past WASI, whatever host started the program)
  if [ $host = node ] && [ -f "$WORK/exports.wasm" ]; then
    "$NODE" --no-warnings tests/wasm/exports.mjs "$WORK/exports.wasm" || failed=1
  fi

  # ... and a library (`scaly build --library`, tests/wasm/library/): a
  # module without a program, kept in one instance by the standard library's
  # host for it (web/library.mjs) and called a thousand times -- built plain
  # and with --release; and what is no library is refused with its reason
  if [ $host = node ]; then
    lib_pass=0; lib_fail=0; lib_failures=()
    for flavour in "" --release; do
      # shellcheck disable=SC2086
      if "$TOOL" build --target $T --library $flavour tests/wasm/library/store.scaly -o "$WORK/store$flavour.wasm" > "$WORK/store$flavour.build" 2>&1 \
         && out=$("$NODE" --no-warnings tests/wasm/library/host.mjs "$WORK/store$flavour.wasm" "$(dirname "$PAGE")" 2>&1) \
         && [ "${out#wasm: library PASS}" != "$out" ]; then
        lib_pass=$((lib_pass+1))
      else
        lib_fail=$((lib_fail+1)); lib_failures+=("store$flavour($(tail -c 200 "$WORK/store$flavour.build" | tr '\n' ' ')$(printf '%s' "${out:-}" | tail -c 200 | tr '\n' ' '))")
      fi
    done
    # refused: the build fails, says why, and writes no module
    refused() {
      local n=$1 want=$2; shift 2
      "$@" -o "$WORK/$n.out" > "$WORK/$n.build" 2>&1; local rc=$?
      if [ $rc -ne 0 ] && grep -qF "$want" "$WORK/$n.build" && [ ! -e "$WORK/$n.out" ]; then
        lib_pass=$((lib_pass+1))
      else
        lib_fail=$((lib_fail+1)); lib_failures+=("$n(rc=$rc: $(tail -c 160 "$WORK/$n.build" | tr '\n' ' '))")
      fi
    }
    for src in tests/wasm/library/refused_*.scaly; do
      refused "$(basename "$src" .scaly)" "$(sed -n 's/^; refused: //p' "$src")" "$TOOL" build --target $T --library "$src"
    done
    # no target: this machine's, for which no library is built yet; and the
    # threads profile, whose memory is its host's
    refused native "a native library is not built yet" "$TOOL" build --library tests/wasm/library/store.scaly
    refused threads "not built for the threads profile yet" "$TOOL" build --target $T-threads --library tests/wasm/library/store.scaly
    echo "wasm: library $lib_pass PASS, $lib_fail FAIL ${lib_failures[*]}"
    [ $lib_fail -eq 0 ] || failed=1
  fi

  # 2. the regression corpus
  REGRESS_TARGET=$T REGRESS_RUN="$RUN" REGRESS_SKIP=tests/wasm/skip REGRESS_NAME="wasm ($host): regress" \
    "$PY" tests/regress/run.py "$STAGE" "$TOOL" "" "$WORK" "$JOBS" || failed=1

  # 3. a program built with --gpu asks its host for a graphics card (the
  # import module scaly_gpu; one built without asks for nothing), and under
  # a host without a card -- both of these -- it writes what it writes
  # without the switch. The card itself: tests/gpu/web/run.sh, in a browser.
  pass=0; fail=0; failures=()
  for src in tests/gpu/webgpu/integers32.scaly tests/gpu/reductions.scaly; do
    n=$(basename "$src" .scaly)
    if [ ! -f "$WORK/$n.gpu.wasm" ]; then
      "$TOOL" build --target $T "$src" -o "$WORK/$n.plain.wasm" > "$WORK/$n.build" 2>&1 &&
        "$TOOL" build --target $T --gpu "$src" -o "$WORK/$n.gpu.wasm" >> "$WORK/$n.build" 2>&1 ||
        { fail=$((fail+1)); failures+=("$n(build: $(grep -m1 -i 'error' "$WORK/$n.build" | cut -c1-120))"); continue; }
    fi
    asks() { "$NODE" -e 'const m = new WebAssembly.Module(require("fs").readFileSync(process.argv[1])); process.exit(WebAssembly.Module.imports(m).some(i => i.module === "scaly_gpu") ? 0 : 1)' "$1"; }
    # shellcheck disable=SC2086
    plain=$($RUN "$WORK/$n.plain.wasm" 2>&1); prc=$?
    # shellcheck disable=SC2086
    card=$($RUN "$WORK/$n.gpu.wasm" 2>&1); crc=$?
    if [ "$prc" = 0 ] && [ "$crc" = 0 ] && [ -n "$plain" ] && [ "$plain" = "$card" ] && asks "$WORK/$n.gpu.wasm" && ! asks "$WORK/$n.plain.wasm"; then
      pass=$((pass+1))
    else
      fail=$((fail+1)); failures+=("$n(rc=$prc/$crc: $(printf '%s' "$card" | tail -c 120 | tr '\n' ' '))")
    fi
  done
  echo "wasm ($host): --gpu without a card $pass PASS, $fail FAIL ${failures[*]}"
  [ $fail -eq 0 ] || failed=1
done

# 4. the threads profile, on the page's host
THREADED="forkjoin_after_pool forkjoin_emit forkjoin_runtime parallel_alias parallel_defer parallel_for
  parallel_hotspot parallel_kept_value parallel_local_scratch parallel_reduce parallel_reduce_fp
  parfor_fault_cancels parfor_fault_caught parfor_fault_fatal shared_global taskgroup_dispose taskpool
  taskpool_default thread_alloc thread_churn thread_deep_stack thread_hello thread_reclaim trace_balance"
TT=wasm32-wasip1-threads
RUN="$NODE --no-warnings $PAGE"
pass=0; fail=0; failures=(); deferred=0
for n in $THREADED; do
  src=tests/fiber/$n.scaly
  if ! "$TOOL" build --target $TT "$src" -o "$WORK/t_$n.wasm" > "$WORK/t_$n.build" 2>&1; then
    fail=$((fail+1)); failures+=("$n(build: $(grep -m1 -i 'error' "$WORK/t_$n.build" | cut -c1-120))"); continue
  fi
  if [ -n "${WASM_DEFER:-}" ] && grep -q '^; Isolated:' "$src"; then
    mkdir -p "$WASM_DEFER" && cp "$WORK/t_$n.wasm" "$WASM_DEFER/$n.wasm" && deferred=$((deferred+1)) && continue
  fi
  run_threaded "$n" "$WORK/t_$n.wasm"
done
# A thread that ends the program: its status is the program's, EVERY time.
# The program's own thread, woken by the thread's end, ended with a status of
# its own, and its host heard that one first in 1 run of 30 (eio_wasm.c,
# scaly_thread_ended) -- one run says little of a race, so thirty more.
if [ -f "$WORK/t_parfor_fault_fatal.wasm" ]; then
  other=0
  for ((i = 0; i < 30; i++)); do
    SCALY_WORKERS=4 "$NODE" --no-warnings "$PAGE" "$WORK/t_parfor_fault_fatal.wasm" > /dev/null 2>&1
    [ $? = 15 ] || other=$((other+1))
  done
  if [ $other = 0 ]; then pass=$((pass+1)); else
    fail=$((fail+1)); failures+=("parfor_fault_fatal($other of 30 more runs ended with another status than its thread's)")
  fi
fi
echo "wasm (threads): fixtures $pass PASS, $fail FAIL${WASM_DEFER:+, $deferred deferred to run alone} ${failures[*]}"
[ $fail -eq 0 ] || failed=1
SCALY_WORKERS=4 REGRESS_TARGET=$TT REGRESS_RUN="$RUN" REGRESS_SKIP=tests/wasm/skip REGRESS_NAME="wasm (threads): regress" \
  "$PY" tests/regress/run.py "$STAGE" "$TOOL" "" "$WORK" "$JOBS" || failed=1

# 5. a cluster in one process
mkdir -p "$WORK/cluster"
built=1
for n in roundtrip xproc_recv xproc_send pingpong lateframe kill9 stamp_a stamp_b train; do
  if ! "$TOOL" build --target $TT tests/cluster/$n.scaly -o "$WORK/cluster/$n.wasm" > "$WORK/cluster/$n.build" 2>&1; then
    echo "wasm (cluster): FAIL — $n does not build ($(grep -m1 -i 'error' "$WORK/cluster/$n.build" | cut -c1-120))"
    built=0
  fi
done
if ! "$TOOL" build --target $TT --cluster web/cluster/render.scaly -o "$WORK/cluster/render.wasm" > "$WORK/cluster/render.build" 2>&1; then
  echo "wasm (cluster): FAIL — render does not build ($(grep -m1 -i 'error' "$WORK/cluster/render.build" | cut -c1-120))"
  built=0
fi
if [ $built -eq 1 ]; then
  # with a standard input that stays open and says nothing: a helper that only
  # sleeps must not wait for it (the host read the input at every poll, and the
  # render farm then stopped wherever this suite had such an input)
  "$NODE" --no-warnings tests/cluster/wasm.mjs "packages/scaly/$(tools/version.sh scaly)/web" "$WORK/cluster" \
    < <(exec sleep 120 2> /dev/null) || failed=1
else
  failed=1
fi

[ $failed -eq 0 ]
