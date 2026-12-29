#include "libxl_osdeps.h"
#undef SYSFS_PCI_DEV
#define SYSFS_PCI_DEV FAKE_SYSFS
#include "libxl_internal.h"
#include "libxl_arch.h"

#include <stdarg.h>
#include <ftw.h>

#define GUEST 5
#define STUB 6
#define ASLS_IGD 0x6c5a9000u
#define ASLS_ARC 0xca0a0000u

#define MAXCALLS 256
static char calls[MAXCALLS][112];
static int ncalls;
static int nerrlogs;
static char lasterr[256];

static void rec(const char *fmt, ...)
{
    va_list ap;

    assert(ncalls < MAXCALLS);
    va_start(ap, fmt);
    vsnprintf(calls[ncalls++], sizeof(calls[0]), fmt, ap);
    va_end(ap);
}

void libxl__log(libxl_ctx *ctx, xentoollog_level msglevel, int errnoval,
                const char *file, int line, const char *func,
                uint32_t domid, const char *fmt, ...)
{
    va_list ap;

    if (msglevel >= XTL_ERROR) {
        nerrlogs++;
        va_start(ap, fmt);
        vsnprintf(lasterr, sizeof(lasterr), fmt, ap);
        va_end(ap);
    }
}

static void *pool[4096];
static int npool;

void *libxl__zalloc(libxl__gc *gc, size_t size)
{
    void *p = calloc(1, size ? size : 1);

    assert(p && npool < 4096);
    pool[npool++] = p;
    return p;
}

char *libxl__sprintf(libxl__gc *gc, const char *fmt, ...)
{
    va_list ap;
    char *p;

    va_start(ap, fmt);
    assert(vasprintf(&p, fmt, ap) >= 0);
    va_end(ap);
    assert(npool < 4096);
    pool[npool++] = p;
    return p;
}

static void pool_free(void)
{
    while (npool)
        free(pool[--npool]);
}

bool libxl_defbool_val(libxl_defbool db)
{
    return db.val > 0;
}

void libxl_defbool_set(libxl_defbool *db, bool b)
{
    db->val = b ? 1 : -1;
}

static uint32_t stub_id;

int xc_domain_iomem_permission(xc_interface *xch, uint32_t domid,
                               unsigned long first_mfn, unsigned long nr_mfns,
                               uint8_t allow_access)
{
    rec("iomem dom=%u mfn=0x%lx n=0x%lx allow=%u", domid, first_mfn, nr_mfns,
        allow_access);
    return 0;
}

int xc_domain_ioport_permission(xc_interface *xch, uint32_t domid,
                                uint32_t first_port, uint32_t nr_ports,
                                uint32_t allow_access)
{
    rec("ioport dom=%u port=0x%x n=0x%x allow=%u", domid, first_port,
        nr_ports, allow_access);
    return 0;
}

int xc_domain_memory_mapping(xc_interface *xch, uint32_t domid,
                             unsigned long first_gfn, unsigned long first_mfn,
                             unsigned long nr_mfns, uint32_t add_mapping)
{
    rec("memmap dom=%u gfn=0x%lx mfn=0x%lx n=0x%lx add=%u", domid, first_gfn,
        first_mfn, nr_mfns, add_mapping);
    return 0;
}

int xc_deassign_device(xc_interface *xch, uint32_t domid,
                       uint32_t machine_sbdf)
{
    rec("deassign dom=%u sbdf=0x%x", domid, machine_sbdf);
    return 0;
}

int xc_physdev_unmap_pirq(xc_interface *xch, uint32_t domid, int pirq)
{
    rec("unmap_pirq dom=%u pirq=%d", domid, pirq);
    return 0;
}

int xc_domain_irq_permission(xc_interface *xch, uint32_t domid,
                             uint32_t pirq, bool allow_access)
{
    rec("irqperm dom=%u pirq=%u allow=%d", domid, pirq, allow_access);
    return 0;
}

int libxl_get_stubdom_id(libxl_ctx *ctx, int guest_domid)
{
    return guest_domid == GUEST ? (int)stub_id : 0;
}

