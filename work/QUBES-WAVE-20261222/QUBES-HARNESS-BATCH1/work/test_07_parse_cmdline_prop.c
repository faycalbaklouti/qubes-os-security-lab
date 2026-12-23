#define _GNU_SOURCE
#include <assert.h>
#include <errno.h>
#include <stdio.h>
#include <stdlib.h>
#include <string.h>

typedef unsigned long Atom;
typedef void Display;
#define None 0UL
#define False 0
#define XA_STRING 31UL
#define XA_ATOM 4UL
#define XA_CARDINAL 6UL
#define MAX_EXTRA_PROPS 10

static Atom XInternAtom(Display *d, const char *name, int only_if_exists) {
    (void)d; (void)name; (void)only_if_exists;
    return 42UL;
}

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

#line 4645 "<lanes>/qubeswave/trees/r44/qubes-gui-daemon/gui-daemon/xside.c"
static void parse_cmdline_prop(Ghandles *g) {
    int prop_num;
    char *name, *type, *value;

    for (prop_num = 0; prop_num < MAX_EXTRA_PROPS; prop_num++) {
        if (!g->extra_props[prop_num].raw_option)
            continue;

        name = strtok(g->extra_props[prop_num].raw_option, "=");
        type = strtok(NULL, ":");
        value = strtok(NULL, "");

        if (!name || !type || !value) {
            fprintf(stderr, "Invalid -p argument format: should be PROP_NAME=TYPE:VALUE\n");
            exit(1);
        }

        g->extra_props[prop_num].prop = XInternAtom(g->display, name, False);
        if (g->extra_props[prop_num].prop == None) {
            fprintf(stderr, "Failed to get %s atom\n", name);
            exit(1);
        }
        if (strcmp(type, "s") == 0) {
            g->extra_props[prop_num].type = XA_STRING;
            g->extra_props[prop_num].format = 8;
            g->extra_props[prop_num].data = strdup(value);
            g->extra_props[prop_num].nelements = strlen(value);
        } else if (strcmp(type, "a") == 0) {
            Atom value_a;
            g->extra_props[prop_num].type = XA_ATOM;
            g->extra_props[prop_num].format = 32;
            g->extra_props[prop_num].data = malloc(sizeof(Atom));
            value_a = XInternAtom(g->display, value, False);
            if (value_a == None) {
                fprintf(stderr, "Failed to get %s atom\n", value);
                exit(1);
            }
            *(Atom*)g->extra_props[prop_num].data = value_a;
            g->extra_props[prop_num].nelements = 1;
        } else if (strcmp(type, "c") == 0) {
            char *value_tok;
            long *value_c;
            int nelements, i;

            nelements = 1;
            for (i = 0; value[i] != '\0'; i++)
                if (value[i] == ',')
                    nelements++;

            value_c = malloc(nelements * 4);
            if (!value_c) {
                fprintf(stderr, "Out of memory\n");
                exit(1);
            }
            i = 0;
            while ((value_tok = strtok(value, ","))) {
                errno = 0;
                value_c[i] = strtoul(value_tok, NULL, 0);
                if (errno) {
                    perror("strtoul");
                    exit(1);
                }
                i++;
                value = NULL;
            }
            assert(i == nelements);
            g->extra_props[prop_num].type = XA_CARDINAL;
            g->extra_props[prop_num].format = 32;
            g->extra_props[prop_num].data = (char*)value_c;
            g->extra_props[prop_num].nelements = nelements;
        } else {
            fprintf(stderr, "Unsupported -p format: %s\n", type);
            exit(1);
        }
        free(g->extra_props[prop_num].raw_option);
        g->extra_props[prop_num].raw_option = NULL;
    }
}


int main(int argc, char **argv) {
    const char *mode = (argc > 1) ? argv[1] : "overflow";
    Ghandles g;
    memset(&g, 0, sizeof(g));
    if (strcmp(mode, "overflow") == 0) {
        printf("sizeof(long)=%zu (LP64 allocates nelements*4 = 4 bytes for 1 element, writes 8 bytes!)\n", sizeof(long));
        g.extra_props[0].raw_option = strdup("_TEST=c:1");
        parse_cmdline_prop(&g);
        printf("UNEXPECTED: overflow did not trigger ASan\n");
        free(g.extra_props[0].data);
    } else if (strcmp(mode, "empty") == 0) {
        g.extra_props[0].raw_option = strdup("_TEST=c:1,,2");
        parse_cmdline_prop(&g);
        printf("UNEXPECTED: empty token did not assert\n");
    }
    return 0;
}
