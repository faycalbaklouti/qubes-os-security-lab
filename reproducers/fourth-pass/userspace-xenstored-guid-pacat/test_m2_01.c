/* Built with a function extracted from the REAL upstream gui-daemon/xside.c.
 * verify_m2_01_real_source.py supplies the two .inc files from unmodified
 * upstream source and from the published patch; do not hand-write the fix. */
#include <assert.h>
#include <errno.h>
#include <stdio.h>
#include <stdlib.h>
#include <string.h>

typedef unsigned long Atom;
typedef int Bool;
#define False 0
#define None 0UL
#define XA_STRING 31UL
#define XA_ATOM 4UL
#define XA_CARDINAL 6UL
#define MAX_EXTRA_PROPS 10

typedef struct { int dummy; } Display;

struct extra_prop {
    char *raw_option;
    Atom prop;
    Atom type;
    int format;
    char *data;
    int nelements;
};

typedef struct {
    Display *display;
    struct extra_prop extra_props[MAX_EXTRA_PROPS];
} Ghandles;

static Atom XInternAtom(Display *d, const char *name, Bool only_if_exists) {
    (void)d; (void)name; (void)only_if_exists;
    return 100UL;
}

#ifdef USE_FIXED
#include "parse_cmdline_prop_fixed.inc"
#else
#include "parse_cmdline_prop_orig.inc"
#endif

int main(int argc, char **argv) {
    const char *opt = argc > 1 ? argv[1] : "TEST_PROP=c:1";
    const int many = strcmp(opt, "TEST_PROP=c:1,2,3,0x10") == 0;
    Display d = {0};
    Ghandles g = {0};
    long *v;

    if (strcmp(opt, "TEST_PROP=c:1") != 0 && !many)
        return 2;
    g.display = &d;
    g.extra_props[0].raw_option = strdup(opt);
    if (!g.extra_props[0].raw_option)
        return 2;
    fprintf(stderr, "[M2-01] sizeof(long)=%zu option=%s\n", sizeof(long), opt);
    parse_cmdline_prop(&g);
    v = (long *)g.extra_props[0].data;
    if (g.extra_props[0].raw_option != NULL || !v ||
        g.extra_props[0].prop != 100UL ||
        g.extra_props[0].type != XA_CARDINAL ||
        g.extra_props[0].format != 32 ||
        g.extra_props[0].nelements != (many ? 4 : 1) ||
        v[0] != 1 ||
        (many && (v[1] != 2 || v[2] != 3 || v[3] != 16))) {
        fprintf(stderr, "[M2-01] ERROR: parsed data did not match expected Xlib cardinal ABI\n");
        free(v);
        return 2;
    }
    fprintf(stderr, "[M2-01] PASS: nelements=%d first=%ld\n",
            g.extra_props[0].nelements, v[0]);
    free(v);
    return 0;
}
