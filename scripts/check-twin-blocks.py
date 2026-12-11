#!/usr/bin/env python3
"""Fails if a resource's "default" and "image_managed_externally" blocks differ beyond count and lifecycle ignore_changes."""
import re, sys, pathlib

root = pathlib.Path(__file__).resolve().parent.parent / "azure"
failed = False
for main in sorted(root.glob("*/main.tf")):
    text = main.read_text()
    for rtype in set(re.findall(r'resource "([a-z_]+)" "image_managed_externally"', text)):
        blocks = {}
        for name in ("default", "image_managed_externally"):
            start = text.index(f'resource "{rtype}" "{name}" {{')
            body = text[start:text.index("\n}\n", start)]
            body = body.split("\n", 1)[1]
            body = "\n".join(l for l in body.splitlines() if not re.match(r"\s*(count|ignore_changes)\s*=", l))
            blocks[name] = re.sub(r"\n\s*\n", "\n", body)
        if blocks["default"] != blocks["image_managed_externally"]:
            print(f"{main.parent.name}: {rtype} blocks differ; keep default and image_managed_externally in sync")
            failed = True
        else:
            print(f"{main.parent.name}: {rtype} twin blocks in sync")
sys.exit(1 if failed else 0)
