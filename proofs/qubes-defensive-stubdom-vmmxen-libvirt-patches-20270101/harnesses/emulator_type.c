/*
 * Runs the emulator type parsing lines of the libvirt stubdomain patch
 * (0003) against a small model of the surrounding parser: an autofree
 * string, a parsed definition that is freed when the parser returns
 * NULL, and an error report that reads its arguments. The emulator type is
 * the unsigned enum that GCC makes of the real declaration, whose first
 * value is 0, so a test for a negative value on the field is dead code.
 *
 * Scenarios: valid, unknown, later
 */
#include <stdio.h>
#include <stdlib.h>
#include <string.h>
#include <stdarg.h>

typedef enum {
    VIR_DOMAIN_EMULATOR_TYPE_DEFAULT,
    VIR_DOMAIN_EMULATOR_TYPE_STUBDOM,

    VIR_DOMAIN_EMULATOR_TYPE_LAST
} virDomainEmulatorType;

typedef struct {
    char *emulator;
    virDomainEmulatorType emulator_type;
    char *emulator_cmdline;
} virDomainDef;

#define g_free(p) free(p)
#define VIR_FREE(p) do { free(p); (p) = NULL; } while (0)
#define _(s) s
#define VIR_ERR_CONFIG_UNSUPPORTED 1

static void autofree_cleanup(void *p)
{
    free(*(void **)p);
}
#define g_autofree __attribute__((cleanup(autofree_cleanup)))

static void def_cleanup(virDomainDef **p)
{
    if (*p) {
        free((*p)->emulator);
        free((*p)->emulator_cmdline);
        free(*p);
    }
}

static const char *type_attr;
static const char *cmdline_attr;
static char last_error[256];

static char *virXPathString(const char *xpath, void *ctxt)
{
    const char *value = NULL;

    (void)ctxt;
    if (strstr(xpath, "emulator[1]"))
        value = "/usr/bin/qemu";
    else if (strstr(xpath, "video"))
        value = "vga";
    else if (strstr(xpath, "@type"))
        value = type_attr;
    else if (strstr(xpath, "@cmdline"))
        value = cmdline_attr;
    return value ? strdup(value) : NULL;
}

static int virDomainEmulatorTypeTypeFromString(const char *s)
{
    if (strcmp(s, "qemu") == 0)
        return 0;
    if (strcmp(s, "stubdom") == 0)
        return 1;
    return -1;
}

/* Every report in the parser lines under test has one string argument. */
static void virReportError(int code, const char *fmt, ...)
{
    va_list ap;
    va_list copy;

    (void)code;
    va_start(ap, fmt);
    va_copy(copy, ap);
    /* Read the argument on its own so a freed string is caught here. */
    if (strlen(va_arg(copy, const char *)) > sizeof(last_error))
        abort();
    va_end(copy);
    vsnprintf(last_error, sizeof(last_error), fmt, ap);
    va_end(ap);
}

/* The parser after the emulator lines: another check that can fail. */
static virDomainDef *parse_emulator(int later_check_fails)
{
    g_autofree char *tmp = NULL;
    virDomainDef *def __attribute__((cleanup(def_cleanup))) = calloc(1, sizeof(*def));
    void *ctxt = NULL;
    virDomainDef *ret;

#include EMULATOR_FRAGMENT

    if (later_check_fails)
        return NULL;

    /* Later parser steps reuse the variable for other attributes. */
    tmp = virXPathString("string(./devices/video/@model)", ctxt);
    ret = def;
    def = NULL;
    return ret;
}

int main(int argc, char **argv)
{
    const char *scenario = argc > 1 ? argv[1] : "";
    virDomainDef *def;
    int rc = 1;

    if (strcmp(scenario, "valid") == 0) {
        type_attr = "stubdom";
        cmdline_attr = "console=hvc0";
        def = parse_emulator(0);
        rc = !(def && def->emulator_type == 1 && last_error[0] == '\0' &&
               strcmp(def->emulator_cmdline, "console=hvc0") == 0);
        if (def)
            def_cleanup(&def);
    } else if (strcmp(scenario, "unknown") == 0) {
        type_attr = "bogus";
        def = parse_emulator(0);
        rc = !(def == NULL && strstr(last_error, "'bogus'"));
        if (def)
            def_cleanup(&def);
    } else if (strcmp(scenario, "later") == 0) {
        type_attr = "stubdom";
        def = parse_emulator(1);
        rc = def != NULL;
    } else {
        fprintf(stderr, "unknown scenario '%s'\n", scenario);
        return 2;
    }
    printf("%s %s (error: '%s')\n", rc ? "FAIL" : "PASS", scenario, last_error);
    return rc;
}
