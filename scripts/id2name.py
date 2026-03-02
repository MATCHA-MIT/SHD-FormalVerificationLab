from collections.abc import Mapping
from dataclasses import dataclass
import re
from pathlib import Path


@dataclass
class VarInfo:
    var_type: str
    inside_id: int
    name: str
    index: int | None = None

    def __lt__(self, other: "VarInfo") -> bool:
        return (
            self.name < other.name
            if len(self.name) == len(other.name)
            else len(self.name) < len(other.name)
        )

    def __repr__(self) -> str:
        return f"{self.name}" if self.index is None else f"{self.name}[{self.index}]"


def load_num_input_latch(aig_file: Path) -> tuple[int, int]:
    with open(aig_file, "rb") as f:
        content = f.readline()
        num_input, num_latch = map(int, content.split()[2:4])
    return num_input, num_latch


def load_id2name(map_file: Path, aig_file: Path) -> Mapping[int, VarInfo]:
    num_input, num_latch = load_num_input_latch(aig_file)

    def get_node_id(node_type: str, node_id: int) -> int:
        if node_type == "input":
            return 1 + node_id
        elif node_type == "latch" or node_type == "invlatch":
            return 1 + num_input + node_id
        elif node_type == "wire":
            return 1 + num_input + num_latch + node_id
        else:
            return -node_id

    mfile = open(map_file, "r")
    id2name: Mapping[int, VarInfo] = {}
    for line in mfile.readlines():
        node_type, node_id, index, name = line.strip().split(" ")
        node_id = int(node_id)
        index = int(index)
        id = get_node_id(node_type, node_id)
        var = VarInfo(node_type, node_id, name, index)
        if id not in id2name or id2name[id] > var:
            id2name[id] = var
    mfile.close()

    name_cnt: Mapping[str, int] = {}
    for var in id2name.values():
        if var.name not in name_cnt:
            name_cnt[var.name] = 1
        else:
            name_cnt[var.name] += 1
    for var in id2name.values():
        if name_cnt[var.name] <= 1:
            # print("clearing index for", var.name)
            var.index = None

    return id2name


def transform(id2name: Mapping[int, VarInfo], content: str):
    pattern = re.compile(r'"(\d+)"')

    def replacer(match: re.Match[str]):
        num = int(match.group(1))
        num //= 2
        return f'"{id2name[num] if num in id2name else str(num)}"'

    return pattern.sub(replacer, content)
