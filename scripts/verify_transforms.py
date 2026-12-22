#!/usr/bin/env python3
"""Reference des transformations VBScrypt v1 (validation hors Windows)."""

from pathlib import Path

ROOT = Path(__file__).resolve().parents[1]
DEMO = ROOT / "samples" / "demo.vbs"
OUT = ROOT / "samples" / "demo_obf.vbs"


def is_line_skippable(line: bytes) -> bool:
    i = 0
    while i < len(line) and line[i] in (32, 9):
        i += 1
    rest = line[i:]
    if not rest:
        return True
    if len(rest) >= 3 and rest[:3].lower() == b"rem":
        if len(rest) == 3:
            return True
        if rest[3] in (32, 9):
            return True
    return False


def strip_rem_blank(data: bytes) -> bytes:
    out = bytearray()
    pos = 0
    n = len(data)
    while pos < n:
        end = pos
        while end < n and data[end] not in (10, 13):
            end += 1
        line_end = end
        while end < n and data[end] in (10, 13):
            end += 1
        if not is_line_skippable(data[pos:line_end]):
            out.extend(data[pos:end])
        pos = end
    return bytes(out)


def encode_chr_execute(data: bytes) -> bytes:
    parts = ["Execute "]
    for idx, b in enumerate(data):
        parts.append(f"Chr({b})")
        if idx + 1 < len(data):
            parts.append("&")
    return ("".join(parts) + "\r\n").encode("latin-1")


def main() -> None:
    src = DEMO.read_bytes()
    stripped = strip_rem_blank(src)
    obf = encode_chr_execute(stripped)
    OUT.write_bytes(obf)
    print(f"source={len(src)} stripped={len(stripped)} obfuscated={len(obf)}")
    print(f"wrote {OUT}")


if __name__ == "__main__":
    main()