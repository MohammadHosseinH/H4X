#!/usr/bin/env sh

set -eu
grep -q "void scheduler" kernel/proc.c
grep -q "sys_ps" kernel/sysproc.c
grep -q "acquire" kernel/spinlock.c
grep -q "sleep_ticks" kernel/timer.c
grep -q "SYS_getppid" kernel/syscall.h
grep -q "sys_getppid" kernel/sysproc.c
grep -q "getppid" user/ulib.c
echo "[H4X] assignment hooks present"
