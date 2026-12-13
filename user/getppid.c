#include "user.h"

/* Shell command: print the PID of the current process and of its parent. */
int cmd_getppid(void) {
  int ppid = getppid();
  if (ppid < 0) {
    uputs("getppid: syscall failed\n");
    return -1;
  }
  uprintf("getppid: pid %d, parent pid %d\n", getpid(), ppid);
  return 0;
}
