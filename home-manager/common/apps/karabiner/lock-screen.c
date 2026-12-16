#include <dlfcn.h>
#include <stdio.h>

int main(void) {
  void *login = dlopen("/System/Library/PrivateFrameworks/login.framework/Versions/Current/login", RTLD_LAZY);
  if (login == NULL) {
    fprintf(stderr, "%s\n", dlerror());
    return 1;
  }
  int (*lock_screen)(void) = (int (*)(void))dlsym(login, "SACLockScreenImmediate");
  if (lock_screen == NULL) {
    fprintf(stderr, "%s\n", dlerror());
    return 1;
  }
  return lock_screen();
}
