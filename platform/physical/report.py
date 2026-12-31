"""Summarize final mapped statistics and routed clock estimates."""
import csv
from pathlib import Path
import re
import sys

writer = csv.writer(sys.stdout, lineterminator="\n")
writer.writerow("design cells dff um2 setup_ns hold_ns period_proxy_ns area_period dynamic_uW leakage_uW lut4 ice_ff logic_cells bram fmax_MHz".split())
for name in ("direct","two","monitor","off","on"):
    root=Path(sys.argv[1])/name
    area,sta,ice,route=[(root/(x+".log")).read_text() for x in ("area","timing","ice","route")]
    if "Error:" in sta or "Program finished normally" not in route:
        raise RuntimeError(name)
    def last(text,pattern):
        return re.findall(pattern,text,re.M)[-1]
    cells=last(area,r"Number of cells:\s+(\d+)")
    dff=last(area,r"^ +DFF_X1 +(\d+)")
    um=float(last(area,r"Chip area for module .*: ([\d.]+)"))
    setup,hold=map(float,re.findall(r"([-\d.]+) +slack \(",sta))
    internal,switch,leak,total=map(float,last(sta,r"^Total +(\S+) +(\S+) +(\S+) +(\S+)"))
    if abs((internal+switch+leak)/total-1)>1e-5:
        raise RuntimeError("power sum")
    lut=last(ice,r"^ +SB_LUT4 +(\d+)")
    ff=sum(map(int,re.findall(r"^ +SB_DFF\w* +(\d+)",ice,re.M)))
    lc=last(route,r"ICESTORM_LC:\s+(\d+)/")
    ram=last(route,r"ICESTORM_RAM:\s+(\d+)/")
    fmax=last(route,r"Max frequency for clock .*: ([\d.]+) MHz")
    writer.writerow([name,cells,dff,um,setup,hold,round(10-setup,4),round(um*(10-setup),3),
                     round(1e6*(internal+switch),4),round(1e6*leak,4),lut,ff,lc,ram,fmax])
