#!/usr/bin/env python3
"""Exercise metadata repairs, including Info byte offsets and upstream fixes."""
import importlib.util
from pathlib import Path
import re
import sys
import unittest

sys.dont_write_bytecode = True

spec = importlib.util.spec_from_file_location(
    "documentation_index", Path(__file__).with_name("fix-documentation-index.py")
)
repair = importlib.util.module_from_spec(spec)
spec.loader.exec_module(repair)


class DocumentationIndexTests(unittest.TestCase):
    def test_man_content_is_preserved(self):
        source = b'.TH "EXAMPLE" "1"\n.SH GUIDE\nFull documentation.\n'
        result = repair.man_page(source, "example", "example guide")
        section = b".SH NAME\nexample \\- example guide\n"
        self.assertEqual(result.replace(section, b"", 1), source)
        self.assertIn(b'.TH "EXAMPLE" "1"\n' + section, result)

    def test_rejects_upstream_man_metadata(self):
        for heading in (b".SH NAME\n", b'.SH "NAME"\n'):
            with self.subTest(heading=heading), self.assertRaises(ValueError):
                repair.man_page(b'.TH "EXAMPLE" "1"\n' + heading, "example", "guide")

    def test_rejects_missing_man_title(self):
        with self.assertRaises(ValueError):
            repair.man_page(b"Broken manual", "example", "guide")

    def test_info_offsets_count_bytes_and_preserve_nodes(self):
        header = "Info fixture with UTF-8: 中文\n\n".encode()
        top = b"\x1f\nFile: fixture.info,  Node: Top\n\nComplete manual.\n"
        next_node = b"\x1f\nFile: fixture.info,  Node: Second\n\nSecond node.\n"
        offsets = {b"Top": len(header), b"Second": len(header + top)}
        table = b"\x1f\nTag Table:\n" + b"".join(
            b"Node: " + name + b"\x7f" + str(offset).encode() + b"\n"
            for name, offset in offsets.items()
        ) + b"\x1f\nEnd Tag Table\n"
        source = header + top + next_node + table
        result = repair.info_file(source)
        self.assertIn(top + next_node, result)
        self.assertIn(b"START-INFO-DIR-ENTRY", result)
        for name, offset in re.findall(rb"^Node: (.+)\x7f([0-9]+)$", result, re.MULTILINE):
            node = result[int(offset):].split(b"\n\n", 1)[0]
            self.assertTrue(node.startswith(b"\x1f\nFile:"))
            self.assertIn(b"Node: " + name, node)

    def test_rejects_upstream_info_metadata(self):
        with self.assertRaises(ValueError):
            repair.info_file(b"START-INFO-DIR-ENTRY\n")

    def test_rejects_missing_info_tags(self):
        with self.assertRaises(ValueError):
            repair.info_file(b"\x1f\nFile: fixture.info, Node: Top\n\x1f\nTag Table:\n")


if __name__ == "__main__":
    unittest.main()
