# Mapped logic and FPGA routing

Use Debian trixie amd64 packages yosys and yosys-abc 0.52-2 and opensta
2.0.17. Install yowasp-nextpnr-ice40==0.11.1.0.post826 with pip.
Run from the repository root in a path without spaces.

```bash
mkdir -p build
curl -fL https://raw.githubusercontent.com/The-OpenROAD-Project/OpenROAD-flow-scripts/master/flow/platforms/nangate45/lib/NangateOpenCellLibrary_typical.lib -o build/typ.lib
bash platform/physical/run.sh build/typ.lib
python3 platform/physical/report.py build/physical | diff -u platform/physical/summary.csv -
```

The script checks the Liberty Git blob ID. If upstream changes, retrieve
[the recorded blob](https://api.github.com/repos/The-OpenROAD-Project/OpenROAD-flow-scripts/git/blobs/90e4afb274cfc6514c587c434c77903d554117d1)
with the raw media type. Set DESIGNS="off on" to rebuild only the matched
pair. Raw netlists, reports, FPGA JSON and ASC stay under the output path.
Archived excerpts include critical endpoints and both path reports. Small
changes to ABC or the router can change the results. No board pinout is
specified. Do not deploy automatically assigned pins to a board.

## Scope

The direct and two configurations both use two interfaces, two sets,
two eight-bit words per line and eight backing words. Two doubles the L1
capacity. The standalone monitor covers four lines and retains all counters.
The off/on pair uses the default adaptive_bridge with two interfaces,
16 backing words, two sets, two words per line and eight-bit data. Both
use the same serialized bridge. ENABLE is the only parameter change.
Disabled logic may still occupy gates. Unobserved statistics can disappear.
Compare within each pair only.

Nangate45 typical 1.10 V 25 °C. Yosys ABC maps combinational cells,
dfflibmap maps registers. OpenSTA uses an ideal 10 ns clock, 1 ns I/O
delays, 0.01 pF output loads, no extracted interconnect or clock tree.
The lowering pass expands zero-valued concatenated assignments for the
older STA parser. Setup and hold use the same corner. Period proxy is
10 ns minus worst setup slack, including I/O budgets. Area-period product
uses that proxy in µm² ns. Dynamic power sums internal and switching
estimates at 100 MHz with global activity 0.1 and duty 0.5, no workload
waveforms. Leakage and dynamic estimates are pre-layout and vectorless.
No ASIC signoff, OpenROAD placement, Design Compiler or silicon measurement.

FPGA uses Yosys synth_ice40 and nextpnr HX8K CT256, seed 1, 25 MHz
constraint. Fmax is the last routed clock estimate. Logic cells include
packing. LUTs and flip-flops come from the synthesized JSON design and
embedded RAM use from nextpnr. Arrays map to registers. This flow has
no board-level I/O constraints, power measurement or board validation.
