#!/bin/bash
# tests/math/run.sh [compiler] -- scaly/math.scaly against the exact values
# and across builds.
#
#   1. Each function, built for this machine (the compiler under
#      SCALY_POISON), on random numbers of its
#      domain and its special values: the largest error at most 0.51 units
#      in the last place (check.py: Python's decimal to 60 digits). A
#      machine whose programs multiply and add with two roundings -- x86_64,
#      where no newer processor is named; fused.scaly asks -- is held to what
#      math.scaly promises there (`relaxed`: one unit, tan, atan2 and hypot
#      two), and the same program built with -mcpu=x86-64-v3 to the 0.51.
#   2. Where this is a Mac that runs x86_64 (Rosetta 2): the same program
#      built for x86_64 with -mcpu=haswell (FMA) prints the same bits as the
#      one built here, on the numbers of 1 -- the condition for a cluster of
#      both -- and built for the generic x86_64 (no FMA: relaxed -- as fast,
#      not as exact) stays within a unit in the last place (tan, atan2,
#      hypot: two). SKIPPED by name elsewhere.
#
# The exact values are the cost (decimal, one core each), so the checks run
# side by side, each function in a directory of its own: MATH_JOBS at once
# (default every core), pow's first.
set -u
cd "$(dirname "$0")/../.."
BIN="${1:-/tmp/scalyc_stage2}"
WORK="$(mktemp -d)"
trap 'rm -rf "$WORK"' EXIT
FNS="exp exp2 expm1 log log2 log10 log1p sin cos tan atan asin acos atan2 pow hypot cbrt sinh cosh tanh"
JOBS=${MATH_JOBS:-$(getconf _NPROCESSORS_ONLN 2>/dev/null || echo 4)}
pass=0; fail=0; failures=()
verdict() { if [ "$1" = 0 ]; then pass=$((pass+1)); else fail=$((fail+1)); failures+=("$2"); fi; }
# under SCALY_POISON: the compiler reading a released page faults here
# (the type of `to_bits` once lived on one)
if ! SCALY_POISON=1 "$BIN" -O2 -o "$WORK/bits" tests/math/bits.scaly > "$WORK/build.log" 2>&1; then
  echo "math: FAIL — tests/math/bits.scaly does not build ($(grep -m1 error "$WORK/build.log" | cut -c1-120))"; exit 1
fi
# does a program built here multiply and add with one rounding?
"$BIN" -O2 -o "$WORK/fused" tests/math/fused.scaly > "$WORK/build.log" 2>&1
FUSED="$("$WORK/fused" 3 | tr -d '\r')"
V3=0
case "$FUSED" in
  fused) ;;
  apart)
    echo "math: this machine's programs multiply and add with two roundings: relaxed"
    if "$BIN" -mcpu=x86-64-v3 -O2 -o "$WORK/fused_v3" tests/math/fused.scaly > "$WORK/build.log" 2>&1 &&
       [ "$("$WORK/fused_v3" 3 2>/dev/null | tr -d '\r')" = fused ] &&
       "$BIN" -mcpu=x86-64-v3 -O2 -o "$WORK/bits_v3" tests/math/bits.scaly > "$WORK/build.log" 2>&1; then V3=1
    else echo "math: x86-64-v3 SKIPPED (this processor has no fused multiply-add)"; fi ;;
  *) echo "math: FAIL — tests/math/fused.scaly does not say how this machine rounds ($(head -1 "$WORK/build.log" | cut -c1-120))"; exit 1 ;;
esac
# relaxed_limit <function>: tan, atan2: the rest of a division is not exact
# without FMA, hypot: the squares' errors (math.scaly)
relaxed_limit() { case "$1" in tan|atan2|hypot) echo 2.0 ;; *) echo 1.0 ;; esac; }

