#!/usr/bin/env python3
"""Build the standalone executor distribution from the canonical source."""

from pathlib import Path


ROOT = Path(__file__).resolve().parents[1]
SOURCE = ROOT / "src" / "init.lua"
DIST = ROOT / "dist" / "iosx.lua"


def main() -> None:
    source = SOURCE.read_text(encoding="utf-8")
    if not source.rstrip().endswith("return iOS"):
        raise SystemExit("source must return the public iOS table")
    DIST.write_text(source, encoding="utf-8", newline="\n")
    print(f"built {DIST.relative_to(ROOT)} ({len(source.encode('utf-8'))} bytes)")


if __name__ == "__main__":
    main()
