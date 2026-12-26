#!/usr/bin/env python3
"""Checks that every piece of Haskell in the whitepaper is really in the model.

Each block must appear, letter for letter, in Spec.hs or Rules.hs. A blank line
followed by "-- ..." in a block means that something was left out there.
"""
import re
import sys
from pathlib import Path

root = Path(__file__).resolve().parent.parent
sources = [(root / "model" / name).read_text() for name in ("Spec.hs", "Rules.hs")]
paper = (root / "WHITEPAPER.md").read_text()

pieces = [
    piece.strip("\n")
    for block in re.findall(r"^```haskell\n(.*?)^```$", paper, re.M | re.S)
    for piece in re.split(r"\n\n-- \.\.\.\n\n", block)
]
wrong = [p for p in pieces if not any("\n" + p + "\n" in s for s in sources)]
for piece in wrong:
    print("The whitepaper and the model differ here:\n\n" + piece + "\n", file=sys.stderr)
if wrong or len(pieces) < 10:
    sys.exit(f"{len(wrong)} of {len(pieces)} pieces of Haskell in the whitepaper are not in the model.")
print(f"All {len(pieces)} pieces of Haskell in the whitepaper match the model.")
