#!/usr/bin/env python3
"""Add index metadata to installed manuals, retaining their complete contents."""
import gzip
import json
from pathlib import Path
import re
import sys


def man_page(data, name, description):
    if re.search(rb'^\.SH\s+"?NAME"?\s*$', data, re.MULTILINE):
        raise ValueError(f"{name}: upstream now has NAME metadata; remove this repair")
    title = re.search(rb"^\.TH[^\n]*\n", data, re.MULTILINE)
    if title is None:
        raise ValueError(f"{name}: missing man page title")
    section = f".SH NAME\n{name} \\- {description}\n".encode()
    return data[:title.end()] + section + data[title.end():]


def info_file(data):
    if b"START-INFO-DIR-ENTRY" in data:
        raise ValueError("upstream now has Info directory metadata; remove this repair")
    metadata = (
        b"INFO-DIR-SECTION Software development\n"
        b"START-INFO-DIR-ENTRY\n"
        b"* Gawk Notes: (gawknotes).       GNU Awk maintainer notes.\n"
        b"END-INFO-DIR-ENTRY\n\n"
    )
    first_node = data.index(b"\x1f\nFile:")
    tag_table = data.index(b"\x1f\nTag Table:\n")
    # Info tag offsets count bytes, including the inserted directory metadata.
    tags, count = re.subn(
        rb"^((?:Node|Ref): [^\n]+\x7f)([0-9]+)$",
        lambda match: match[1] + str(int(match[2]) + len(metadata)).encode(),
        data[tag_table:], flags=re.MULTILINE,
    )
    if count == 0:
        raise ValueError("missing Info node offsets")
    return data[:first_node] + metadata + data[first_node:tag_table] + tags


def main():
    mode, source, destination, *arguments = sys.argv[1:]
    source, destination = Path(source), Path(destination)
    if mode == "man":
        for relative, (name, description) in json.loads(Path(arguments[0]).read_text()).items():
            original = gzip.decompress((source / relative).read_bytes())
            target = destination / relative
            target.parent.mkdir(parents=True, exist_ok=True)
            target.write_bytes(gzip.compress(man_page(original, name, description), mtime=0))
    elif mode == "info":
        target = destination / "share/info/gawknotes.info"
        target.parent.mkdir(parents=True, exist_ok=True)
        target.write_bytes(info_file((source / "share/info/gawknotes.info").read_bytes()))
    else:
        raise ValueError(f"unknown mode: {mode}")


if __name__ == "__main__":
    main()
