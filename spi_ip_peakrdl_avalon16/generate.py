"""Generate the SPI register block from spi_regs.rdl."""
from pathlib import Path
import re
import subprocess
import sys


def format_generated(path: Path) -> None:
    """Apply the project's whitespace rules to PeakRDL output."""
    source = path.read_text()
    if path.name == "spi_regs.sv":
        # Rename the generated module ports while preserving the HWIF types.
        ports = {
            "clk": "i_clk",
            "arst": "i_rst",
            "avalon": "io_avalon",
            "hwif_in": "i_hwif",
            "hwif_out": "o_hwif",
        }
        source = re.sub(
            r"\b(clk|arst|avalon|hwif_in|hwif_out)\b",
            lambda match: ports[match[0]],
            source,
        )
        source = source.replace("input wire ", "input logic ")

    lines = []
    for line in source.splitlines():
        indent = len(line) - len(line.lstrip(" "))
        code, separator, comment = line[indent:].partition("//")
        if code:
            code = re.sub(r"\b(if|for|assert)\s*\(", r"\1( ", code)
            code = re.sub(r"@\(\s*", "@( ", code)
            code = re.sub(r"(?<=\S)\)(?= +begin|$)", " )", code)
            code = re.sub(r"(?<=\w)([=<>])(?=\w)", r" \1 ", code)
            code = re.sub(r"(?<=\w)\*(?=\w)", " * ", code)
            if code.rstrip() == ");":
                indent = 0
            elif code.startswith(("input ", "output ", "avalon_mm_intf.agent ")):
                indent = 4
        if separator:
            comment = " " + comment.lstrip()
        lines.append((" " * (indent // 2) + code + separator + comment).rstrip())

    path.write_text("\n".join(lines) + "\n")


project = Path(__file__).resolve().parent
subprocess.run(
    [
        sys.executable, "-m", "peakrdl", "regblock", "spi_regs.rdl",
        "-o", ".", "--cpuif", "avalon-mm", "--addr-width", "18",
        "--default-reset", "arst", "--hwif-report", "--err-if-bad-addr",
        "--err-if-bad-rw",
    ],
    cwd=project,
    check=True,
)

for name in ("spi_regs_pkg.sv", "spi_regs.sv"):
    format_generated(project / name)

subprocess.run(
    [
        sys.executable, "-m", "peakrdl", "html", "spi_regs.rdl",
        "-o", "html", "--title", "SPI Master–Slave",
    ],
    cwd=project,
    check=True,
)