int libxl_is_stubdom(libxl_ctx *ctx, uint32_t domid, uint32_t *target_domid)
{
    if (stub_id && domid == stub_id) {
        *target_domid = GUEST;
        return 1;
    }
    return 0;
}

void libxl__ev_qmp_dispose(libxl__gc *gc, libxl__ev_qmp *ev)
{
}

void libxl__ev_time_deregister(libxl__gc *gc, libxl__ev_time *ev)
{
}

libxl__gc *libxl__ao_inprogress_gc(libxl__ao *ao)
{
    return &ao->gc;
}

void libxl__prepare_ao_device(libxl__ao *ao, libxl__ao_device *aodev)
{
    memset(aodev, 0, sizeof(*aodev));
    aodev->ao = ao;
}

bool libxl__arch_local_domain_has_pirq_notion(libxl__gc *gc)
{
    return true;
}

int libxl__arch_hvm_unmap_gsi(libxl__gc *gc, uint32_t sbdf, uint32_t domid)
{
    return 0;
}

void libxl_device_pci_init(libxl_device_pci *p)
{
    memset(p, 0, sizeof(*p));
}

void libxl_device_pci_copy(libxl_ctx *ctx, libxl_device_pci *dst,
                           const libxl_device_pci *src)
{
    *dst = *src;
}

#include TYPES_INC

static void pci_remove_detached(libxl__egc *egc, pci_remove_state *prs,
                                int rc);

static int libxl__device_pci_reset(libxl__gc *gc, unsigned int domain,
                                   unsigned int bus, unsigned int dev,
                                   unsigned int func)
{
    rec("reset %04x:%02x:%02x.%x", domain, bus, dev, func);
    return 0;
}

static void pci_remove_done(libxl__egc *egc, pci_remove_state *prs, int rc)
{
    rec("done dom=%u rc=%d", prs->domid, rc);
}

static void pci_remove_stubdom_done(libxl__egc *egc, libxl__ao_device *aodev)
{
}

static void libxl__device_pci_remove_common(libxl__egc *egc, uint32_t domid,
                                            libxl_device_pci *pci, bool force,
                                            libxl__ao_device *aodev)
{
    pci_remove_state *prs = calloc(1, sizeof(*prs));

    prs->aodev = aodev;
    prs->domid = domid;
    prs->pci = *pci;
    prs->force = force;
    pci_remove_detached(egc, prs, 0);
    free(prs);
}

/*
 * Count the opens of a PCI config file made by the code under test, and let
 * a scenario make fseek() fail on it, which a regular file never does.
 */
static int config_opens;
static bool fail_seek;

static ssize_t cookie_read(void *cookie, char *buf, size_t size)
{
    return 0;
}

static int cookie_seek(void *cookie, off64_t *pos, int whence)
{
    errno = ESPIPE;
    return -1;
}

static int cookie_close(void *cookie)
{
    return 0;
}

static FILE *harness_fopen(const char *path, const char *mode)
{
    static const cookie_io_functions_t unseekable = {
        .read = cookie_read, .seek = cookie_seek, .close = cookie_close,
    };
    size_t n = strlen(path);

    if (n >= 7 && !strcmp(path + n - 7, "/config")) {
        config_opens++;
        if (fail_seek)
            return fopencookie(NULL, mode, unseekable);
    }
    return fopen(path, mode);
}

#define fopen harness_fopen
#include FUNCS_INC
#include GFX_INC
#undef fopen

static char *fsroot = FAKE_SYSFS;

static int rm_cb(const char *path, const struct stat *sb, int type,
                 struct FTW *ftw)
{
    return remove(path);
}

static void mkdir_p(const char *path)
{
    char tmp[512], *p;

    snprintf(tmp, sizeof(tmp), "%s", path);
    for (p = tmp + 1; *p; p++) {
        if (*p == '/') {
            *p = 0;
            assert(mkdir(tmp, 0755) == 0 || errno == EEXIST);
            *p = '/';
        }
    }
    assert(mkdir(tmp, 0755) == 0 || errno == EEXIST);
}

