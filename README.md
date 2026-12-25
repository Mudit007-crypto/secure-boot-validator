# Secure Boot Validator

[![Firmware CI](https://github.com/Mbids0411/secure-boot-validator/actions/workflows/ci.yml/badge.svg)](https://github.com/Mbids0411/secure-boot-validator/actions/workflows/ci.yml)

## Flash map

```text
0x00000000 +-------------------------------+
           | Bootloader                    |
           | maximum 64 KiB                |
0x00010000 +-------------------------------+
           | Image header (512 bytes)      |
0x00010200 +-------------------------------+
           | Application payload           |
           | maximum 0x2FE00 bytes         |
0x00040000 +-------------------------------+

0x20000000 +-------------------------------+
           | SRAM (64 KiB)                 |
0x20010000 +-------------------------------+
```

## Boot test matrix

`python3 tools/mutate_tests.py` runs all cases in QEMU with a 2-second
per-image timeout. CI checks that each case prints its exact expected UART
message and exits or times out as expected.

| Case | Expected UART result | Result |
| --- | --- | --- |
| Valid image | `APP BOOTED OK` | PASS |
| Bad magic | `ERR_BAD_MAGIC -> RESET` | PASS |
| Corrupted CRC32 | `ERR_BAD_CRC -> RESET` | PASS |
| Truncated payload | `ERR_BAD_CRC -> RESET` | PASS |
| Oversized payload | `ERR_BAD_SIZE -> RESET` | PASS |
| Zero-length payload | `ERR_ZERO_SIZE -> RESET` | PASS |
| Invalid reset vector | `ERR_BAD_VECTOR -> RESET` | PASS |
| Unaligned stack pointer | `ERR_BAD_VECTOR -> RESET` | PASS |
| Erased image flash | `ERR_BAD_MAGIC -> RESET` | PASS |
| Invalid header version | `ERR_BAD_VERSION -> RESET` | PASS |

## Build and run

This is a Cortex-M3 firmware demo for QEMU's `lm3s6965evb`, using GNU Arm
Embedded Toolchain, GNU Make, Python 3, and QEMU. The bootloader and app
startup/vector tables are GNU ARM assembly in `bootloader/startup.asm` and
`app/startup.asm`.

```sh
make
python3 tools/mutate_tests.py
```

### Test artifacts and PC traces

`make test` preserves each header-prefixed app test image as
`images/<case>.bin` and writes a QEMU CPU/disassembly trace to
`images/traces/<case>.qemu.log`. The trace includes guest PC/register state
and instruction blocks; PC addresses can be looked up in
`images/bootloader.lst` or `images/app.lst`, generated from the linked ELFs.
These are QEMU debug logs, not cycle-accurate or standardized Arm Tarmac files.
The generated case images and traces are left in place by `make clean`.

## Example output

```text
$ python3 tools/mutate_tests.py
valid-image: PASS
bad-magic: PASS
corrupted-crc: PASS
truncated-payload: PASS
oversized-payload: PASS
zero-length-payload: PASS
invalid-reset-vector: PASS
unaligned-stack-pointer: PASS
erased-flash: PASS
invalid-version: PASS
10/10 QEMU cases passed
```

`make` builds `bootloader.bin` and `app.bin`. To create a header-prefixed app
image manually:

```sh
python3 tools/pack_image.py app.bin app_image.bin
```

## Image format

The 512-byte header contains four little-endian 32-bit fields: `magic`
(`0xB00710AD`), `version` (`1`), `payload_size`, and `crc32`, followed by
reserved padding. CRC32 detects accidental corruption; it is not a
cryptographic signature. ECDSA/SHA-256 verification is a possible future
upgrade, not part of this version.

The bootloader checks the header and payload CRC before validating the app's
initial stack pointer and reset vector. On failure it prints an `ERR_*` code
and requests a system reset. QEMU is run with `-no-reboot` so negative tests
can observe the reset request as a clean emulator exit. A truncated raw flash
image is detected by its CRC mismatch: on real hardware, erased flash reads
as `0xFF`, so firmware cannot distinguish a physically short programming
operation from other payload corruption using this header alone.

Both assembly vector tables contain the Cortex-M3 core exception entries and
the LM3S interrupt entries. Fault and peripheral handler symbols are distinct
weak aliases to `Default_Handler`, so an application can override an individual
handler without changing the vector table. Reserved vector slots remain zero.

The QEMU UART is polled at UART0. The app prints `APP BOOTED OK` after the
bootloader validates the image, relocates VTOR, loads MSP, and jumps to the
app's reset handler.
