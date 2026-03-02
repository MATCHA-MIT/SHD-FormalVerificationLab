from dataclasses import dataclass
from pathlib import Path
from typing import Annotated
import re
import typer

app = typer.Typer()


@dataclass
class Port:
    name: str
    width_str: str | None = None

    def __str__(self) -> str:
        if self.width_str:
            return f"{self.width_str} {self.name}"
        return self.name


def get_input_ports(verilog: Path) -> tuple[str, list[Port]]:
    pattern = re.compile(rf"module (top|PO_.*?)\((.*?)endmodule", re.DOTALL)
    with open(verilog, "r") as f:
        content = f.read()
    match = pattern.search(content)
    if not match:
        raise ValueError("top module not found")
    module_name = match.group(1)
    ports_str = match.group(2)
    ports: list[Port] = []
    for line in ports_str.splitlines():
        line = line.strip()
        if not line or not line.startswith("input"):
            continue
        line = line[5:]  # remove "input"
        assert line.endswith(";")
        line = line[:-1].strip()
        parts = line.split()
        width_str = None
        if len(parts) == 1:
            (name,) = parts
        else:
            width_str, name = parts
        if name.startswith("\\"):
            name = name[1:]
        ports.append(Port(name=name, width_str=width_str))
    return module_name, ports


def get_input_vals(cex: Path) -> list[dict[str, int]]:
    input_values: list[dict[str, int]] = []
    pattern = re.compile(rf"Input at F\[(\d+)\]: \[(.*)\]")
    with open(cex, "r") as f:
        for line in f:
            match = pattern.search(line)
            if not match:
                continue
            step = int(match.group(1))
            values_str = match.group(2)
            assert step == len(input_values)
            input_values.append({})
            cv = input_values[-1]
            if values_str.strip() == "":  # no inputs
                continue
            for value in values_str.split(", "):
                value = value.strip()
                # format1 : "-name" means name=0
                assert "=" in value
                name, val = value.split("=")
                # name may be format "name[A:B]"
                # reduce to "name"
                array_pattern = re.compile(rf"^(.*?)\[(\d+):(\d+)\]$")
                array_match = array_pattern.match(name)
                low = 0
                if array_match:
                    name = array_match.group(1)
                    low = int(array_match.group(3))

                # treat 'x' as '0'
                val = val.replace("x", "0")
                # treat val as binary
                cv[name] = int(val, 2) << low
    return input_values

def get_input_vals_from_cert(cert: Path, map: Path) -> list[dict[str, int]]:
    input_map = {}
    input_map_rev = {}
    with open(map, "r") as f:
        lines = f.readlines()
        pattern = re.compile(rf"input (\d+) (\d+) (\w+)")
        for line in lines:
            if match := pattern.match(line):
                id = int(match.group(1))
                bit = int(match.group(2))
                name = match.group(3)
                assert id not in input_map
                assert (name, bit) not in input_map_rev
                input_map[id] = (name, bit)
                input_map_rev[(name, bit)] = id
            
    input_vals = []
    with open(cert, "r") as f:
        lines = f.readlines()
        assert len(lines) >= 4
        lines = lines[3:]
        for i in range(len(lines)):
            line = lines[i].strip()
            if line == ".":
                assert i == len(lines) - 1
                break
            assert len(line) == len(input_map)
            inputs = {}
            for id in range(len(line)):
                name, bit = input_map[id]
                val = inputs.setdefault(name, 0)
                if line[id] == '1':
                    val |= (1 << bit)
                inputs[name] = val
            input_vals.append(inputs)
    return input_vals


@app.command()
def main(
    verilog: Path,
    map: Path,
    cex: Path,
    vcd_out: Path,
    certificate: Annotated[
        bool, typer.Option(prompt="Use certificate format?")
    ] = False,
):
    module_name, ports = get_input_ports(verilog)
    if certificate:
        inputs = get_input_vals_from_cert(cex, map)
    else:
        inputs = get_input_vals(cex)

    # ensure consistency
    for cv in inputs:
        for name in cv.keys():
            if name not in [p.name for p in ports]:
                raise ValueError(f"Input {name} not found in verilog ports")

    TIME = 2

    print("`timescale 1ps / 1ps")
    print("module testbench;")
    for port in ports:
        if port.width_str:
            print(f"\treg {port.width_str} \\{port.name} ;")
        else:
            print(f"\treg \\{port.name} ;")
    print("")

    print(
        """\tinitial begin
\t\t#0; $zeroall;
\tend
"""
    )

    print(
        f"""\tinitial begin
\t\tclock = 0;
\t\tforever #{TIME} clock = ~clock;
\tend
"""
    )

    print(
        f"""\treg [31:0] cycle_count;
\tinitial begin
\t\t#{TIME}; cycle_count = 0;"""
    )
    for step in range(len(inputs)):
        print(f"\t\t#{2 * TIME}; cycle_count = {step + 1};")
    print("\tend\n")

    for step, cv in enumerate(inputs):
        print(f"\t// Cycle {step}")
        print("\tinitial begin")
        print(f"\t\t#{TIME};")
        print(f"\t\t#{2 * TIME * step};")
        print(f"\t\t#0;")
        for name, val in cv.items():
            print(f"\t\t\\{name} = 'h{val:x};")
        print("\tend")

    print(f"\t{module_name} top(")
    for i, port in enumerate(ports):
        comma = "," if i < len(ports) - 1 else ""
        print(f"\t\t.\\{port.name} ( \\{port.name} ){comma}")
    print("\t);")

    print(
        f"""
\tinitial begin
\t\t$dumpfile("{vcd_out}");
\t\t$dumpvars(0, testbench);
\t\t#{TIME};
\t\t#{2 * TIME * (len(inputs))} $finish;
\tend
"""
    )

    print("endmodule")


if __name__ == "__main__":
    app()
