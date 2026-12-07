export BUILD ?= build
CROSS_COMPILE ?= aarch64-linux-gnu-
AS = $(CROSS_COMPILE)as
LD = $(CROSS_COMPILE)ld
OBJCOPY = $(CROSS_COMPILE)objcopy
OBJDUMP = $(CROSS_COMPILE)objdump

.PHONY: all check
all: $(BUILD)/argus-pi5.img $(BUILD)/argus.dis $(BUILD)/argus.map

$(BUILD):
	mkdir -p $@

$(BUILD)/%.o: %.S | $(BUILD)
	$(AS) $(ASFLAGS) -g -o $@ $<

$(BUILD)/argus.elf $(BUILD)/argus.map &: $(BUILD)/boot.o $(BUILD)/kernel.o $(BUILD)/mailbox.o $(BUILD)/vectors.o $(BUILD)/mmu.o $(BUILD)/gic.o $(BUILD)/smp.o $(BUILD)/uart.o link.ld
	$(LD) -T link.ld -Map=$(BUILD)/argus.map -o $(BUILD)/argus.elf $(filter %.o,$^)

$(BUILD)/argus-pi5.img: $(BUILD)/argus.elf
	$(OBJCOPY) -O binary $< $@

$(BUILD)/argus.dis: $(BUILD)/argus.elf
	$(OBJDUMP) -d $< > $@

check: all
	python3 tests/test_image.py

.PHONY: check-qemu
check-qemu: check
	timeout 8 python3 tests/test_boot.py

.PHONY: stall check-stall
stall:
	$(MAKE) BUILD=build/stall ASFLAGS=--defsym=ARGUS_STALL=1 check

check-stall: stall
	BUILD=build/stall timeout 8 python3 tests/test_stall.py

.PHONY: brk check-brk
brk:
	$(MAKE) BUILD=build/brk ASFLAGS=--defsym=ARGUS_BRK=1 check

check-brk: brk
	BUILD=build/brk timeout 8 python3 tests/test_brk.py

.PHONY: mmu check-mmu
mmu:
	$(MAKE) BUILD=build/mmu ASFLAGS=--defsym=ARGUS_MMU=1 check
check-mmu: mmu
	BUILD=build/mmu timeout 8 python3 tests/test_mmu_tables.py
	BUILD=build/mmu timeout 8 python3 tests/test_boot.py

.PHONY: page-fault check-page-fault
page-fault:
	$(MAKE) BUILD=build/page-fault ASFLAGS='--defsym=ARGUS_MMU=1 --defsym=ARGUS_PAGE_FAULT=1' check

check-page-fault: page-fault
	BUILD=build/page-fault timeout 8 python3 tests/test_page_fault.py

.PHONY: incomplete check-incomplete
incomplete:
	$(MAKE) BUILD=build/incomplete ASFLAGS=--defsym=ARGUS_INCOMPLETE=1 check

check-incomplete: incomplete
	BUILD=build/incomplete timeout 8 python3 tests/test_incomplete.py

.PHONY: dcc check-dcc
dcc:
	$(MAKE) BUILD=build/dcc ASFLAGS=--defsym=ARGUS_DCC=1 check

check-dcc: dcc
	BUILD=build/dcc python3 tests/test_dcc_image.py
	BUILD=build/dcc timeout 8 python3 tests/test_boot.py

.PHONY: check-dcc-brk
check-dcc-brk:
	$(MAKE) BUILD=build/dcc-brk ASFLAGS='--defsym=ARGUS_DCC=1 --defsym=ARGUS_BRK=1' check
	BUILD=build/dcc-brk python3 tests/test_dcc_image.py
	BUILD=build/dcc-brk timeout 8 python3 tests/test_brk.py

.PHONY: irq-pi5 check-irq check-irq-unrouted
irq-pi5:
	$(MAKE) BUILD=build/irq-pi5 ASFLAGS=--defsym=ARGUS_GIC=1 check

check-irq:
	$(MAKE) BUILD=build/gic-qemu ASFLAGS='--defsym=ARGUS_GIC=1 --defsym=ARGUS_GIC_PI4=1' check-qemu
	BUILD=build/gic-qemu timeout 8 python3 tests/test_gic.py

check-irq-unrouted:
	$(MAKE) BUILD=build/irq-unrouted ASFLAGS='--defsym=ARGUS_GIC=1 --defsym=ARGUS_GIC_PI4=1 --defsym=ARGUS_IRQ_UNROUTED=1' check-qemu
	BUILD=build/irq-unrouted EXPECT_UNROUTED=1 timeout 8 python3 tests/test_gic.py

.PHONY: bad-vector check-bad-vector
bad-vector:
	$(MAKE) BUILD=build/bad-vector ASFLAGS='--defsym=ARGUS_BRK=1 --defsym=ARGUS_BAD_VECTOR=1' check

check-bad-vector: bad-vector
	BUILD=build/bad-vector timeout 8 python3 tests/test_bad_vector.py

.PHONY: smp-pi5
smp-pi5:
	$(MAKE) BUILD=build/smp-pi5 ASFLAGS='--defsym=ARGUS_SMP=1 --defsym=ARGUS_SMP_PSCI=1' check
	BUILD=build/smp-pi5 python3 tests/test_psci_image.py

.PHONY: check-smp check-all
check-smp:
	$(MAKE) BUILD=build/smp-qemu ASFLAGS=--defsym=ARGUS_SMP=1 check
	BUILD=build/smp-qemu timeout 8 python3 tests/test_smp.py

check-all: check-qemu check-stall check-incomplete check-brk check-mmu check-page-fault \
	check-bad-vector check-dcc check-dcc-brk check-irq check-irq-unrouted check-smp irq-pi5 smp-pi5
	python3 tests/test_run_summary.py

.PHONY: uart-pi5 check-uart
uart-pi5:
	$(MAKE) BUILD=build/uart-pi5 ASFLAGS=--defsym=ARGUS_UART=1 check
	cp build/uart-pi5/argus-pi5.img build/uart-pi5/argus-uart.img
	sed -e 's/kernel=argus-pi5.img/kernel=argus-uart.img/' -e 's/enable_jtag_gpio=1/enable_uart=1/' config.txt > build/uart-pi5/config.txt
check-uart:
	$(MAKE) BUILD=build/uart-qemu ASFLAGS='--defsym=ARGUS_UART=1 --defsym=ARGUS_UART_PI4=1' check
	ARGUS_UART_IMAGE=build/uart-qemu/argus-pi5.img python3 tests/test_uart.py
