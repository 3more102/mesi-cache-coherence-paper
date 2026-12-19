"""Run the paced MESI experiment and check all timestamps against a queue model.

Requires Python 3.10+, Icarus Verilog 12.0 and vvp. No third-party Python packages.
Default validates all 60 conditions against the checked-in CSV; --write creates
new candidate output at an explicit path, never silently overwriting references.
"""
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


def run_case(work, ports, bus, gap, mode):
    sim = work / "paced.vvp"
    overrides = {"PORTS": ports, "BUS_CYCLES": bus, "GAP": gap, "MODE": mode}
    subprocess.run(
        [os.environ.get("IVERILOG", "iverilog"), "-g2012", "-s", "tb_paced",
         *[f"-Ptb_paced.{k}={v}" for k, v in overrides.items()], "-o", str(sim),
         str(ROOT / "rtl/mesi_multi.sv"), str(HERE / "tb_paced.sv")], check=True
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
        release = k * gap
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
            busy, own, inv, copies, wb, delays[60], delays[-1]]


def check_saturated_overlap(by_config):
    """Cross-check the gap-zero rows with the paper's original benchmark."""
    with (ROOT / "results/pure_false_sharing.csv").open(encoding="utf-8") as stream:
        baseline = list(csv.DictReader(stream))
    require(len(baseline) == 12, "unexpected original saturation matrix")
    keys = ("window_cycles", "ownership", "invalidation_events", "invalidated_copies",
            "writebacks", "busy_cycles")
    for row in baseline:
        port, bus, mode = (int(row[key]) for key in ("ports", "bus_cycles", "mode"))
        paced = dict(zip(FIELDS, by_config[(port, bus, 0, mode)]))
        require(all(paced[key] == int(row[key]) for key in keys),
                f"original saturation overlap mismatch: {(port, bus, mode)}")
        # The old offer-to-accept wait excludes blocking at the source, just
        # like the new arbiter_wait_cycles. Check their agreement separately.
        require(paced["arbiter_wait_cycles"] == int(row["total_wait"]),
                f"original wait metric mismatch: {(port, bus, mode)}")


def main():
    cli = argparse.ArgumentParser(description=__doc__)
    cli.add_argument("--write", type=Path, help="write a new CSV (must not exist)")
    args = cli.parse_args()
    measured = io.StringIO(newline="")
    writer = csv.writer(measured, lineterminator="\n")
    writer.writerow(FIELDS)
    by_config = {}
    with tempfile.TemporaryDirectory() as tmp:
        for config in itertools.product((2, 4), (1, 3, 6), (0, 1, 2, 4, 8), (0, 1)):
            by_config[config] = run_case(Path(tmp), *config)
            writer.writerow(by_config[config])
    check_saturated_overlap(by_config)
    data = measured.getvalue()
    if args.write is not None:
        with args.write.open("x", encoding="utf-8", newline="") as stream:
            stream.write(data)
    else:
        require(REFERENCE.read_text(encoding="utf-8") == data,
                "results differ from the checked-in paced trace summary")
    print("PASS 60 conditions, 3,840 timed stores, 600 cross-port reads, 12 matched original rows")


if __name__ == "__main__":
    main()
