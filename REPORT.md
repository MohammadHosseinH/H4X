# گزارش پروژهٔ اول — پیاده‌سازی فراخوانی سیستمی `getppid`

درس اصول سیستم‌های عامل — دانشگاه صنعتی امیرکبیر

## ۱. هدف

افزودن فراخوانی سیستمی جدید `getppid` به سیستم‌عامل H4X که شناسهٔ پردازهٔ والدِ پردازهٔ جاری را به برنامهٔ صدازننده برمی‌گرداند، و افزودن دستور `getppid` به شل برای نمایش نتیجه.

## ۲. فایل‌های تغییریافته

| فایل | تغییر | دلیل |
|---|---|---|
| `kernel/syscall.h` | تعریف `SYS_getppid` با شمارهٔ **24** و افزایش `NSYSCALL` از 24 به 25 | شمارهٔ ۲۴ اولین شمارهٔ آزاد بعد از `SYS_leave_child` (۲۳) است. `NSYSCALL` اندازهٔ جدول توزیع است و باید از بزرگ‌ترین شماره بیشتر باشد، وگرنه بررسی `num < NSYSCALL` فراخوانی را رد می‌کند. |
| `kernel/syscall.c` | اعلان `sys_getppid` و افزودن `[SYS_getppid] = sys_getppid` به آرایهٔ `handlers` | تابع `syscall()` بر اساس شمارهٔ موجود در `a7` تابع مناسب را از این جدول صدا می‌زند. |
| `kernel/sysproc.c` | تابع `sys_getppid` | پیاده‌سازی اصلی در هسته: فیلد `parent_pid` پردازهٔ جاری را می‌خواند. |
| `user/user.h` | اعلان `int getppid(void);` و `int cmd_getppid(void);` | تا برنامه‌های کاربر بتوانند تابع را صدا بزنند. |
| `user/ulib.c` | تابع پوشانندهٔ `getppid()` | شمارهٔ `SYS_getppid` را در `a7` می‌گذارد و دستور `ecall` را اجرا می‌کند. |
| `user/getppid.c` (جدید) | تابع `cmd_getppid` | دستور شل؛ مثل `ps.c` که دستور `ps` را جدا پیاده کرده است. |
| `user/sh.c` | افزودن دستور `getppid` به حلقهٔ شل و به متن `help` | تا کاربر بتواند دستور را در شل اجرا کند. |
| `scripts/smoke-qemu.sh` | اجرای `getppid` در شل اصلی و دو سطح شل تودرتو و بررسی خروجی | آزمون خودکار. |
| `scripts/check-assignments.sh` | بررسی وجود `SYS_getppid` و `sys_getppid` و `getppid` | آزمون خودکار `make test`. |

### کد هسته (`kernel/sysproc.c`)

```c
int sys_getppid(struct trapframe *tf) {
  (void)tf;
  struct proc *p = myproc();
  if (!p) return -1;          // پردازهٔ جاری وجود ندارد: مقدار خطا
  acquire(&p->lock);
  int ppid = p->parent_pid;
  release(&p->lock);
  return ppid;
}
```

- `myproc()` اشاره‌گر به رکورد پردازهٔ جاری (`struct proc`) را برمی‌گرداند.
- شناسهٔ والد هنگام ساخت پردازه در `allocproc()` در فیلد `parent_pid` ذخیره می‌شود (`p->parent_pid = current->pid`)؛ بنابراین کافی است همین فیلد خوانده شود.
- اگر پردازهٔ جاری وجود نداشته باشد، مثل بقیهٔ فراخوانی‌های H4X (مثلاً `sys_getpid`) مقدار **‎-1** به عنوان خطا برگردانده می‌شود. شناسهٔ معتبر همیشه ≥ ۰ است (والد `init` برابر ۰ است)، پس ‎-1 با جواب درست اشتباه گرفته نمی‌شود.
- خواندن زیر قفل `p->lock` انجام می‌شود تا مقدار به صورت سازگار خوانده شود (همان قفلی که `exitproc` برای تغییر رکورد پردازه به کار می‌برد).

### کد سمت کاربر (`user/ulib.c`)

```c
int getppid(void) { return (int)usyscall(SYS_getppid, 0, 0, 0, 0, 0); }
```

## ۳. مسیر فراخوانی از برنامهٔ کاربر تا هسته و برگشت

