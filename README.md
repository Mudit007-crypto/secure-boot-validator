# secure-boot-validator
Bare-metal ARM Cortex-M two-stage bootloader in C with image header/CRC32 validation, custom linker scripts, and an automated Python negative-test fuzzer running under QEMU CI to verify malformed, corrupted, and edge-case firmware images trigger expected resets.
