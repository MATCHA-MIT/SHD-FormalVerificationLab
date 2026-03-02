import sys
import subprocess
import click
from pathlib import Path
from .id2name import load_id2name, transform


@click.command()
@click.argument("filename", nargs=-1, type=click.Path(exists=True, dir_okay=False))
@click.option("--top-module", type=str)
@click.option(
    "-I", "--include", multiple=True, type=str, help="Include directories for Verilog files"
)
@click.option(
    "--dst",
    type=click.Path(exists=False, dir_okay=True),
    help="Path to store output files (default: same directory as the first input file)",
)
@click.option(
    "--vmap", type=bool, default=False, is_flag=True, help="Generate vmap file"
)
@click.option(
    "--no-clean",
    type=bool,
    default=False,
    is_flag=True,
    help="Do not clean up temporary files (debug purpose)",
)
@click.option(
    "--aag",
    type=bool,
    default=False,
    is_flag=True,
    help="Generate AAG file instead of AIG",
)
@click.option(
    "--dot",
    type=bool,
    default=False,
    is_flag=True,
    help="Generate DOT file from AIG",
)
@click.option(
    "--dump",
    type=bool,
    default=False,
    is_flag=True,
    help="Dump modified verilog file",
)
def main(
    filename: list[str],
    top_module: str | None = None,
    include: tuple[str, ...] = (),
    dst: Path | None = None,
    vmap: bool = False,
    no_clean: bool = False,
    aag: bool = False,
    dot: bool = False,
    dump: bool = False,
):
    if len(filename) > 1 and top_module is None:
        print(
            "Error: Multiple files provided, but no top module specified. "
            "Please specify a top module."
        )
        sys.exit(1)

    main_file = Path(filename[0])
    dest_dir = Path(dst) if dst else main_file.parent
    prefix = dest_dir / (top_module if top_module else main_file.stem)

    temp_yosys_file = prefix.with_suffix(".tmp.ys")
    aag_file = prefix.with_suffix(".aag")
    aig_file = prefix.with_suffix(".aig")
    map_file = prefix.with_suffix(".map")
    dot_file = prefix.with_suffix(".dot")
    aiger_file = aag_file if aag else aig_file
    dump_file = prefix.with_suffix(".dump.v")

    yosys_run_args = ["yosys", "-s", temp_yosys_file]

    ys: list[str] = []  # yosys script

    ys.append(f"read_verilog -sv -formal {' '.join(f'-I {inc}' for inc in include)} {' '.join(filename)}")
    ys.append(f"prep -top {top_module}" if top_module else "prep -auto-top")
    ys.append("async2sync")
    ys.append("opt;")

    if dump:
        ys.append(f"write_verilog -sv -noattr {dump_file}")

    ys.append("flatten")
    ys.extend(
        [
            "opt",
            "memory -nordff",
            "setundef -undriven -init -zero",
            "delete -output",
            "techmap",
            "dffunmap",
            "abc -fast -g AND",
            "opt",
        ]
    )

    map_option = "-vmap" if vmap else "-map"
    if aag:
        ys.append(f"write_aiger -ascii -zinit {map_option} {map_file} {aag_file}")
    else:
        ys.append(f"write_aiger -zinit {map_option} {map_file} {aig_file}")

    with open(temp_yosys_file, "w") as temp_yosys_file_handle:
        temp_yosys_file_handle.write("\n".join(ys))

    try:
        subprocess.run(yosys_run_args, check=True)
        if dot:
            # aigtodot filename.aag
            aig2dot_result = subprocess.run(
                ["aigtodot", aiger_file],
                check=True,
                capture_output=True,
                text=True,
            )
            # transform the output by id2name.py
            id2name = load_id2name(map_file, aiger_file)
            graph = transform(id2name, aig2dot_result.stdout)
            with open(dot_file, "w") as dot_file:
                dot_file.write(graph)

    except Exception as e:
        print(f"Error running: {e}")
        raise
    finally:
        if no_clean:
            return
        # Clean up temporary files
        subprocess.run(
            [
                "rm",
                temp_yosys_file,
            ]
        )


if __name__ == "__main__":
    main()
