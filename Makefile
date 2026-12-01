BUILDDIR = build
SRCS = src/main.c
OBJS = $(patsubst src/%.c,$(BUILDDIR)/%.o,$(SRCS))


CC ?= gcc

# EDK2 header files I am using
CFLAGS += -I./external/edk2/MdePkg/Include
CFLAGS += -I./external/edk2/MdePkg/Include/X64/

.PHONY: dbg

$(BUILDDIR)/out: $(OBJS)
	$(CC) $(CFLAGS) $^ -o $@

$(BUILDDIR)/%.o: src/%.c
	$(CC) $(CFLAGS) -c $^ -o $@
