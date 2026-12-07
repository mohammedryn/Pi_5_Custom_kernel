#!/bin/sh
exec "${RT_QEMU_BIN:-qemu-system-aarch64}" -icount shift=3,align=off,sleep=off "$@"
