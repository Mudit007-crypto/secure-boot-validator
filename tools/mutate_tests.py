#!/usr/bin/env python3
"""Run valid and mutated firmware images against QEMU's LM3S6965 board."""

import argparse
import subprocess
import tempfile
from pathlib import Path
from typing import List, Tuple

from pack_image import APP_ADDRESS, FLASH_END, HEADER_SIZE, pack_image

IMAGE_HEADER_OFFSET = 0x10000
RAM_START_ADDRESS = 0x20000000
IMAGES_DIRECTORY = Path("images")


def set_header_word(image: bytearray, offset: int, value: int) -> None:
    image[offset : offset + 4] = value.to_bytes(4, "little")


def make_cases(payload: bytes) -> List[Tuple[str, bytes, str, bool]]:
    valid = bytearray(pack_image(payload))

    bad_magic = bytearray(valid)
    set_header_word(bad_magic, 0, 0)

    bad_crc = bytearray(valid)
    bad_crc[12] ^= 0x01

    truncated = bytes(valid[:-16])

    oversized = bytearray(valid)
    set_header_word(oversized, 8, FLASH_END - APP_ADDRESS + 1)

    zero_length = bytearray(valid)
    set_header_word(zero_length, 8, 0)

    bad_reset_payload = bytearray(payload)
    set_header_word(bad_reset_payload, 4, FLASH_END + 1)
    bad_reset_vector = bytearray(pack_image(bytes(bad_reset_payload)))

    unaligned_stack_payload = bytearray(payload)
    set_header_word(unaligned_stack_payload, 0, RAM_START_ADDRESS + 1)
    unaligned_stack = bytearray(pack_image(bytes(unaligned_stack_payload)))

    erased_flash = bytes([0xFF]) * (HEADER_SIZE + len(payload))

    bad_version = bytearray(valid)
    set_header_word(bad_version, 4, 0)

    return [
        ("valid-image", bytes(valid), "APP BOOTED OK", True),
        ("bad-magic", bytes(bad_magic), "ERR_BAD_MAGIC -> RESET", False),
        ("corrupted-crc", bytes(bad_crc), "ERR_BAD_CRC -> RESET", False),
        ("truncated-payload", truncated, "ERR_BAD_CRC -> RESET", False),
        ("oversized-payload", bytes(oversized), "ERR_BAD_SIZE -> RESET", False),
        ("zero-length-payload", bytes(zero_length), "ERR_ZERO_SIZE -> RESET", False),
        (
            "invalid-reset-vector",
            bytes(bad_reset_vector),
            "ERR_BAD_VECTOR -> RESET",
            False,
        ),
        (
            "unaligned-stack-pointer",
            bytes(unaligned_stack),
            "ERR_BAD_VECTOR -> RESET",
            False,
        ),
        ("erased-flash", erased_flash, "ERR_BAD_MAGIC -> RESET", False),
        ("invalid-version", bytes(bad_version), "ERR_BAD_VERSION -> RESET", False),
    ]


def run_case(
    qemu: str,
    bootloader: bytes,
    image: bytes,
    expected: str,
    expect_timeout: bool,
    app_image_path: Path,
    trace_path: Path,
) -> bool:
    if len(bootloader) > IMAGE_HEADER_OFFSET:
        raise ValueError("bootloader binary exceeds its 64 KiB flash region")
    if len(image) > FLASH_END - IMAGE_HEADER_OFFSET:
        raise ValueError("packed image does not fit in flash")

    app_image_path.write_bytes(image)
    trace_path.unlink(missing_ok=True)

    flash = (
        bootloader
        + bytes([0xFF]) * (IMAGE_HEADER_OFFSET - len(bootloader))
        + image
    )
    with tempfile.NamedTemporaryFile(suffix=".bin", delete=False) as temp_file:
        flash_path = Path(temp_file.name)
        temp_file.write(flash)

    command = [
        qemu,
        "-M",
        "lm3s6965evb",
        "-display",
        "none",
        "-monitor",
        "none",
        "-serial",
        "stdio",
        "-no-reboot",
        "-d",
        "in_asm,cpu",
        "-D",
        str(trace_path),
        "-device",
        "loader,file={},addr=0x0,force-raw=on".format(flash_path),
    ]
    try:
        try:
            result = subprocess.run(
                command,
                stdout=subprocess.PIPE,
                stderr=subprocess.STDOUT,
                timeout=2.0,
                check=False,
            )
            output = result.stdout or b""
            timed_out = False
        except subprocess.TimeoutExpired as error:
            output = error.stdout or b""
            timed_out = True
    finally:
        flash_path.unlink(missing_ok=True)

    if not trace_path.is_file() or trace_path.stat().st_size == 0:
        raise OSError("QEMU did not write a non-empty trace to {}".format(trace_path))

    return (
        b"BOOT: start\r\n" in output
        and (expected + "\r\n").encode("ascii") in output
        and timed_out == expect_timeout
        and (expect_timeout or result.returncode == 0)
    )


def main() -> int:
    parser = argparse.ArgumentParser(description=__doc__)
    parser.add_argument(
        "--bootloader", type=Path, default=Path("bootloader.bin")
    )
    parser.add_argument("--app", type=Path, default=Path("app.bin"))
    parser.add_argument("--qemu", default="qemu-system-arm")
    args = parser.parse_args()

    try:
        bootloader = args.bootloader.read_bytes()
        payload = args.app.read_bytes()
        cases = make_cases(payload)
        trace_directory = IMAGES_DIRECTORY / "traces"
        IMAGES_DIRECTORY.mkdir(exist_ok=True)
        trace_directory.mkdir(parents=True, exist_ok=True)
        failed = 0
        for name, image, expected, expect_timeout in cases:
            app_image_path = IMAGES_DIRECTORY / "{}.bin".format(name)
            trace_path = trace_directory / "{}.qemu.log".format(name)
            passed = run_case(
                args.qemu,
                bootloader,
                image,
                expected,
                expect_timeout,
                app_image_path,
                trace_path,
            )
            print(
                "{}: {} (image: {}, trace: {})".format(
                    name,
                    "PASS" if passed else "FAIL",
                    app_image_path.as_posix(),
                    trace_path.as_posix(),
                )
            )
            failed += not passed
    except (OSError, ValueError, subprocess.SubprocessError) as error:
        parser.error(str(error))

    print("{}/{} QEMU cases passed".format(len(cases) - failed, len(cases)))
    return 1 if failed else 0


if __name__ == "__main__":
    raise SystemExit(main())
