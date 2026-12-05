"""Compile a .po file to .mo with only the standard library (no gettext tools needed).

Usage: python scripts/compile_po.py locale/sw/LC_MESSAGES/django.po
"""
import ast
import struct
import sys


def parse(path):
    entries, msgid, msgstr, key = {}, None, None, None
    for line in open(path, encoding="utf-8"):
        line = line.strip()
        if line.startswith("msgid "):
            if msgid is not None:
                entries[msgid] = msgstr
            msgid, msgstr, key = ast.literal_eval(line[6:]), "", "id"
        elif line.startswith("msgstr "):
            msgstr, key = ast.literal_eval(line[7:]), "str"
        elif line.startswith('"'):
            if key == "id":
                msgid += ast.literal_eval(line)
            else:
                msgstr += ast.literal_eval(line)
    if msgid is not None:
        entries[msgid] = msgstr
    return entries


def write_mo(entries, out):
    keys = sorted(entries)
    ids = b"".join(k.encode() + b"\0" for k in keys)
    strs = b"".join(entries[k].encode() + b"\0" for k in keys)
    n = len(keys)
    start = 7 * 4 + 16 * n
    offsets, o = [], 0
    for k in keys:
        offsets.append((len(k.encode()), start + o)); o += len(k.encode()) + 1
    soffsets, o = [], 0
    for k in keys:
        v = entries[k].encode(); soffsets.append((len(v), start + len(ids) + o)); o += len(v) + 1
    header = struct.pack("Iiiiiii", 0x950412DE, 0, n, 7 * 4, 7 * 4 + 8 * n, 0, 0)
    table = b"".join(struct.pack("ii", *p) for p in offsets) + b"".join(struct.pack("ii", *p) for p in soffsets)
    open(out, "wb").write(header + table + ids + strs)


if __name__ == "__main__":
    po = sys.argv[1]
    write_mo(parse(po), po[:-3] + ".mo")
    print("wrote", po[:-3] + ".mo")
