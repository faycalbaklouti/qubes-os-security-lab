/*
 * Runs the backend path helper and the first lines of the device removal
 * function from the Xen libxl patch 0606 against a model of xenstore.
 * The libxl_dominfo in the model is only valid after libxl_dominfo_init(),
 * like stack memory that was never initialized, and GCSPRINTF() stops the
 * run when a %s argument is NULL, which is undefined behavior in C.
 *
 * Scenarios: read_fails read_fails_explicit_backend unparseable
 *            parse_ok fallback_path
 */
#include <stdio.h>
#include <stdlib.h>
#include <string.h>
#include <stdint.h>
#include <stdarg.h>

#define ERROR_FAIL (-3)
#define XBT_NULL 0

typedef struct libxl__gc { int unused; } libxl__gc;
typedef unsigned int libxl_domid;
typedef unsigned int xs_transaction_t;
typedef struct {
    uint32_t domid;
    libxl_domid backend_domid;
    int devid;
} libxl__device;
typedef struct {
    libxl__device *dev;
    int rc;
} libxl__ao_device;
#define DOMINFO_MAGIC 0x1d0f1d0fu
typedef struct { char *ssid_label; unsigned int magic; } libxl_dominfo;

static char *pool[16];
static int pool_used;

static char *GCSPRINTF(const char *fmt, ...)
{
    char buf[256];
    va_list ap;
    va_list check;
    const char *c;

    va_start(ap, fmt);
    va_copy(check, ap);
    for (c = fmt; *c; c++) {
        if (*c != '%')
            continue;
        c++;
        if (*c == 's') {
            if (!va_arg(check, const char *)) {
                printf("FAIL GCSPRINTF(\"%s\") got NULL for %%s\n", fmt);
                exit(1);
            }
        } else {
            (void)va_arg(check, int);
        }
    }
    va_end(check);
    vsnprintf(buf, sizeof(buf), fmt, ap);
    va_end(ap);
    free(pool[pool_used % 16]);
    pool[pool_used % 16] = strdup(buf);
    return pool[pool_used++ % 16];
}

static const char *xs_value;
static int xs_fails;

static char *libxl__device_libxl_path(libxl__gc *gc, libxl__device *device)
{
    (void)gc;
    return GCSPRINTF("/libxl/%u/device/vbd/%d", device->domid, device->devid);
}

static char *libxl__device_backend_path(libxl__gc *gc, libxl__device *device)
{
    (void)gc;
    return GCSPRINTF("/local/domain/0/backend/vbd/%u/%d", device->domid,
                     device->devid);
}

static int libxl__xs_read_checked(libxl__gc *gc, xs_transaction_t t,
                                  const char *path, const char **result)
{
    (void)gc;
    (void)t;
    (void)path;
    if (xs_fails)
        return ERROR_FAIL;
    *result = xs_value;
    return 0;
}

static int libxl__backendpath_parse_domid(libxl__gc *gc, const char *be_path,
                                          libxl_domid *domid_out)
{
    unsigned int domid;
    char delim;

    (void)gc;
    if (sscanf(be_path, "/local/domain/%u%c", &domid, &delim) != 2 ||
        delim != '/')
        return ERROR_FAIL;
    *domid_out = domid;
    return 0;
}

static void libxl_dominfo_init(libxl_dominfo *info)
{
    memset(info, 0, sizeof(*info));
    info->magic = DOMINFO_MAGIC;
}

static void libxl_dominfo_dispose(libxl_dominfo *info)
{
    if (info->magic != DOMINFO_MAGIC) {
        printf("FAIL libxl_dominfo_dispose() on a libxl_dominfo that was never initialized\n");
        exit(1);
    }
    free(info->ssid_label);
    memset(info, 0, sizeof(*info));
}

#include LIVE_PATH_FRAGMENT

static int remove_head(libxl__gc *gc, libxl__ao_device *aodev)
{
    xs_transaction_t t = 0;
    libxl_dominfo info;
    int rc = 0;

#include REMOVE_FRAGMENT
    (void)t;
    (void)state_path;
    (void)online_path;
    (void)state;
    (void)my_domid;
    (void)domid;
    libxl_dominfo_dispose(&info);
    return rc;

out:
    libxl_dominfo_dispose(&info);
    return rc;
}

int main(int argc, char **argv)
{
    const char *s = argc > 1 ? argv[1] : "";
    libxl__gc gc = { 0 };
    libxl__device dev = { 7, 0, 768 };
    libxl__ao_device aodev = { &dev, 0 };
    int rc;
    int ok;

    if (strcmp(s, "read_fails") == 0) {
        xs_fails = 1;
        rc = remove_head(&gc, &aodev);
        ok = rc == ERROR_FAIL;
    } else if (strcmp(s, "read_fails_explicit_backend") == 0) {
        xs_fails = 1;
        dev.backend_domid = 5;
        rc = remove_head(&gc, &aodev);
        ok = rc == ERROR_FAIL;
    } else if (strcmp(s, "unparseable") == 0) {
        xs_value = "not-a-backend-path";
        rc = remove_head(&gc, &aodev);
        ok = rc == ERROR_FAIL;
    } else if (strcmp(s, "parse_ok") == 0) {
        xs_value = "/local/domain/3/backend/vbd/7/768";
        rc = remove_head(&gc, &aodev);
        ok = rc == 0 && dev.backend_domid == 3;
    } else if (strcmp(s, "fallback_path") == 0) {
        xs_value = NULL;
        rc = remove_head(&gc, &aodev);
        ok = rc == 0 && dev.backend_domid == 0;
    } else {
        fprintf(stderr, "unknown scenario '%s'\n", s);
        return 2;
    }
    printf("%s %s (rc=%d backend_domid=%u)\n", ok ? "PASS" : "FAIL", s, rc,
           dev.backend_domid);
    for (int i = 0; i < 16; i++)
        free(pool[i]);
    return !ok;
}