static void fs_reset(void)
{
    nftw(fsroot, rm_cb, 16, FTW_DEPTH | FTW_PHYS);
    mkdir_p(fsroot);
}

static void fs_write(const char *dir, const char *name, const void *data,
                     size_t len)
{
    char path[512];
    FILE *f;

    snprintf(path, sizeof(path), "%s/%s", dir, name);
    f = fopen(path, "w");
    assert(f);
    if (len)
        assert(fwrite(data, 1, len, f) == len);
    fclose(f);
}

static void fs_dev(int domain, int bus, int dev, int func, unsigned vendor,
                   unsigned device, unsigned cls, uint32_t asls,
                   size_t cfg_len)
{
    char dir[400], text[512];
    unsigned char cfg[256] = { 0 };
    int n;

    snprintf(dir, sizeof(dir), "%s/%04x:%02x:%02x.%x", fsroot, domain, bus, dev,
             func);
    assert(mkdir(dir, 0755) == 0);
    n = snprintf(text, sizeof(text), "0x%04x\n", vendor);
    fs_write(dir, "vendor", text, n);
    n = snprintf(text, sizeof(text), "0x%04x\n", device);
    fs_write(dir, "device", text, n);
    n = snprintf(text, sizeof(text), "0x%06x\n", cls);
    fs_write(dir, "class", text, n);
    memcpy(cfg + 0xfc, &asls, 4);
    if (cfg_len)
        fs_write(dir, "config", cfg, cfg_len);
    n = snprintf(text, sizeof(text),
                 "0x00000000e0000000 0x00000000e0ffffff 0x000000000004e200\n"
                 "0x0000000000000000 0x0000000000000000 0x0000000000000000\n"
                 "0x0000000000000000 0x0000000000000000 0x0000000000000000\n"
                 "0x0000000000000000 0x0000000000000000 0x0000000000000000\n"
                 "0x0000000000004000 0x000000000000403f 0x0000000000040101\n"
                 "0x0000000000000000 0x0000000000000000 0x0000000000000000\n"
                 "0x0000000000000000 0x0000000000000000 0x0000000000000000\n");
    fs_write(dir, "resource", text, n);
    fs_write(dir, "irq", "0\n", 2);
}

static void fs_igd(unsigned cls, size_t cfg_len)
{
    fs_dev(0, 0, 2, 0, 0x8086, 0xa788, cls, ASLS_IGD, cfg_len);
}

static void fs_arc(unsigned cls)
{
    fs_dev(0, 3, 0, 0, 0x8086, 0x56a0, cls, ASLS_ARC, 256);
}

/* The IGD with another value in its OpRegion register */
static void fs_igd_asls(uint32_t asls)
{
    fs_dev(0, 0, 2, 0, 0x8086, 0xa788, 0x030000, asls, 256);
}

/*
 * Not an IGD, but at its address: on a host without one anything can sit at
 * 0000:00:02.0. cfg_fc is what its config space holds at offset 0xfc.
 */
static void fs_other_at_igd(unsigned vendor, unsigned device, unsigned cls,
                            uint32_t cfg_fc)
{
    fs_dev(0, 0, 2, 0, vendor, device, cls, cfg_fc, 256);
}

struct bdf {
    int domain, bus, dev, func;
};

static libxl_ctx ctx;

static void begin(uint32_t stub)
{
    ncalls = 0;
    nerrlogs = 0;
    config_opens = 0;
    fail_seek = false;
    lasterr[0] = 0;
    stub_id = stub;
    fs_reset();
}

static libxl_domain_config *mkcfg(const struct bdf *b, int n, bool gfx)
{
    libxl_domain_config *d = calloc(1, sizeof(*d));
    int i;

    d->pcidevs = calloc(n, sizeof(*d->pcidevs));
    d->num_pcidevs = n;
    for (i = 0; i < n; i++) {
        d->pcidevs[i].domain = b[i].domain;
        d->pcidevs[i].bus = b[i].bus;
        d->pcidevs[i].dev = b[i].dev;
        d->pcidevs[i].func = b[i].func;
    }
    libxl_defbool_set(&d->b_info.u.hvm.gfx_passthru, gfx);
    return d;
}