1. کاربر در شل `getppid` را تایپ می‌کند. `sh_main()` در `user/sh.c` دستور را تشخیص می‌دهد و `cmd_getppid()` را صدا می‌زند.
2. `cmd_getppid()` تابع کتابخانه‌ای `getppid()` را در `user/ulib.c` صدا می‌زند.
3. `getppid()` از طریق `usyscall()` عدد `SYS_getppid` (۲۴) را در ثبات `a7` می‌گذارد و دستور `ecall` را اجرا می‌کند.
4. `ecall` یک trap ایجاد می‌کند؛ کد ورود trap در `kernel/trap.S` ثبات‌ها را در `trapframe` ذخیره می‌کند و `usertrap()` را صدا می‌زند. `usertrap()` در `kernel/trap.c` با دیدن `scause == SCAUSE_ECALL_U` مقدار `sepc` را ۴ واحد جلو می‌برد (تا بعد از بازگشت، دستور `ecall` دوباره اجرا نشود) و `syscall(tf)` را در `kernel/syscall.c` صدا می‌زند.
5. `syscall()` مقدار `tf->a7` را می‌خواند، بررسی می‌کند که بین ۰ و `NSYSCALL` باشد و `handlers[24]` یعنی `sys_getppid` را اجرا می‌کند.
6. `sys_getppid()` در `kernel/sysproc.c` مقدار `myproc()->parent_pid` را برمی‌گرداند.
7. `syscall()` مقدار برگشتی را در `tf->a0` می‌نویسد. در بازگشت از trap، ثبات‌ها از `trapframe` بازیابی می‌شوند و اجرا در فضای کاربر بعد از `ecall` ادامه می‌یابد.
8. `usyscall()` مقدار `a0` را برمی‌گرداند و `cmd_getppid()` آن را همراه با `getpid()` چاپ می‌کند.

## ۴. مراحل آزمایش

```bash
make clean
make
make qemu
```

در شل H4X دستورهای زیر اجرا شد:

```
getppid
ps
shell
getppid
ps
shell
getppid
ps
exit
getppid
exit
getppid
ls
echo still-works
```

همچنین آزمون‌های خودکار:

```bash
make qemu-smoke   # [H4X] QEMU smoke test passed
make test         # [H4X] assignment hooks present
```

## ۵. خروجی اجرا

### شل اصلی (سطح ۱)

```
H4X[1]:/$ getppid
getppid: pid 2, parent pid 1
H4X[1]:/$ ps
PID  STATE      NAME       PPID
1    SLEEPING  init  0
2    RUNNING  sh  1
```

شل اصلی pid=2 دارد و والد آن `init` با pid=1 است. ستون `PPID` در `ps` همین را نشان می‌دهد.

### شل تودرتو (سطح ۲ و ۳)

```
H4X[1]:/$ shell
Entering shell level 2 (pid 3). Type exit to return.
H4X[2]:/$ getppid
getppid: pid 3, parent pid 2
H4X[2]:/$ ps
PID  STATE      NAME       PPID
1    SLEEPING  init  0
2    SLEEPING  sh  1
3    RUNNING  sh  2
H4X[2]:/$ shell
Entering shell level 3 (pid 4). Type exit to return.
H4X[3]:/$ getppid
getppid: pid 4, parent pid 3
H4X[3]:/$ ps
PID  STATE      NAME       PPID
1    SLEEPING  init  0
2    SLEEPING  sh  1
3    SLEEPING  sh  2
4    RUNNING  sh  3
H4X[3]:/$ exit
Returned to shell level 2.
H4X[2]:/$ getppid
getppid: pid 3, parent pid 2
H4X[2]:/$ exit
Returned to shell level 1.
H4X[1]:/$ getppid
getppid: pid 2, parent pid 1
```

### دستورهای قبلی شل

```
H4X[1]:/$ ls
README  welcome  tmp/
H4X[1]:/$ echo still-works
still-works
```

## ۶. مقایسه و نتیجه‌گیری

| شل | pid (از `getpid`) | parent pid (از `getppid`) | PPID در `ps` | شناسهٔ شل والد |
|---|---|---|---|---|
| سطح ۱ (اصلی) | 2 | 1 | 1 | `init` (pid 1) |
| سطح ۲ (تودرتو) | 3 | 2 | 2 | شل سطح ۱ (pid 2) |
| سطح ۳ (تودرتو) | 4 | 3 | 3 | شل سطح ۲ (pid 3) |

در همهٔ حالت‌ها خروجی `getppid` با ستون `PPID` در `ps` و با شناسهٔ شل والد (که در `history` و پیام `Entering shell level` دیده می‌شود) یکسان است. پس از خروج از شل‌های تودرتو نیز مقدار درست برمی‌گردد. دستورهای قبلی شل (`ls`، `echo`، `help`، `ps`، `history`، `sleep` و ...) همچنان کار می‌کنند و آزمون خودکار `make qemu-smoke` بدون خطا اجرا می‌شود.
