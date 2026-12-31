"""Compare uniform and alternating-gap releases at identical trace-mean rates."""
import argparse
import csv
import io
import itertools
import os
from pathlib import Path
import subprocess
import tempfile

HERE = Path(__file__).resolve().parent
ROOT = HERE.parent
REFERENCE = HERE / "paced_writes.csv"
FIELDS = ("ports bus_cycles layout gap requests window_cycles source_queue_cycles "
          "arbiter_wait_cycles service_cycles busy_cycles ownership invalidation_events "
          "invalidated_copies writebacks p95_release_to_response max_release_to_response").split()


def require(ok, message):
    if not ok:
        raise ValueError(message)


def run_case(work, ports, bus, gap, mode, paired):
    sim = work / "paced.vvp"
    overrides = {"PORTS": ports, "BUS_CYCLES": bus, "GAP": gap, "MODE": mode, "PAIR_JITTER": paired}
    subprocess.run(
        [os.environ.get("IVERILOG", "iverilog"), "-g2012", "-s", "tb_paced",
         *[f"-Ptb_paced.{k}={v}" for k, v in overrides.items()], "-o", str(sim),
         str(ROOT / "rtl/mesi_multi.sv"), str(HERE / "tb_paced_jitter.sv")], check=True
    )
    result = subprocess.check_output([os.environ.get("VVP", "vvp"), str(sim)], text=True)
    lines = result.splitlines()
    rows = [tuple(map(int, line.split(",")[1:])) for line in lines if line.startswith("ROW,")]
    counts = [tuple(map(int, line.split(",")[1:])) for line in lines if line.startswith("COUNTERS,")]
    require(len(rows) == 64 and len(counts) == 1
            and lines.count(f"PASS 64 stores and {ports * ports} cross-port reads") == 1,
            f"incomplete trace: {overrides}")

    # Independent fixed-service queue model. A port is blocking, so an
    # eligible operation may not appear at the arbiter until its last response.
    # Under this deterministic round-robin stimulus, operation order is fixed.
    service = bus if mode else 0
    available = [0] * ports
    busy_until = 0
    for k, row in enumerate(rows):
        port = (k + 1) % ports
        release = k * gap + (gap - 1 if paired and 0 < k < 63 and k % 2 else 0)
        offer = max(release, available[port])
        accept = max(offer, busy_until)
        response = accept + service
        require(row == (k, port, release, offer, accept, response),
                f"timestamp mismatch: {overrides}, operation {k}: {row}")
        available[port] = busy_until = response + 1

    busy, own, inv, copies, wb = counts[0]
    require(counts[0] == (64 * service, 64 * mode, 64 * mode, (64 + ports - 2) * mode, 0),
            f"bus counter mismatch: {overrides}: {counts[0]}")
    delays = sorted(response - release for _, _, release, _, _, response in rows)
    return [ports, bus, "same-line" if mode else "separate-lines", gap, 64,
            rows[-1][-1] + 1, sum(offer - release for _, _, release, offer, _, _ in rows),
            sum(accept - offer for _, _, _, offer, accept, _ in rows),
            sum(response - accept for _, _, _, _, accept, response in rows),
            busy, own, inv, copies, wb, delays[60], delays[-1], paired, rows[-1][2] - rows[0][2]]


def main():
    cli = argparse.ArgumentParser(description=__doc__)
    cli.add_argument("--write", type=Path, help="write a new file; will not overwrite")
    args = cli.parse_args()
    measured=io.StringIO(newline="")
    writer=csv.writer(measured,lineterminator="\n")
    writer.writerow(FIELDS+["paired_arrivals","release_span_cycles"])
    with tempfile.TemporaryDirectory() as tmp:
        for ports,bus,multiple,mode,paired in itertools.product((2,4),(1,3,6),(1,2),(0,1),(0,1)):
            gap=bus+multiple
            case=run_case(Path(tmp),ports,bus,gap,mode,paired)
            require(case[-1]==63*gap,"arrival-span mismatch")
            writer.writerow(case)
    if args.write is not None:
        with args.write.open("x", encoding="utf-8",newline="") as stream:
            stream.write(measured.getvalue())
    else:
        require((HERE/"jittered_writes.csv").read_text(encoding="utf-8")==measured.getvalue(),"new CSV mismatch")
    print("PASS 48 paired-arrival conditions, 3,072 checked stores and 480 cross-port reads")


if __name__=="__main__":
    main()
