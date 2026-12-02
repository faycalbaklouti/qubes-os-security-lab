#include <stdio.h>
#include <stdlib.h>
#include <string.h>
#include <errno.h>
#include <assert.h>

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
    const char *opt = (argc > 1) ? argv[1] : "TEST_PROP=c:1";
    Display d = {0};
    Ghandles g;
    memset(&g, 0, sizeof(g));
    g.display = &d;
    g.extra_props[0].raw_option = strdup(opt);
    fprintf(stderr, "[M2-01] sizeof(long)=%zu, testing option: %s\n", sizeof(long), opt);
    parse_cmdline_prop(&g);
    fprintf(stderr, "[M2-01] PASS: nelements=%d, first=%ld\n",
            g.extra_props[0].nelements, ((long *)g.extra_props[0].data)[0]);
    free(g.extra_props[0].data);
    return 0;
}
