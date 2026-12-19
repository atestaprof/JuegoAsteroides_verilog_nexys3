#!/usr/bin/env python3
"""Convierte archivos Altera .mif (Memory Initialization File) a formato .mem
binario compatible con $readmemb en Verilog / Xilinx ISE XST.
"""

import argparse
import os
import re
import sys


def parse_radix(value: str) -> int:
    mapping = {
        "BIN": 2,
        "DEC": 10,
        "HEX": 16,
        "OCT": 8,
    }
    key = value.strip().upper()
    if key not in mapping:
        raise ValueError(f"Radix no soportado: {value}")
    return mapping[key]


def strip_comments(text: str) -> str:
    text = re.sub(r"%.*?%", "", text, flags=re.DOTALL)
    text = re.sub(r"--[^\n]*", "", text)
    return text


def mif_to_mem(mif_path: str, mem_path: str) -> tuple[int, int]:
    with open(mif_path, "r", encoding="utf-8") as f:
        raw = strip_comments(f.read())

    depth_m = re.search(r"\bDEPTH\s*=\s*(\d+)\s*;", raw, re.IGNORECASE)
    width_m = re.search(r"\bWIDTH\s*=\s*(\d+)\s*;", raw, re.IGNORECASE)
    addr_r_m = re.search(r"\bADDRESS_RADIX\s*=\s*(\w+)\s*;", raw, re.IGNORECASE)
    data_r_m = re.search(r"\bDATA_RADIX\s*=\s*(\w+)\s*;", raw, re.IGNORECASE)

    if not depth_m or not width_m:
        raise ValueError(f"Faltan DEPTH o WIDTH en {mif_path}")

    depth = int(depth_m.group(1))
    width = int(width_m.group(1))
    addr_radix = parse_radix(addr_r_m.group(1)) if addr_r_m else 16
    data_radix = parse_radix(data_r_m.group(1)) if data_r_m else 16

    content_m = re.search(r"\bCONTENT\s+BEGIN\b(.*?)\bEND\s*;", raw, re.IGNORECASE | re.DOTALL)
    if not content_m:
        raise ValueError(f"No se encontró bloque CONTENT BEGIN ... END; en {mif_path}")

    mem = ["0" * width] * depth
    body = content_m.group(1)

    for stmt in body.split(";"):
        stmt = stmt.strip()
        if not stmt:
            continue
        if ":" not in stmt:
            raise ValueError(f"Sentencia inválida en {mif_path}: {stmt!r}")

        lhs, rhs = stmt.split(":", 1)
        lhs = lhs.strip()
        values = rhs.strip().split()
        if not values:
            continue

        range_m = re.match(r"^\[\s*([0-9A-Fa-f]+)\s*\.\.\s*([0-9A-Fa-f]+)\s*\]$", lhs)
        if range_m:
            start = int(range_m.group(1), addr_radix)
            end = int(range_m.group(2), addr_radix)
            val_int = int(values[0], data_radix)
            val_bin = format(val_int, f"0{width}b")[-width:]
            for addr in range(start, end + 1):
                if 0 <= addr < depth:
                    mem[addr] = val_bin
        else:
            addr = int(lhs, addr_radix)
            for offset, tok in enumerate(values):
                target = addr + offset
                if target >= depth:
                    raise IndexError(f"Dirección {target} fuera de rango (depth={depth}) en {mif_path}")
                val_int = int(tok, data_radix)
                mem[target] = format(val_int, f"0{width}b")[-width:]

    os.makedirs(os.path.dirname(mem_path) or ".", exist_ok=True)
    with open(mem_path, "w", encoding="utf-8") as f:
        for word in mem:
            f.write(word + "\n")

    return depth, width


def validate_mem(mem_path: str, expected_depth: int, expected_width: int) -> None:
    pattern = re.compile(rf"^[01]{{{expected_width}}}$")
    with open(mem_path, "r", encoding="utf-8") as f:
        lines = [line.rstrip("\r\n") for line in f]
    if len(lines) != expected_depth:
        raise AssertionError(f"{mem_path}: se esperaban {expected_depth} líneas, hay {len(lines)}")
    for idx, line in enumerate(lines):
        if not pattern.match(line):
            raise AssertionError(f"{mem_path}:{idx+1}: formato inválido {line!r}")


def main() -> int:
    parser = argparse.ArgumentParser(description="Convierte archivos .mif a .mem para $readmemb")
    parser.add_argument(
        "--pairs",
        nargs="*",
        default=["astback.mif:mem/astback.mem", "gameover.mif:mem/gameover.mem"],
        help="Pares origen.mif:destino.mem",
    )
    args = parser.parse_args()

    for pair in args.pairs:
        src, dst = pair.split(":", 1)
        depth, width = mif_to_mem(src, dst)
        validate_mem(dst, depth, width)
        print(f"OK: {src} -> {dst} ({depth} líneas x {width} bits)")
    return 0


if __name__ == "__main__":
    sys.exit(main())
