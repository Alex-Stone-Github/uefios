BUILDDIR = build
ESPDIR = $(BUILDDIR)/esp/EFI/BOOT
OUTFILE = $(ESPDIR)/BOOTX64.EFI

SRCS = src/main.c src/fmt.c
OBJS = $(patsubst src/%.c,$(BUILDDIR)/%.o,$(SRCS))

# Preferences
CC ?= gcc
LD ?= ld
OBJCOPY ?= objcopy
QEMU ?= qemu-system-x86_64

# Setup target config
LINKER_SCRIPT = script.ld
LDFLAGS += -T $(LINKER_SCRIPT)
CFLAGS += -std=c23 # Why not c23?
CFLAGS += -ffreestanding -fno-common # Os environment
CFLAGS += -fno-stack-protector -fno-stack-check # Host required os stuff
CFLAGS += -fPIE -fshort-wchar -mno-red-zone -mabi=ms # UEFI PE Expectations

# EDK2 header files I am using
CFLAGS += -I../external/edk2/MdePkg/Include
CFLAGS += -I../external/edk2/MdePkg/Include/X64/

.PHONY: clean dbg


$(OUTFILE): $(OBJS) | $(ESPDIR)
	$(LD) $(LDFLAGS) $^ -o $@

$(BUILDDIR)/%.o: src/%.c | $(BUILDDIR)
	$(CC) $(CFLAGS) -c $^ -o $@

$(ESPDIR): | $(BUILDDIR)
	mkdir $@ -p

$(BUILDDIR):
	mkdir $@ -p

clean:
	rm -rf $(BUILDDIR)

# General settings
QEMU_FLAGS += -machine q35 -cpu qemu64 -m 512M -net none
# OVFM firmware
QEMU_FLAGS += -drive if=pflash,format=raw,readonly=on,file=$(OVMFDIR)/OVMF_CODE.fd

# My esp partition
dbg: $(OUTFILE)
	$(QEMU) $(QEMU_FLAGS) -drive format=raw,file=fat:rw:build/esp

esp.img: $(OUTFILE)
	dd if=/dev/zero of=$@ bs=1M count=32
	mkfs.fat -F 32 $@
	mmd -i $@ ::/EFI ::/EFI/BOOT
	mcopy -i $@ $< ::/EFI/BOOT/BOOTX64.EFI
