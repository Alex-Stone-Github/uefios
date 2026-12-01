BUILDDIR = build
SRCS = src/main.c
OBJS = $(patsubst src/%.c,$(BUILDDIR)/%.o,$(SRCS))

# Preferences
CC ?= gcc
LD ?= ld
OBJCOPY ?= objcopy

# Setup target config
LDFLAGS += -nostdlib -shared -e efi_main_entry
CFLAGS += -std=c23 # Why not c23?
CFLAGS += -ffreestanding # Os environment
CFLAGS += -fno-stack-protector -fno-stack-check # Host required os stuff
CFLAGS += -fPIE -fshort-wchar -mno-red-zone -mabi=ms # UEFI PE Expectations

# EDK2 header files I am using
CFLAGS += -I./external/edk2/MdePkg/Include
CFLAGS += -I./external/edk2/MdePkg/Include/X64/

.PHONY: clean

$(BUILDDIR)/BOOTX64.EFI: $(OBJS)
	$(LD) $(LDFLAGS) $^ -o $@

$(BUILDDIR)/%.o: src/%.c | $(BUILDDIR)
	$(CC) $(CFLAGS) -c $^ -o $@

$(BUILDDIR):
	mkdir $@

clean:
	rm -rf $(BUILDDIR)