# 2's builds: x86_64 under Rosetta, Haswell and generic
X="$WORK/x86"
cross_builds() {
  local T=x86_64-apple-darwin
  [ "$(uname -s)" = Darwin ] && [ "$(uname -m)" = arm64 ] || { echo "math: x86_64 SKIPPED (not an arm64 Mac)"; return 1; }
  echo 'int main(void){return 42;}' > "$WORK/probe.c"
  clang -arch x86_64 "$WORK/probe.c" -o "$WORK/probe" 2>/dev/null && "$WORK/probe"; [ $? = 42 ] || { echo "math: x86_64 SKIPPED (no Rosetta 2)"; return 1; }
  mkdir -p "$X"
  "$BIN" --target $T -c --no-prelude --no-tests -o "$X/libscaly.o" packages/scaly/$(tools/version.sh scaly)/scaly.scaly > "$X/rt.log" 2>&1 || { verdict 1 "x86_64 runtime"; return 1; }
  for s in fcontext eio ctime panic; do SCALY_ARCH=x86_64 "tools/$s.sh" "$X/$s.o" > /dev/null 2>&1 || { verdict 1 "x86_64 $s.o"; return 1; }; done
  ar rcs "$X/libscaly.a" "$X/libscaly.o" "$X/fcontext.o" "$X/eio.o" "$X/ctime.o" "$X/panic.o"
  for cpu in haswell generic; do
    "$BIN" --target $T -mcpu=$cpu -O2 -c -o "$X/bits_$cpu.o" tests/math/bits.scaly > /dev/null 2>&1 &&
      clang -arch x86_64 "$X/bits_$cpu.o" "$X/libscaly.a" -lm -o "$X/bits_$cpu" 2>/dev/null || { verdict 1 "x86_64 $cpu build"; return 1; }
  done
}
CROSS=0
cross_builds && CROSS=1

# one job, in $WORK/<fn>: `native` checks the function built here and, where
# 2 runs, compares Haswell's bits on the same numbers; `generic` checks the
# generic x86_64 build, `v3` the one for x86-64-v3 on a machine that is not
# fused by itself. Each writes its report to out_<job> and one line per
# verdict ("<rc> <name>") to verdicts_<job>.
one() {
  local fn=$1 job=$2 D="$WORK/$1" lim=0.51
  mkdir -p "$D"
  local out="$D/out_$job" ver="$D/verdicts_$job"
  if [ "$job" = native ]; then
    [ "$FUSED" = apart ] && lim=$(relaxed_limit "$fn")
    MATH_INPUTS="$D/inputs" python3 tests/math/check.py "$fn" 20000 1 "$WORK/bits" $lim > "$out"
    echo "$? $fn" > "$ver"
    [ "$CROSS" = 1 ] || return 0
    "$WORK/bits" "$fn" "$D/inputs" > "$D/here"
    "$X/bits_haswell" "$fn" "$D/inputs" > "$D/haswell"
    if cmp -s "$D/here" "$D/haswell"; then
      echo "$fn: x86_64 haswell the same bits as here" >> "$out"; echo "0 $fn haswell bits" >> "$ver"
    else
      echo "$fn: x86_64 haswell differs from here in $(diff "$D/here" "$D/haswell" | grep -c '^<') results" >> "$out"
      echo "1 $fn haswell bits" >> "$ver"
    fi
  elif [ "$job" = v3 ]; then
    printf '%s (x86-64-v3) ' "$fn" > "$out"
    MATH_INPUTS="$D/inputs_v3" python3 tests/math/check.py "$fn" 20000 1 "$WORK/bits_v3" $lim >> "$out"
    echo "$? $fn x86-64-v3" > "$ver"
  else
    lim=$(relaxed_limit "$fn")
    printf '%s (x86_64 generic, relaxed) ' "$fn" > "$out"
    MATH_INPUTS="$D/inputs3" python3 tests/math/check.py "$fn" 20000 3 "$X/bits_generic" $lim >> "$out"
    echo "$? $fn generic" > "$ver"
  fi
}
export -f one relaxed_limit
export WORK X CROSS FUSED
# the jobs, pow's first: its exact values cost five times any other's
JOBLIST="$WORK/jobs"
for fn in pow $FNS; do
  [ "$fn" = pow ] && [ -s "$JOBLIST" ] && continue
  echo "$fn native" >> "$JOBLIST"
  [ "$CROSS" = 1 ] && echo "$fn generic" >> "$JOBLIST"
  [ "$V3" = 1 ] && echo "$fn v3" >> "$JOBLIST"
done
xargs -P "$JOBS" -L1 bash -c 'one "$1" "$2"' _ < "$JOBLIST"

for fn in $FNS; do
  for job in native v3 generic; do
    [ "$job" = generic ] && [ "$CROSS" = 0 ] && continue
    [ "$job" = v3 ] && [ "$V3" = 0 ] && continue
    cat "$WORK/$fn/out_$job" 2>/dev/null
    if [ -s "$WORK/$fn/verdicts_$job" ]; then
      while read -r rc name; do
        if [ "$rc" = 0 ]; then verdict 0 ""; else verdict 1 "$name"; fi
      done < "$WORK/$fn/verdicts_$job"
    else
      verdict 1 "$fn $job (no verdict)"
    fi
  done
done
echo "math: $pass PASS, $fail FAIL ${failures[*]:-}"
[ $fail -eq 0 ]
