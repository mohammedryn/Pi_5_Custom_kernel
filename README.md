# ARGUS Kernel — Bare-Metal AArch64 Diagnostics & RT Kernel for Pi 5

ARGUS is a bare-metal AArch64 project for the Raspberry Pi 5. It has two builds. The original image records boot progress and crash state for an external debug probe. The single-core real-time image runs a preemptive scheduler and measures how priority inheritance affects a task with a deadline.

On a physical Pi 5, ARGUS sent live heartbeats over SWD and exported a complete 320-byte record from a deliberate exception. The saved instruction address resolved to the exact breakpoint instruction in the matching ELF.

## Boot and crash diagnostics

Raspberry Pi's stock firmware loads the image at physical address `0x80000`. The [ARGUS boot stage](boot.S) checks that the primary core entered at EL2 in the expected CPU state, sets up a stack, and publishes the first marker before branching to the [kernel](kernel.S).

The [mailbox](mailbox.S) records boot progress and counter timestamps in reserved RAM at `0x00100000`. Its sequence counter marks a write as in progress and lets a reader reject an incomplete snapshot. The [exception handler](vectors.S) saves the general-purpose registers, stack pointer, return address, and syndrome. It records a fault address when the syndrome identifies a supported abort with a valid address.

The Pi 5 access port used on the bench exposed CoreSight debug registers. Direct reads through that port yielded no valid RAM mailbox snapshot. The hardware demo used Arm's Debug Communications Channel (DCC) to send heartbeat words and the committed crash record over SWD without UART or a debugger halt.

### Physical Pi 5 results

| Test | Observed result |
| --- | --- |
| Live heartbeat over SWD with a Nucleo ST-LINK | Counts advanced from `393` to `394` to `395` after the probe drained the first pending word. |
| Healthy boot after a power cycle | SWD access disappeared with the Pi unplugged. After power-on, the fresh heartbeat stream reported `1 → 20 → 21 → 22`. |
| Controlled EL2 exception | The probe saved all 320 bytes off-target. The record contained syndrome `0xf2000432` and return address `0x800c4`, which matched `BRK #0x432` in the fault build's ELF. |
| Custom Pico W probe | The probe read debug-port ID `0x2ba01477`, access-port 0 ID `0x24770002`, and CoreSight identification registers after one Pi-only cold start. |

The healthy cold boot and the exception capture were separate experiments. Crash-record transfer was verified with the ST-LINK. The Pico W row covers debug-link checks.

## Single-core real-time kernel

The separate [RT image](rt/) reuses the ARM boot entry and adds its own exception vectors and scheduler. The Arm physical timer interrupts a running task. The [assembly entry](rt/entry.S) saves its integer context, the [scheduler](rt/scheduler.c) chooses the highest-priority ready task, and the exception return restores that task's stack and registers. A blocked mutex waiter can temporarily raise the lock owner's priority so medium-priority work does not keep the owner from running.

The [deadline demo](rt/demo.c) filters a synthetic vibration sample block every **5 ms** with a **1 ms deadline**. A low-priority task holds the mutex, a medium-priority task competes for the CPU, and the high-priority filter job needs the mutex to finish. The image records the scheduled release, first execution, lock acquisition, and completion times. It exports the report after the timed work.

### QEMU results

The RT test used QEMU's Raspberry Pi 4B model with instruction-count virtual time. Five consecutive runs each recorded **32 timer-driven preemptions** and the same deadline-miss counts.

| Priority inheritance | Deadline misses | Longest release-to-finish time in one emulated run |
| --- | ---: | ---: |
| Off | 8 of 8 | 1,806.50 µs |
| On | 0 of 8 | 305.66 µs |

The timing values are QEMU virtual time. Physical Pi 5 RT timings and comparisons against another operating system are unmeasured.

## Build and test

Use GNU Make 4.3 or newer, Python 3, a host C compiler, and the GNU AArch64 cross-toolchain (`aarch64-linux-gnu-gcc` and Binutils). The checks below use an AArch64 QEMU build with the `raspi4b` machine, as provided by QEMU 9.2.4.

```sh
make all             # Boot and diagnostics image
make dcc             # Diagnostics image with SWD/DCC heartbeat export
make -C rt all       # Single-core Pi 5 RT image

export QEMU=qemu-system-aarch64
make check-all       # Diagnostics builds and emulation checks
make -C rt check     # Host scheduler-policy tests and emulated RT workload
```

The diagnostics image is `build/argus-pi5.img` and uses the root [config.txt](config.txt). The DCC build uses the same filename under `build/dcc/`. The RT build produces `build/rt-pi5/argus-rt.img` and its own `config.txt`. To boot on a Pi 5, place the chosen image and its matching configuration at the root of a FAT boot partition. Each build also produces an ELF, linker map, and disassembly. Keep those with the image when interpreting a captured address.

`make check-dcc-brk` builds and tests the deliberate-exception variant under `build/dcc-brk/`. To resolve an address from that variant's record, use its own ELF.

```sh
aarch64-linux-gnu-addr2line -f -e build/dcc-brk/argus.elf 0x800c4
```
