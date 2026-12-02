from pathlib import Path
import re

HERE = Path(__file__).resolve().parent
source = (HERE.parent / "rtl" / "spi_test_rom.v").read_text()
entries = re.findall(r"5'd(\d+):\s*word\s*=\s*\{2'd([0-3]),\s*16'h([0-9A-Fa-f]{4})\};", source)
assert [int(addr) for addr, _, _ in entries] == list(range(32))
expected = []
for addr, mode, tx in entries:
    tx = int(tx, 16)
    master_tx, slave_tx = tx & 255, tx >> 8
    master_rx = slave_rx = 0
    for bit in range(7, -1, -1):
        master_rx = (master_rx << 1) | ((slave_tx >> bit) & 1)
        slave_rx = (slave_rx << 1) | ((master_tx >> bit) & 1)
    packed_rx = (slave_rx << 8) | master_rx
    expected.append(f"{packed_rx:04X}")
    print(f"{int(addr):02}: mode={mode} TX={tx:04X} expected RX={packed_rx:04X}")
(HERE / "expected.hex").write_text("\n".join(expected) + "\n", encoding="ascii")