static void freecfg(libxl_domain_config *d)
{
    free(d->pcidevs);
    free(d);
}

static libxl__gc gcbuf = { .owner = &ctx };

static int has(const char *s)
{
    int i;

    for (i = 0; i < ncalls; i++)
        if (!strcmp(calls[i], s))
            return 1;
    return 0;
}

static int count_like(const char *sub)
{
    int i, c = 0;

    for (i = 0; i < ncalls; i++)
        if (strstr(calls[i], sub))
            c++;
    return c;
}

static int seq_equal(const char **want, int n)
{
    int i;

    if (ncalls != n)
        return 0;
    for (i = 0; i < n; i++)
        if (strcmp(calls[i], want[i]))
            return 0;
    return 1;
}

static int failures;
static int verbose;

static void result(const char *name, int ok, const char *why)
{
    int i;

    if (!ok)
        failures++;
    printf("RESULT %-30s %s%s%s\n", name, ok ? "PASS" : "FAIL",
           ok ? "" : "  ", ok ? "" : why);
    if (verbose || !ok)
        for (i = 0; i < ncalls; i++)
            printf("   call[%d] %s\n", i, calls[i]);
}

#ifdef UPSTREAM
static const char *igd_grant_seq[] = {
    "iomem dom=6 mfn=0xa0 n=0x20 allow=1",
    "iomem dom=5 mfn=0xa0 n=0x20 allow=1",
};
static const char *igd_grant_seq_nostub[] = {
    "iomem dom=0 mfn=0xa0 n=0x20 allow=1",
    "iomem dom=5 mfn=0xa0 n=0x20 allow=1",
};
#else
static const char *igd_grant_seq[] = {
    "iomem dom=6 mfn=0xa0 n=0x20 allow=1",
    "iomem dom=5 mfn=0xa0 n=0x20 allow=1",
    "memmap dom=6 gfn=0xc0 mfn=0xc0 n=0x20 add=1",
    "ioport dom=6 port=0x3b0 n=0xc allow=1",
    "ioport dom=5 port=0x3b0 n=0xc allow=1",
    "ioport dom=6 port=0x3c0 n=0x20 allow=1",
    "ioport dom=5 port=0x3c0 n=0x20 allow=1",
    "iomem dom=6 mfn=0x6c5a9 n=0x3 allow=1",
    "iomem dom=5 mfn=0x6c5a9 n=0x3 allow=1",
};
static const char *igd_grant_seq_nostub[] = {
    "iomem dom=0 mfn=0xa0 n=0x20 allow=1",
    "iomem dom=5 mfn=0xa0 n=0x20 allow=1",
    "memmap dom=0 gfn=0xc0 mfn=0xc0 n=0x20 add=1",
    "ioport dom=0 port=0x3b0 n=0xc allow=1",
    "ioport dom=5 port=0x3b0 n=0xc allow=1",
    "ioport dom=0 port=0x3c0 n=0x20 allow=1",
    "ioport dom=5 port=0x3c0 n=0x20 allow=1",
    "iomem dom=0 mfn=0x6c5a9 n=0x3 allow=1",
    "iomem dom=5 mfn=0x6c5a9 n=0x3 allow=1",
};
/* The IGD has no OpRegion: everything but the last two lines */
static const char *igd_grant_seq_no_opregion[] = {
    "iomem dom=6 mfn=0xa0 n=0x20 allow=1",
    "iomem dom=5 mfn=0xa0 n=0x20 allow=1",
    "memmap dom=6 gfn=0xc0 mfn=0xc0 n=0x20 add=1",
    "ioport dom=6 port=0x3b0 n=0xc allow=1",
    "ioport dom=5 port=0x3b0 n=0xc allow=1",
    "ioport dom=6 port=0x3c0 n=0x20 allow=1",
    "ioport dom=5 port=0x3c0 n=0x20 allow=1",
};
#endif
#define NSEQ(a) ((int)(sizeof(a) / sizeof((a)[0])))

