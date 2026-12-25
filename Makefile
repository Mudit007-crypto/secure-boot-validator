PREFIX ?= arm-none-eabi-
CC := $(PREFIX)gcc
OBJCOPY := $(PREFIX)objcopy
SIZE := $(PREFIX)size
OBJDUMP := $(PREFIX)objdump
PYTHON ?= python3

CFLAGS := -mcpu=cortex-m3 -mthumb -mfloat-abi=soft -std=c11 -Os \
          -ffreestanding -fno-builtin -ffunction-sections -fdata-sections \
          -Wall -Wextra -Werror -Iinclude
ASFLAGS := -mcpu=cortex-m3 -mthumb -mfloat-abi=soft
LDFLAGS := -nostdlib -Wl,--gc-sections

.PHONY: all clean test listings

all: bootloader.bin app.bin

bootloader/startup.o: bootloader/startup.asm
	$(CC) $(ASFLAGS) -x assembler-with-cpp -c -o $@ $<

app/startup.o: app/startup.asm
	$(CC) $(ASFLAGS) -x assembler-with-cpp -c -o $@ $<

bootloader.elf: bootloader/startup.o bootloader/main.c \
                include/image_header.h bootloader/boot_linker.ld
	$(CC) $(CFLAGS) $(LDFLAGS) -Tbootloader/boot_linker.ld \
		-Wl,-Map=bootloader.map -o $@ \
		bootloader/startup.o bootloader/main.c

bootloader.bin: bootloader.elf
	$(OBJCOPY) -O binary $< $@
	$(SIZE) $<

app.elf: app/startup.o app/main.c app/app_linker.ld
	$(CC) $(CFLAGS) $(LDFLAGS) -Tapp/app_linker.ld \
		-Wl,-Map=app.map -o $@ app/startup.o app/main.c

app.bin: app.elf
	$(OBJCOPY) -O binary $< $@
	$(SIZE) app.elf

images/bootloader.lst: bootloader.elf
	mkdir -p $(@D)
	$(OBJDUMP) -d -S -l $< > $@

images/app.lst: app.elf
	mkdir -p $(@D)
	$(OBJDUMP) -d -S -l $< > $@

listings: images/bootloader.lst images/app.lst

test: all listings
	$(PYTHON) tools/mutate_tests.py

clean:
	$(RM) bootloader/startup.o bootloader.elf bootloader.bin bootloader.map
	$(RM) app/startup.o app.elf app.bin app.map
