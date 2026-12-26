/* additions.c: functions of macOS's C library that the test apps call and Scion 0.6.3 lacks (see additions.m). No system
 * headers: their types would only get in the way of these short stand-ins. */
typedef unsigned long size_t; typedef unsigned uint32_t; typedef unsigned long long uint64_t;
#define NULL ((void *)0)
void *memset(void *, int, size_t); char *strcpy(char *, const char *);
int *__error(void);
#define errno (*__error())
enum { ENOENT = 2, EINVAL = 22, ENOSYS = 78 };   /* Darwin's numbers */

/* ---------- C library ---------- */
int *wcsncpy(int *d, const int *s, size_t n) { size_t i = 0; for (; i < n && s[i]; i++) d[i] = s[i]; for (; i < n; i++) d[i] = 0; return d; }
char *nl_langinfo(int item) { return item == 0 ? (char *)"UTF-8" : item == 50 ? (char *)"." : (char *)""; }   /* CODESET, RADIXCHAR */
struct aq_utsname { char sysname[256], nodename[256], release[256], version[256], machine[256]; };
int uname(struct aq_utsname *u) {
    memset(u, 0, sizeof *u);
    strcpy(u->sysname, "Darwin"); strcpy(u->nodename, "miracle.local"); strcpy(u->release, "23.6.0");
    strcpy(u->version, "Darwin Kernel Version 23.6.0"); strcpy(u->machine, "arm64");
    return 0;
}
/* System V semaphores and shared memory: not there, which programs are written to handle */
int ftok(const char *p, int id) { (void)p; (void)id; errno = ENOENT; return -1; }
int semget(int k, int n, int f) { errno = ENOSYS; return -1; }
int semop(int i, void *o, size_t n) { errno = ENOSYS; return -1; }
int semctl(int i, int n, int c, ...) { errno = ENOSYS; return -1; }
int shmget(int k, size_t n, int f) { errno = ENOSYS; return -1; }
void *shmat(int i, const void *a, int f) { errno = ENOSYS; return (void *)-1; }
int shmdt(const void *a) { errno = ENOSYS; return -1; }
int shmctl(int i, int c, void *b) { errno = ENOSYS; return -1; }
int pthread_mutexattr_setprotocol(void *a, int p) { return 0; }
int pthread_condattr_init(void *a) { memset(a, 0, 16); return 0; }
int pthread_condattr_destroy(void *a) { return 0; }
int pthread_setcancelstate(int s, int *o) { if (o) *o = 0; return 0; }
void pthread_testcancel(void) {}
uint64_t mach_absolute_time(void);
uint64_t mach_continuous_time(void) { return mach_absolute_time(); }
void *malloc_default_zone(void);
void *malloc_default_purgeable_zone(void) { return malloc_default_zone(); }
int malloc_get_all_zones(unsigned task, void *reader, void ***zones, unsigned *count) {
    static void *z[1]; z[0] = malloc_default_zone(); *zones = z; *count = 1; return 0;
}
long pathconf(const char *p, int name) { switch (name) { case 4: return 255; case 5: return 1024; } errno = EINVAL; return -1; }
void _os_activity_initiate(void *dso, const char *d, uint32_t f, void (^block)(void)) { if (block) block(); }
