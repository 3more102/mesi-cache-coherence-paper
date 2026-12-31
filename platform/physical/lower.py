"""OpenSTA 2.0.17 cannot parse concatenation on the left of an assign."""
import re
import sys

for line in sys.stdin:
    m = re.fullmatch(r"  assign \{ (.+) \} = (\d+)'h0+;\n",line)
    if not m:
        print(line,end="")
        continue
    width = 0
    for part in m[1].split(", "):
        bits = re.search(r"\[(\d+)(?::(\d+))?\]$",part)
        size = 1 if not bits or not bits[2] else 1+abs(int(bits[1])-int(bits[2]))
        width += size
        print(f"  assign {part} = {size}'h0;")
    if width != int(m[2]):
        raise ValueError(line)
