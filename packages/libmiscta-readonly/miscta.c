/*
 * Read-only stand-in for Sony's libmiscta.so, loaded by PulseAudio through libhybris.
 *
 * Sony's audio library (libar-pal.so) reads the factory calibration of the loudspeakers, TA units
 * 4700 to 4714, through libmiscta, which talks to Sony's trim area daemon. The daemon's socket also
 * accepts writes to the whole trim area (factory data that can't be restored), so the user session
 * has no access to it. Instead /usr/bin/droid/speaker-calibration.py copies those units to
 * /run/droid-speaker-calibration as root and this library serves them from there.
 *
 * It only has the three functions libar-pal uses. Writing always fails.
 * Raw system calls keep it free of any libc, so it doesn't depend on the Android version.
 */
typedef unsigned int u32;

#define EXPORT __attribute__((visibility("default")))
#define DIR_PATH "/run/droid-speaker-calibration/"
#define TA_ERROR 1
#define TA_NO_UNIT 5
#define MAX_UNIT 64

enum { SYS_openat = 56, SYS_close = 57, SYS_read = 63 };

static long sys3(long nr, long a, long b, long c)
{
    register long x8 __asm__("x8") = nr;
    register long x0 __asm__("x0") = a;
    register long x1 __asm__("x1") = b;
    register long x2 __asm__("x2") = c;
    register long x3 __asm__("x3") = 0;
    __asm__ volatile("svc 0" : "+r"(x0) : "r"(x8), "r"(x1), "r"(x2), "r"(x3) : "memory", "cc");
    return x0;
}

/* Returns the number of bytes in the unit, or a negative number if there is none. */
static long load(u32 unit, volatile unsigned char *buf)
{
    char path[sizeof(DIR_PATH) + 10] = DIR_PATH;
    char digits[10];
    int n = 0, pos = sizeof(DIR_PATH) - 1;
    long fd, len;

    do {
        digits[n++] = '0' + unit % 10;
        unit /= 10;
    } while (unit);
    while (n)
        path[pos++] = digits[--n];
    path[pos] = 0;

    fd = sys3(SYS_openat, -100 /* AT_FDCWD */, (long)path, 02000000 /* O_RDONLY | O_CLOEXEC */);
    if (fd < 0)
        return fd;
    len = sys3(SYS_read, fd, (long)buf, MAX_UNIT);
    sys3(SYS_close, fd, 0, 0);
    return len;
}

EXPORT int miscta_get_unit_size(u32 unit, u32 *size)
{
    unsigned char buf[MAX_UNIT];
    long len = load(unit, buf);

    if (len <= 0)
        return TA_NO_UNIT;
    *size = (u32)len;
    return 0;
}

EXPORT int miscta_read_unit(u32 unit, void *data, u32 *size)
{
    volatile unsigned char buf[MAX_UNIT];
    long i, len = load(unit, buf);

    if (len <= 0)
        return TA_NO_UNIT;
    if (len > (long)*size)
        return TA_ERROR;
    for (i = 0; i < len; i++)
        ((volatile unsigned char *)data)[i] = buf[i];
    *size = (u32)len;
    return 0;
}

EXPORT int miscta_write_unit(u32 unit, const void *data, u32 size)
{
    (void)unit;
    (void)data;
    (void)size;
    return TA_ERROR;
}
