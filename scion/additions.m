/* additions.m: parts of macOS that the test apps ask for and Scion 0.6.3 lacks. Built as a library that Scion loads
 * before the app (SCION_PLUGINS, docs/plugins.md). Scion's own version of a function, when it has one, comes first.
 * Written from Apple's public documentation and headers' names only. */
#import <Foundation/Foundation.h>
#import <AppKit/AppKit.h>
#include <errno.h>
#include <fcntl.h>
#include <stdint.h>
#include <string.h>
#include <unistd.h>

/* ---------- Security, SystemConfiguration ---------- */
int SecRandomCopyBytes(const void *rnd, size_t n, void *out) {
    int fd = open("/dev/urandom", O_RDONLY); if (fd < 0) return -1;
    size_t got = 0; while (got < n) { ssize_t r = read(fd, (char *)out + got, n - got); if (r <= 0) break; got += (size_t)r; }
    close(fd); return got == n ? 0 : -1;
}
const void *SecTaskCreateFromSelf(const void *a) { return NULL; }
/* the network is taken to be there */
const void *SCNetworkReachabilityCreateWithAddress(const void *a, const void *addr) { return (const void *)[NSObject new]; }
const void *SCNetworkReachabilityCreateWithName(const void *a, const char *n) { return (const void *)[NSObject new]; }
unsigned char SCNetworkReachabilityGetFlags(const void *r, uint32_t *f) { *f = 2; return 1; }   /* kSCNetworkReachabilityFlagsReachable */
unsigned char SCNetworkReachabilitySetCallback(const void *r, void *cb, void *ctx) { return 1; }
unsigned char SCNetworkReachabilitySetDispatchQueue(const void *r, void *q) { return 1; }

/* ---------- CoreFoundation: its strings, numbers and data are Foundation's objects ---------- */
typedef struct { long location, length; } AqRange;
CFIndex CFStringGetLength(CFStringRef s) { return (long)[(id)s length]; }
void CFStringGetCharacters(const void *s, AqRange r, unsigned short *b) { [(id)s getCharacters:b range:NSMakeRange((NSUInteger)r.location, (NSUInteger)r.length)]; }
const unsigned short *CFStringGetCharactersPtr(const void *s) { return NULL; }
uint32_t CFStringGetSystemEncoding(void) { return 0x08000100; }   /* UTF-8 */
long CFStringGetMaximumSizeForEncoding(long n, uint32_t e) { return e == 0x08000100 ? n * 3 : n * 4; }
const void *CFStringCreateCopy(const void *a, const void *s) { return (const void *)[(id)s copy]; }
const void *CFStringCreateWithCharacters(const void *a, const unsigned short *c, long n) { return (const void *)[[NSString alloc] initWithCharacters:c length:(NSUInteger)n]; }
const void *CFStringCreateWithCharactersNoCopy(const void *a, const unsigned short *c, long n, const void *d) { return CFStringCreateWithCharacters(a, c, n); }
unsigned char CFNumberGetValue(const void *v, long type, void *out) {
    NSNumber *n = (id)v;
    switch (type) {
    case 1: case 7: *(char *)out = (char)[n longLongValue]; break;
    case 2: case 8: *(short *)out = (short)[n longLongValue]; break;
    case 3: case 9: *(int *)out = (int)[n longLongValue]; break;
    case 4: case 10: case 11: case 14: case 15: *(long long *)out = [n longLongValue]; break;
    case 5: case 12: *(float *)out = [n floatValue]; break;
    case 6: case 13: case 16: *(double *)out = [n doubleValue]; break;
    default: return 0;
    }
    return 1;
}
const void *CFNumberCreate(const void *a, long type, const void *v) {
    switch (type) {
    case 1: case 7: return (const void *)[[NSNumber alloc] initWithLongLong:*(const signed char *)v];
    case 2: case 8: return (const void *)[[NSNumber alloc] initWithLongLong:*(const short *)v];
    case 3: case 9: return (const void *)[[NSNumber alloc] initWithLongLong:*(const int *)v];
    case 5: case 12: return (const void *)[[NSNumber alloc] initWithDouble:*(const float *)v];
    case 6: case 13: case 16: return (const void *)[[NSNumber alloc] initWithDouble:*(const double *)v];
    }
    return (const void *)[[NSNumber alloc] initWithLongLong:*(const long long *)v];
}
unsigned char CFNumberIsFloatType(const void *v) { const char *t = [(NSNumber *)v objCType]; return t && (*t == 'd' || *t == 'f'); }
void *CFDataCreateMutable(const void *a, long cap) { return (void *)[NSMutableData new]; }
void CFDataGetBytes(const void *d, AqRange r, void *b) { [(NSData *)d getBytes:b range:NSMakeRange((NSUInteger)r.location, (NSUInteger)r.length)]; }
void *CFBundleGetMainBundle(void) { return (void *)[NSBundle mainBundle]; }
void *CFBundleGetBundleWithIdentifier(const void *i) { return i ? (void *)[NSBundle bundleWithIdentifier:(id)i] : NULL; }
const void *CFBundleGetAllBundles(void) { return (const void *)[NSArray arrayWithObject:[NSBundle mainBundle]]; }
const void *CFBundleCopyBundleURL(void *b) { return b ? (const void *)[[NSURL fileURLWithPath:[(NSBundle *)b bundlePath]] retain] : NULL; }
const void *CFLocaleCopyCurrent(void) { return (const void *)[[NSLocale currentLocale] retain]; }
const void *CFLocaleGetIdentifier(const void *l) { return (const void *)[(NSLocale *)l localeIdentifier]; }
const void *CFLocaleGetValue(const void *l, const void *k) { return l && k ? (const void *)[(NSLocale *)l objectForKey:(id)k] : NULL; }
typedef struct { uint8_t b[16]; } AqUUIDBytes;
AqUUIDBytes CFUUIDGetUUIDBytes(const void *u) { AqUUIDBytes r; memset(&r, 0, sizeof r); [(NSUUID *)u getUUIDBytes:r.b]; return r; }

/* ---------- AppKit and Foundation methods ---------- */
@implementation NSDocumentController (Additions)
- (id)initWithCoder:(NSCoder *)c { return [self init]; }
- (void)encodeWithCoder:(NSCoder *)c {}
@end
@implementation NSView (Additions)
- (void)setCanDrawSubviewsIntoLayer:(BOOL)f {}
- (BOOL)canDrawSubviewsIntoLayer { return NO; }
@end
@implementation NSImage (Additions)
- (id)imageWithSymbolConfiguration:(id)c { return self; }
@end
@implementation NSFileHandle (Additions)
+ (id)fileHandleWithNullDevice { return [[[NSFileHandle alloc] initWithFileDescriptor:open("/dev/null", O_RDWR) closeOnDealloc:YES] autorelease]; }
@end
@implementation NSNumberFormatter (Additions)
- (void)setUsesSignificantDigits:(BOOL)f {}
@end