static void detect(const char *name, const struct bdf *b, int n, int expect)
{
    libxl_domain_config *d = mkcfg(b, n, false);
    bool got = libxl__is_igd_vga_passthru(&gcbuf, d);

    result(name, got == expect, got ? "treated as IGD" : "not treated as IGD");
    freecfg(d);
    pool_free();
}

static void kind(const char *name, const struct bdf *b, int n,
                 enum libxl_gfx_passthru_kind expect)
{
    libxl_domain_config *d = mkcfg(b, n, false);
    enum libxl_gfx_passthru_kind got = libxl__detect_gfx_passthru_kind(&gcbuf, d);

    result(name, got == expect,
           got == LIBXL_GFX_PASSTHRU_KIND_IGD ? "gfx_passthru kind detected as IGD"
                                              : "no gfx_passthru kind detected");
    freecfg(d);
    pool_free();
}

static void grant_none(const char *name, const struct bdf *b, int n)
{
    libxl_domain_config *d = mkcfg(b, n, true);
    int ret = libxl__grant_vga_iomem_permission(&gcbuf, GUEST, d);
    char why[96];

    snprintf(why, sizeof(why), "ret=%d, %d grants issued", ret, ncalls);
    result(name, ret == 0 && ncalls == 0, why);
    freecfg(d);
    pool_free();
}

static void grant_golden(const char *name, const struct bdf *b, int n,
                         const char **want, int nwant)
{
    libxl_domain_config *d = mkcfg(b, n, true);
    int ret = libxl__grant_vga_iomem_permission(&gcbuf, GUEST, d);

    result(name, ret == 0 && seq_equal(want, nwant),
           "grant sequence differs from the legitimate IGD sequence");
    freecfg(d);
    pool_free();
}

#ifndef UPSTREAM
/* Grant for an IGD whose OpRegion register holds no address */
static void grant_no_opregion(const char *name, const struct bdf *b, int n)
{
    libxl_domain_config *d = mkcfg(b, n, true);
    int ret = libxl__grant_vga_iomem_permission(&gcbuf, GUEST, d);
    char why[112];

    snprintf(why, sizeof(why), "ret=%d, %d OpRegion-sized grants, %d errors",
             ret, count_like("n=0x3 "), nerrlogs);
    result(name, ret == 0 && nerrlogs == 0 &&
                 seq_equal(igd_grant_seq_no_opregion,
                           NSEQ(igd_grant_seq_no_opregion)), why);
    freecfg(d);
    pool_free();
}
#endif

static libxl__ao ao;
static libxl__egc egc;
static libxl__ao_device aodev;

static void detach(const char *name, const struct bdf *b, bool force, int rc,
                   int (*check)(void))
{
    pci_remove_state *prs = calloc(1, sizeof(*prs));

    memset(&ao, 0, sizeof(ao));
    memset(&egc, 0, sizeof(egc));
    memset(&aodev, 0, sizeof(aodev));
    ao.gc.owner = &ctx;
    egc.gc.owner = &ctx;
    aodev.ao = &ao;
    prs->aodev = &aodev;
    prs->domid = GUEST;
    prs->pci.domain = b->domain;
    prs->pci.bus = b->bus;
    prs->pci.dev = b->dev;
    prs->pci.func = b->func;
    prs->force = force;
    prs->hvm = true;
    pci_remove_detached(&egc, prs, rc);
    result(name, check(), "unexpected revocations");
    free(prs);
    pool_free();
}

static int vga_revoked_for(int dom)
{
    char s[112];
    int ok = 1;

    snprintf(s, sizeof(s), "iomem dom=%d mfn=0xa0 n=0x20 allow=0", dom);
    ok &= has(s);
#ifndef UPSTREAM
    snprintf(s, sizeof(s), "ioport dom=%d port=0x3b0 n=0xc allow=0", dom);
    ok &= has(s);
    snprintf(s, sizeof(s), "ioport dom=%d port=0x3c0 n=0x20 allow=0", dom);
    ok &= has(s);
#endif
    return ok;
}

