/*
 * accent-paint: repaint MiracleOS's own pictures in the accent colour
 *
 * PLAIN ENGLISH
 *
 * One part of the MiracleOS symbol is drawn in the accent colour, which a person
 * can change. The boot screen can only show finished picture files, so when the
 * accent is not the standard one, those pictures have to be repainted first.
 * This small program does that. It runs in two places: inside the boot ramdisk,
 * just before the boot screen appears, and on the running system, for the
 * shutdown animation, the login screen and the About page.
 *
 * It is C, and small, because the boot ramdisk has no Python. It needs only
 * libpng, which the boot screen itself already brings along.
 *
 * HOW IT KNOWS WHAT TO REPAINT
 *
 * Next to every picture there is a MAP: a picture of the same size that says, for
 * every dot, how much of the accent is in it. Red is the upper shade, green the
 * lower shade, blue the plain accent, and black means "not accent at all".
 * branding/pour.mjs draws the maps from the same shapes as the pictures. So:
 *
 *     new dot = old dot + red   x (new upper shade - old upper shade)
 *                       + green x (new lower shade - old lower shade)
 *                       + blue  x (new accent      - old accent)
 *
 * which is exact, soft edges and glow included, because every part of the
 * drawing is mixed in that same straight-line way.
 *
 *     accent-paint --shades RRGGBB [light]          print the two shades
 *     accent-paint RRGGBB PICTURES MAPS OUT [light] repaint every mapped picture
 */
#define _GNU_SOURCE
#include <dirent.h>
#include <math.h>
#include <png.h>
#include <stdio.h>
#include <stdlib.h>
#include <string.h>
#include <sys/wait.h>
#include <unistd.h>

/* The accent the pictures in the image are drawn in. Also in branding/tokens.md. */
#define STANDARD "19B5A5"

typedef struct { double r, g, b; } rgb;

static int parse(const char *s, rgb *c) {
    if (*s == '#') s++;
    if (strlen(s) != 6 || strspn(s, "0123456789abcdefABCDEF") != 6) return 0;
    unsigned v = strtoul(s, NULL, 16);
    c->r = (v >> 16) / 255.0; c->g = ((v >> 8) & 255) / 255.0; c->b = (v & 255) / 255.0;
    return 1;
}
static double to_linear(double c) { return c <= .04045 ? c / 12.92 : pow((c + .055) / 1.055, 2.4); }
static double to_screen(double c) { return c <= .0031308 ? 12.92 * c : 1.055 * pow(c, 1 / 2.4) - .055; }
static double keep(double v, double lo, double hi) { return v < lo ? lo : v > hi ? hi : v; }

/* OKLCH: a way to write a colour as lightness, strength and hue, in which
 * "a bit lighter" looks like the same step for blue as it does for yellow. */
static void to_lch(rgb c, double *L, double *C, double *H) {
    double r = to_linear(c.r), g = to_linear(c.g), b = to_linear(c.b);
    double l = cbrt(.4122214708 * r + .5363325363 * g + .0514459929 * b);
    double m = cbrt(.2119034982 * r + .6806995451 * g + .1073969566 * b);
    double s = cbrt(.0883024619 * r + .2817188376 * g + .6299787005 * b);
    double A = 1.9779984951 * l - 2.428592205 * m + .4505937099 * s;
    double B = .0259040371 * l + .7827717662 * m - .808675766 * s;
    *L = .2104542553 * l + .793617785 * m - .0040720468 * s;
    *C = hypot(A, B);
    *H = atan2(B, A);
}
static rgb from_lch(double L, double C, double H) {
    for (;; C -= .002) {
        if (C < 0) C = 0;
        double A = C * cos(H), B = C * sin(H);
        double l = pow(L + .3963377774 * A + .2158037573 * B, 3);
        double m = pow(L - .1055613458 * A - .0638541728 * B, 3);
        double s = pow(L - .0894841775 * A - 1.291485548 * B, 3);
        double r = 4.0767416621 * l - 3.3077115913 * m + .2309699292 * s;
        double g = -1.2684380046 * l + 2.6097574011 * m - .3413193965 * s;
        double b = -.0041960863 * l - .7034186147 * m + 1.707614701 * s;
        int fits = r > -1e-4 && r < 1.0001 && g > -1e-4 && g < 1.0001 && b > -1e-4 && b < 1.0001;
        if (!fits && C > 0) continue; /* too strong for a screen: a little less */
        rgb c = { to_screen(keep(r, 0, 1)), to_screen(keep(g, 0, 1)), to_screen(keep(b, 0, 1)) };
        c.r = round(c.r * 255) / 255; c.g = round(c.g * 255) / 255; c.b = round(c.b * 255) / 255;
        return c;
    }
}

typedef struct { rgb top, bottom, plain; } shades;

/* One accent in, the shades the symbol is painted with out. A very dark or very
 * pale accent is brought towards the middle first: the symbol has to be seen. */
