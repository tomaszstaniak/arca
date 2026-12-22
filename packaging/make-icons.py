#!/usr/bin/env python3
"""Attach AROS DiskObject metadata to the bundled Workbench icons.

usage: make-icons.py OUTPUT_DIR
Each icon holds a normal and a selected picture from assets/runtime/icon.
No renderer is needed for packaging. To regenerate the PNG assets, see
assets/README.md.
"""
import struct
import sys
import zlib
from pathlib import Path

ASSETS = Path(__file__).resolve().parents[1] / "assets/runtime/icon"

ATTR_DRAWERX, ATTR_DRAWERY = 0x80001003, 0x80001004
ATTR_DRAWERWIDTH, ATTR_DRAWERHEIGHT = 0x80001005, 0x80001006
ATTR_STACKSIZE, ATTR_DEFAULTTOOL = 0x80001009, 0x8000100A
ATTR_TOOLTYPE = 0x8000100B
ATTR_TYPE, ATTR_FRAMELESS = 0x8000100F, 0x80001010
WBDRAWER, WBTOOL, WBPROJECT = 2, 3, 4


def chunk(kind, data):
    return struct.pack(">I", len(data)) + kind + data + struct.pack(">I", zlib.crc32(kind + data))


def icon(name, attrs):
    body = b""
    for tag, value in attrs:
        body += struct.pack(">I", tag)
        body += value.encode("latin-1") + b"\0" if isinstance(value, str) else struct.pack(">I", value)
    out = b""
    for suffix in ("", "-selected"):
        png = (ASSETS / (name + suffix + ".png")).read_bytes()
        if png[:8] != b"\x89PNG\r\n\x1a\n" or png[12:16] != b"IHDR" or png[-8:-4] != b"IEND":
            raise ValueError(f"Invalid PNG: {name}{suffix}")
        # Keep the PNG untouched; metadata follows its 13-byte IHDR.
        out += png[:33] + chunk(b"icOn", body) + png[33:]
    return out


def main():
    out = Path(sys.argv[1])
    out.mkdir(parents=True, exist_ok=True)
    icons = {
        "Arca.info": ("arca", [(ATTR_TYPE, WBTOOL), (ATTR_STACKSIZE, 262144), (ATTR_FRAMELESS, 1)]),
        "drawer.info": ("drawer", [(ATTR_TYPE, WBDRAWER), (ATTR_FRAMELESS, 1),
                                   (ATTR_DRAWERX, 80), (ATTR_DRAWERY, 60),
                                   (ATTR_DRAWERWIDTH, 420), (ATTR_DRAWERHEIGHT, 200)]),
        "ReadMe.info": ("text", [(ATTR_TYPE, WBPROJECT), (ATTR_FRAMELESS, 1),
                                   (ATTR_DEFAULTTOOL, "SYS:Utilities/MultiView")]),
    }
    icons["Unarc.info"] = icons["Arca.info"]  # Existing test staging scripts.
    for name, (picture, attrs) in icons.items():
        (out / name).write_bytes(icon(picture, attrs))
        print(out / name)


if __name__ == "__main__":
    main()