static int igd_revoked_for(int dom)
{
    int ok = vga_revoked_for(dom);
#ifndef UPSTREAM
    char s[112];

    snprintf(s, sizeof(s), "iomem dom=%d mfn=0x6c5a9 n=0x3 allow=0", dom);
    ok &= has(s);
#endif
    return ok;
}

static int bars_revoked_for(int dom)
{
    char s[112];
    int ok;

    snprintf(s, sizeof(s), "iomem dom=%d mfn=0xe0000 n=0x1000 allow=0", dom);
    ok = has(s);
    snprintf(s, sizeof(s), "ioport dom=%d port=0x4000 n=0x40 allow=0", dom);
    return ok && has(s);
}

static int no_dom0_revoke(void)
{
    int i;

    for (i = 0; i < ncalls; i++)
        if (strstr(calls[i], "dom=0 ") && strstr(calls[i], "allow=0"))
            return 0;
    return 1;
}

static int chk_igd_with_stub(void)
{
    return bars_revoked_for(GUEST) && bars_revoked_for(STUB) &&
           igd_revoked_for(GUEST) && igd_revoked_for(STUB) &&
           no_dom0_revoke();
}

static int chk_igd_nostub(void)
{
    return bars_revoked_for(GUEST) && igd_revoked_for(GUEST) &&
           no_dom0_revoke();
}

static int chk_arc(void)
{
    return bars_revoked_for(GUEST) && bars_revoked_for(STUB) &&
           count_like("mfn=0xa0 ") == 0 && count_like("port=0x3b0") == 0 &&
           count_like("port=0x3c0") == 0 && count_like("mfn=0x6c5a9") == 0 &&
           count_like("mfn=0xca0a0") == 0;
}

static int chk_vga_ports_revoked_no_opregion(void)
{
    char s[112];

    snprintf(s, sizeof(s), "iomem dom=%d mfn=0xa0 n=0x20 allow=0", STUB);
    return has("iomem dom=5 mfn=0xa0 n=0x20 allow=0") && has(s) &&
           count_like("n=0x3 allow=0") == 0 && nerrlogs > 0;
}

/*
 * Something that is not the IGD sits at its address: only its BARs go. The
 * VGA ranges and the OpRegion stay alone and its config space is not even
 * opened, which is where the bogus OpRegion address would come from.
 */
static int chk_only_bars(void)
{
    return bars_revoked_for(GUEST) && bars_revoked_for(STUB) &&
           count_like("mfn=0xa0 ") == 0 && count_like("port=0x3b0") == 0 &&
           count_like("port=0x3c0") == 0 && count_like("n=0x3 ") == 0 &&
           config_opens == 0 && nerrlogs == 0 && no_dom0_revoke();
}

/* The IGD has no OpRegion address: VGA ranges go, no page of memory else */
static int chk_igd_no_opregion(void)
{
    return bars_revoked_for(GUEST) && bars_revoked_for(STUB) &&
           vga_revoked_for(GUEST) && vga_revoked_for(STUB) &&
           count_like("n=0x3 ") == 0 && nerrlogs == 0 && no_dom0_revoke();
}

static int chk_nothing(void)
{
    return ncalls == 1 && !strncmp(calls[0], "done dom=5", 10);
}

