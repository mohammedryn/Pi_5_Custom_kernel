CROSS_COMPILE ?= aarch64-linux-gnu-
OUT ?= ../build
CC = $(CROSS_COMPILE)gcc
CFLAGS = -O2 -g -Wall -Wextra -Werror -ffreestanding -fno-pie -fno-stack-protector \
         -fno-unwind-tables -fno-asynchronous-unwind-tables -mgeneral-regs-only
OBJECTS = boot.o mailbox.o entry.o platform.o scheduler.o policy.o demo.o
HEADERS = rt.h context.h policy.h workload.h
.PHONY: all qemu check
all: $(OUT)/rt-pi5/argus-rt.img $(OUT)/rt-pi5/argus.dis $(OUT)/rt-pi5/config.txt
qemu: $(OUT)/rt-qemu/argus-pi5.img $(OUT)/rt-qemu/argus.dis

vpath %.S ..
define RT_VARIANT
$(OUT)/rt-$(1)/%.o: %.S $$(HEADERS) Makefile
	mkdir -p $$(@D)
	$$(CC) $$(CFLAGS) -c $$< -o $$@

$(OUT)/rt-$(1)/%.o: %.c $$(HEADERS) Makefile
	mkdir -p $$(@D)
	$$(CC) $$(CFLAGS) -DRT_QEMU=$(2) -c $$< -o $$@

$(OUT)/rt-$(1)/argus.elf $(OUT)/rt-$(1)/argus.map &: $$(addprefix $(OUT)/rt-$(1)/,$$(OBJECTS)) link.ld
	$$(CROSS_COMPILE)ld --build-id=none -T link.ld -Map=$$(@D)/argus.map \
	  -o $$(@D)/argus.elf $$(filter %.o,$$^)
endef
$(eval $(call RT_VARIANT,pi5,0))
$(eval $(call RT_VARIANT,qemu,1))

$(OUT)/rt-%/argus.dis: $(OUT)/rt-%/argus.elf $(OUT)/rt-%/argus.map
	$(CROSS_COMPILE)objdump -d $< > $@

$(OUT)/rt-pi5/argus-rt.img: $(OUT)/rt-pi5/argus.elf
	$(CROSS_COMPILE)objcopy -O binary $< $@

$(OUT)/rt-pi5/config.txt: ../config.txt Makefile
	mkdir -p $(@D)
	sed 's/kernel=argus-pi5.img/kernel=argus-rt.img/' $< > $@

$(OUT)/rt-qemu/argus-pi5.img: $(OUT)/rt-qemu/argus.elf
	$(CROSS_COMPILE)objcopy -O binary $< $@

check: all qemu
	$(HOSTCC) -Wall -Wextra -Werror -o $(OUT)/rt-policy-test test_policy.c policy.c
	$(OUT)/rt-policy-test
	RT_QEMU_BIN="$(QEMU)" QEMU="$(CURDIR)/qemu-clock.sh" PYTHONDONTWRITEBYTECODE=1 \
	  PYTHONPATH=../tests BUILD=$(OUT)/rt-qemu python3 test_boot.py

HOSTCC ?= cc
