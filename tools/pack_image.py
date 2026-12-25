#!/usr/bin/env python3
"""Prefix an application binary with the bootloader's 512-byte CRC header."""

import argparse
import struct
import zlib
from pathlib import Path

MAGIC = 0xB00710AD
VERSION = 1
HEADER_SIZE = 512
APP_ADDRESS = 0x10200
FLASH_END = 0x40000


def pack_image(payload: bytes, version: int = VERSION) -> bytes:
    if not payload:
        raise ValueError("application image must not be empty")
    if len(payload) > FLASH_END - APP_ADDRESS:
        raise ValueError("application image does not fit in flash")

    header = struct.pack(
        "<IIII", MAGIC, version, len(payload), zlib.crc32(payload) & 0xFFFFFFFF
    )
    return header + bytes(HEADER_SIZE - len(header)) + payload


def main() -> int:
    parser = argparse.ArgumentParser(description=__doc__)
    parser.add_argument("input", type=Path, help="raw application binary")
    parser.add_argument("output", type=Path, help="header-prefixed output image")
    parser.add_argument(
        "--version", type=int, default=VERSION, help="image format version"
    )
    args = parser.parse_args()

    try:
        image = pack_image(args.input.read_bytes(), args.version)
        args.output.write_bytes(image)
    except (OSError, ValueError, struct.error) as error:
        parser.error(str(error))
    print("Wrote {} ({} bytes)".format(args.output, len(image)))
    return 0


if __name__ == "__main__":
    raise SystemExit(main())