int main(int argc, char **argv)
{
    static const struct bdf arc = { 0, 3, 0, 0 };
    static const struct bdf igd = { 0, 0, 2, 0 };
    static const struct bdf igd_vf = { 0, 0, 2, 1 };
    static const struct bdf seg1 = { 1, 0, 2, 0 };
    struct bdf igd_arc[2] = { { 0, 3, 0, 0 }, { 0, 0, 2, 0 } };

    setvbuf(stdout, NULL, _IOLBF, 0);
    verbose = argc > 1 && !strcmp(argv[1], "-v");
    ctx.xch = (xc_interface *)0x1;

    begin(STUB);
    fs_arc(0x030000);
    detect("detect_arc_vga_not_igd", &arc, 1, 0);
    begin(STUB);
    fs_arc(0x038000);
    detect("detect_arc_display_not_igd", &arc, 1, 0);
    begin(STUB);
    fs_igd(0x030000, 256);
    detect("detect_igd_vga", &igd, 1, 1);
    begin(STUB);
    fs_igd(0x038000, 256);
    detect("detect_igd_display", &igd, 1, 1);
    begin(STUB);
    fs_dev(0, 0, 2, 1, 0x8086, 0xa788, 0x030000, 0, 256);
    detect("detect_igd_vf_not_igd", &igd_vf, 1, 0);
    begin(STUB);
    fs_dev(1, 0, 2, 0, 0x8086, 0xa788, 0x030000, 0, 256);
    detect("detect_segment1_not_igd", &seg1, 1, 0);

    begin(STUB);
    fs_arc(0x030000);
    kind("auto_gfx_arc_vga_stays_off", &arc, 1, LIBXL_GFX_PASSTHRU_KIND_DEFAULT);
    begin(STUB);
    fs_arc(0x038000);
    kind("auto_gfx_arc_display_stays_off", &arc, 1,
         LIBXL_GFX_PASSTHRU_KIND_DEFAULT);
    begin(STUB);
    fs_igd(0x038000, 256);
    kind("auto_gfx_igd_enabled", &igd, 1, LIBXL_GFX_PASSTHRU_KIND_IGD);
    begin(STUB);
    fs_dev(1, 0, 2, 0, 0x8086, 0xa788, 0x030000, 0, 256);
    kind("auto_gfx_segment1_stays_off", &seg1, 1,
         LIBXL_GFX_PASSTHRU_KIND_DEFAULT);

    begin(STUB);
    fs_arc(0x030000);
    grant_none("grant_arc_vga_gives_nothing", &arc, 1);
    begin(STUB);
    fs_arc(0x038000);
    grant_none("grant_arc_display_gives_nothing", &arc, 1);
    begin(STUB);
    fs_igd(0x030000, 256);
    fs_dev(1, 0, 2, 0, 0x8086, 0xa788, 0x030000, 0, 256);
    grant_none("grant_segment1_gives_nothing", &seg1, 1);

    begin(STUB);
    fs_igd(0x030000, 256);
    grant_golden("grant_igd_vga_unchanged", &igd, 1, igd_grant_seq,
                 NSEQ(igd_grant_seq));
#ifndef UPSTREAM
    begin(STUB);
    fs_igd(0x038000, 256);
    grant_golden("grant_igd_display_unchanged", &igd, 1, igd_grant_seq,
                 NSEQ(igd_grant_seq));
#endif
    begin(STUB);
    fs_igd(0x030000, 256);
    fs_arc(0x030000);
    grant_golden("grant_igd_plus_arc_unchanged", igd_arc, 2, igd_grant_seq,
                 NSEQ(igd_grant_seq));
    begin(0);
    fs_igd(0x030000, 256);
    grant_golden("grant_igd_nostub_unchanged", &igd, 1, igd_grant_seq_nostub,
                 NSEQ(igd_grant_seq_nostub));

#ifndef UPSTREAM
    begin(STUB);
    fs_igd(0x030000, 0x80);
    {
        libxl_domain_config *d = mkcfg(&igd, 1, true);
        int ret = libxl__grant_vga_iomem_permission(&gcbuf, GUEST, d);
        char why[96];

        snprintf(why, sizeof(why),
                 "ret=%d, opregion granted from an unread register", ret);
        result("grant_short_config_rejected",
               ret < 0 && count_like("n=0x3 allow=1") == 0, why);
        freecfg(d);
        pool_free();
    }
#endif

    begin(STUB);
    fs_igd(0x030000, 256);
    detach("detach_igd_revokes_dom_and_stub", &igd, false, 0, chk_igd_with_stub);
    begin(STUB);
    fs_igd(0x030000, 256);
    fs_arc(0x030000);
    detach("detach_arc_leaves_igd_alone", &arc, false, 0, chk_arc);
    begin(0);
    fs_igd(0x030000, 256);
    detach("detach_igd_nostub_never_dom0", &igd, false, 0, chk_igd_nostub);
#ifndef UPSTREAM
    begin(STUB);
    fs_igd(0x030000, 0);
    detach("detach_igd_unreadable_config", &igd, false, 0,
           chk_vga_ports_revoked_no_opregion);
#endif
    begin(STUB);
    fs_igd(0x030000, 256);
    detach("detach_failed_not_forced_noop", &igd, false, -1, chk_nothing);
    begin(STUB);
    fs_igd(0x030000, 256);
    detach("detach_failed_forced_revokes", &igd, true, -1, chk_igd_with_stub);

    /*
     * Second revision: on a host without an IGD anything can sit at
     * 0000:00:02.0 (a QEMU PCIe root port on the VM that builds this), and
     * an OpRegion register can hold no address.
     */
    begin(STUB);
    fs_other_at_igd(0x1234, 0x1111, 0x030000, 0);
    detect("detect_nonintel_vga_at_igd_bdf", &igd, 1, 0);
    begin(STUB);
    fs_dev(0, 0, 2, 0, 0x8086, 0xffff, 0x030000, 0, 256);
    detect("detect_igd_device_ffff_not_igd", &igd, 1, 0);

    begin(STUB);
    fs_other_at_igd(0x1234, 0x1111, 0x030000, ASLS_ARC);
    grant_none("grant_nonintel_vga_at_igd_bdf", &igd, 1);

    begin(STUB);
    fs_other_at_igd(0x1af4, 0x1004, 0x010000, 0x12345000u);
    detach("detach_virtio_at_igd_bdf_only_bars", &igd, false, 0, chk_only_bars);
    begin(STUB);
    fs_other_at_igd(0x1b36, 0x000c, 0x060400, 0);
    detach("detach_rootport_at_igd_bdf_only_bars", &igd, false, 0,
           chk_only_bars);
    begin(STUB);
    fs_other_at_igd(0x8086, 0x10d3, 0x020000, 0x12345000u);
    detach("detach_intel_nic_at_igd_bdf_only_bars", &igd, false, 0,
           chk_only_bars);
    begin(STUB);
    fs_other_at_igd(0x1234, 0x1111, 0x030000, ASLS_ARC);
    detach("detach_nonintel_vga_at_igd_bdf_only_bars", &igd, false, 0,
           chk_only_bars);

#ifndef UPSTREAM
    begin(STUB);
    fs_igd_asls(0);
    grant_no_opregion("grant_asls_zero_skips_opregion", &igd, 1);
    begin(STUB);
    fs_igd_asls(0xffffffffu);
    grant_no_opregion("grant_asls_allones_skips_opregion", &igd, 1);
    begin(STUB);
    fs_igd_asls(0);
    detach("detach_asls_zero_skips_opregion", &igd, false, 0,
           chk_igd_no_opregion);
    begin(STUB);
    fs_igd_asls(0xffffffffu);
    detach("detach_asls_allones_skips_opregion", &igd, false, 0,
           chk_igd_no_opregion);

    begin(STUB);
    fs_igd(0x030000, 256);
    fail_seek = true;
    {
        libxl_domain_config *d = mkcfg(&igd, 1, true);
        int ret = libxl__grant_vga_iomem_permission(&gcbuf, GUEST, d);
        char why[96];

        snprintf(why, sizeof(why), "ret=%d, expected ERROR_FAIL (%d)", ret,
                 ERROR_FAIL);
        result("grant_seek_failure_error_fail",
               ret == ERROR_FAIL && count_like("n=0x3 allow=1") == 0 &&
               nerrlogs > 0, why);
        freecfg(d);
        pool_free();
    }
#endif

    printf("SUMMARY failures=%d\n", failures);
    return failures ? 1 : 0;
}
