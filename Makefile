CROSS_COMPILE ?= aarch64-linux-gnu-
AS = $(CROSS_COMPILE)as
LD = $(CROSS_COMPILE)ld
OBJCOPY = $(CROSS_COMPILE)objcopy
OBJDUMP = $(CROSS_COMPILE)objdump

.PHONY: all check
all: build/argus-pi5.img build/argus.dis

build:
	mkdir -p $@

build/%.o: %.S | build
	$(AS) -g -o $@ $<

build/argus.elf build/argus.map &: build/boot.o build/kernel.o build/mailbox.o link.ld
	$(LD) -T link.ld -Map=build/argus.map -o build/argus.elf $(filter %.o,$^)

build/argus-pi5.img: build/argus.elf
	$(OBJCOPY) -O binary $< $@

build/argus.dis: build/argus.elf
	$(OBJDUMP) -d $< > $@

check: all
	python3 tests/test_image.py

.PHONY: check-qemu
check-qemu: check
	timeout 8 python3 tests/test_boot.py