static shades work_out(rgb accent, int light) {
    double L, C, H;
    shades s;
    to_lch(accent, &L, &C, &H);
    if (light) {
        double l = keep(L - .06, .40, .62);
        s.top = from_lch(l, C * .95, H);
        s.bottom = from_lch(l - .15, C * .9, H);
    } else {
        L = keep(L, .55, .90);
        s.top = from_lch(fmin(.93, L + .12), C * .88, H);
        s.bottom = from_lch(L - .13, C * .95, H);
    }
    s.plain = accent;
    return s;
}

static png_bytep load(const char *path, png_uint_32 format, png_image *im) {
    memset(im, 0, sizeof *im);
    im->version = PNG_IMAGE_VERSION;
    if (!png_image_begin_read_from_file(im, path)) return NULL;
    im->format = format;
    png_bytep dots = malloc(PNG_IMAGE_SIZE(*im));
    if (dots && !png_image_finish_read(im, NULL, dots, 0, NULL)) { free(dots); dots = NULL; }
    return dots;
}

static int repaint(const char *in, const char *map, const char *out, shades a, shades b) {
    png_image pi, mi;
    png_bytep p = load(in, PNG_FORMAT_RGBA, &pi), m = load(map, PNG_FORMAT_RGB, &mi);
    int good = p && m && pi.width == mi.width && pi.height == mi.height;
    if (good) {
        double d[3][3] = {
            { b.top.r - a.top.r, b.top.g - a.top.g, b.top.b - a.top.b },
            { b.bottom.r - a.bottom.r, b.bottom.g - a.bottom.g, b.bottom.b - a.bottom.b },
            { b.plain.r - a.plain.r, b.plain.g - a.plain.g, b.plain.b - a.plain.b } };
        size_t n = (size_t)pi.width * pi.height;
        for (size_t i = 0; i < n; i++) {
            png_bytep q = p + 4 * i, w = m + 3 * i;
            if (!q[3] || !(w[0] | w[1] | w[2])) continue;
            for (int c = 0; c < 3; c++) {
                /* the map holds amounts already thinned by see-throughness,
                 * the picture does not, so divide that back out */
                double add = (w[0] * d[0][c] + w[1] * d[1][c] + w[2] * d[2][c]) * 255.0 / q[3];
                q[c] = (png_byte)lrint(keep(q[c] + add, 0, 255));
            }
        }
        pi.flags |= PNG_IMAGE_FLAG_FAST;
        good = png_image_write_to_file(&pi, out, 0, p, 0, NULL);
    }
    if (!good) fprintf(stderr, "accent-paint: could not repaint %s\n", in);
    free(p); free(m);
    return good;
}

static void print(rgb c) { printf("#%02X%02X%02X\n", (int)lrint(c.r * 255), (int)lrint(c.g * 255), (int)lrint(c.b * 255)); }

int main(int argc, char **argv) {
    rgb want, standard;
    int light = argc > 2 && !strcmp(argv[argc - 1], "light");
    parse(STANDARD, &standard);
    if (argc - light == 3 && !strcmp(argv[1], "--shades") && parse(argv[2], &want)) {
        shades s = work_out(want, light);
        print(s.top); print(s.bottom);
        return 0;
    }
    if (argc - light != 5 || !parse(argv[1], &want)) {
        fprintf(stderr, "usage: accent-paint RRGGBB PICTURES MAPS OUT [light]\n"
                        "       accent-paint --shades RRGGBB [light]\n");
        return 2;
    }
    shades a = work_out(standard, light), b = work_out(want, light);
    DIR *maps = opendir(argv[3]);
    if (!maps) { fprintf(stderr, "accent-paint: no maps in %s\n", argv[3]); return 1; }
    static char names[1000][256];
    int count = 0, failed = 0;
    for (struct dirent *e; (e = readdir(maps)) && count < 1000;) {
        size_t n = strlen(e->d_name);
        if (n > 4 && !strcmp(e->d_name + n - 4, ".png")) strcpy(names[count++], e->d_name);
    }
    closedir(maps);

    /* Shared out over the processor's cores: this runs while somebody is waiting
     * for the boot screen to appear. */
    long hands = sysconf(_SC_NPROCESSORS_ONLN);
    hands = hands < 1 ? 1 : hands > 8 ? 8 : hands;
    for (long h = 0; h < hands; h++) {
        pid_t child = fork();
        if (child > 0) continue;
        int bad = 0;
        for (int i = h; i < count; i += hands) {
            char in[4096], map[4096], out[4096], part[4096];
            snprintf(in, sizeof in, "%s/%s", argv[2], names[i]);
            snprintf(map, sizeof map, "%s/%s", argv[3], names[i]);
            snprintf(out, sizeof out, "%s/%s", argv[4], names[i]);
            snprintf(part, sizeof part, "%s/.%s.part", argv[4], names[i]);
            /* written beside it and then moved into place, so that a picture is
             * always either the old one or the whole new one */
            if (!repaint(in, map, part, a, b) || rename(part, out)) { remove(part); bad = 1; }
        }
        if (child == 0) _exit(bad);
        failed |= bad; /* no second process to be had: this one did the work */
    }
    for (int status; wait(&status) > 0;) failed |= status != 0;
    printf("accent-paint: %d pictures, %s\n", count, failed ? "NOT all repainted" : "all repainted");
    return failed || !count;
}
