#!/usr/bin/env bash
# Self-checking matrix. Compare stdout with verify.txt.
set -euo pipefail
cd "$(dirname "$0")"
. ./sources.sh
tmp=$(mktemp -d)
trap 'rm -rf "$tmp"' EXIT
n=0
queue() {
    local x args=""
    for x in "$@"; do args+=" -Ptb_arch.$x"; done
    n=$((n+1))
    printf '%04d%s\n' "$n" "$args" >> "$tmp/jobs"
}
for seed in 1 2 3; do
    for gaps in 0 1; do
        # Tiny caches force evictions, conflicts and home races.
        queue ARCH=2 P=2 BANKS=1 SETS=1 L=1 A=3 D=8 WL=9 N=600 SEED=$seed GAPS=$gaps
        queue ARCH=2 P=2 BANKS=2 SETS=2 L=2 A=5 HOP=3 M=4 WL=9 N=600 SEED=$seed GAPS=$gaps
        queue ARCH=2 P=4 BANKS=1 SETS=2 L=2 A=5 WL=9 N=400 SEED=$seed GAPS=$gaps PROTO=0
        queue ARCH=2 P=4 BANKS=4 SETS=4 L=4 A=6 HOP=2 M=1 WL=9 N=400 SEED=$seed GAPS=$gaps
        queue ARCH=2 P=8 BANKS=4 SETS=4 L=2 A=6 GRAIN=4 M=2 WL=9 N=200 SEED=$seed GAPS=$gaps
        queue ARCH=2 P=8 BANKS=2 SETS=2 L=2 A=6 WL=9 N=200 SEED=$seed GAPS=$gaps PROTO=0 GRAIN=2
        queue ARCH=2 P=16 BANKS=8 SETS=8 L=4 A=7 HOP=2 WL=9 N=100 SEED=$seed GAPS=$gaps
        queue ARCH=2 P=32 BANKS=8 SETS=8 L=4 A=7 GRAIN=8 M=1 WL=9 N=60 SEED=$seed GAPS=$gaps
        queue ARCH=2 P=4 BANKS=2 SETS=2 L=2 A=5 HOLD=9 WL=9 N=400 SEED=$seed GAPS=$gaps
        queue ARCH=2 P=8 BANKS=4 SETS=2 L=4 A=6 HOLD=20 GAP=5 HOP=2 WL=9 N=200 SEED=$seed GAPS=$gaps
        for ride in 1 2 3; do
            queue ARCH=2 P=4 BANKS=2 SETS=2 L=2 A=5 WL=9 N=400 SEED=$seed GAPS=$gaps RIDE=$ride
        done
        queue ARCH=2 P=8 BANKS=2 SETS=2 L=4 A=5 HOP=2 M=2 GRAIN=2 HOLD=12 GAP=2 WL=9 N=200 SEED=$seed GAPS=$gaps RIDE=3
        queue ARCH=2 P=8 BANKS=1 SETS=1 L=4 A=4 WL=9 N=200 SEED=$seed GAPS=$gaps RIDE=3 PROTO=0
        queue ARCH=2 P=8 BANKS=4 SETS=4 L=2 A=6 ORDERED=1 WL=9 N=200 SEED=$seed GAPS=$gaps RIDE=3
        queue ARCH=2 P=4 BANKS=2 SETS=2 L=2 A=5 ORDERED=1 HOP=3 WL=9 N=300 SEED=$seed GAPS=$gaps
        queue ARCH=2 P=32 BANKS=8 SETS=4 L=4 A=7 WL=9 N=60 SEED=$seed GAPS=$gaps RIDE=3
        queue ARCH=1 P=2 SETS=1 L=1 A=3 D=8 WL=9 N=600 SEED=$seed GAPS=$gaps
        queue ARCH=1 P=4 SETS=2 L=2 A=5 M=3 WL=9 N=400 SEED=$seed GAPS=$gaps
        queue ARCH=1 P=8 SETS=4 L=4 A=6 BUS=1 WL=9 N=200 SEED=$seed GAPS=$gaps PROTO=0
        queue ARCH=1 P=32 SETS=4 L=4 A=7 WL=9 N=60 SEED=$seed GAPS=$gaps
    done
done
# Every measured workload once per architecture with invariants enabled.
for wl in 0 1 2 3 4 5 6 7 8 10 11 12 13 14 15; do
    for arch in 0 1 2; do queue ARCH=$arch P=8 BANKS=4 SETS=16 A=9 WL=$wl N=150; done
    queue ARCH=2 P=8 BANKS=4 SETS=16 A=9 WL=$wl N=150 RIDE=3
    queue ARCH=2 P=8 BANKS=4 SETS=16 A=9 WL=$wl N=150 HOLD=32 GAP=2 RIDE=3
done
export SOURCES tmp
job() {
    read -r id args <<< "$1"
    iverilog -g2012 -s tb_arch $args -o "$tmp/$id.vvp" $SOURCES
    vvp -n "$tmp/$id.vvp" | sed '/\$finish called/d' > "$tmp/$id.out"
    rm "$tmp/$id.vvp"
}
export -f job
xargs -a "$tmp/jobs" -d '\n' -P "${JOBS:-$(nproc)}" -I{} bash -c 'set -euo pipefail; job "$1"' _ {}
cat "$tmp"/*.out
test "$(cat "$tmp"/*.out | grep -c '^PASS ')" = "$n"
awk '{for(i=2;i<=NF;i++){split($i,a,"=");if(a[1]~/^(ops|checks|stale|vbprobe|lostupg|refetch|fwd|parallel|rides)$/)s[a[1]]+=a[2]}}
END{printf "TOTAL ops=%d checks=%d stale=%d vbprobe=%d lostupg=%d refetch=%d fwd=%d parallel=%d rides=%d\n",s["ops"],s["checks"],s["stale"],s["vbprobe"],s["lostupg"],s["refetch"],s["fwd"],s["parallel"],s["rides"]}' "$tmp"/*.out
echo "PASS $n runs"
