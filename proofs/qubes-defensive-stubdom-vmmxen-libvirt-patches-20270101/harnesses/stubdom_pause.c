/*
 * Runs the suspend and resume lines of the libvirt pause patch (0006)
 * against a model of the guest and stubdomain pause state. Domain 1 is
 * the guest, domain 2 its stubdomain. A failure can be injected into
 * each libxl call. The libxl_dominfo of the model has to be initialized
 * before libxl_domain_info() fills it, holds an allocated label after it,
 * and has to be disposed, like the real one.
 *
 * Scenarios: suspend_ok suspend_guest_fails resume_ok
 *            resume_stubdom_fails resume_info_fails resume_stubdom_running
 *            resume_guest_fails resume_dominfo_lifecycle
 *            resume_info_fails_lifecycle
 */
#include <stdbool.h>
#include <stdio.h>
#include <string.h>

#define VIR_DOMAIN_RUNNING 1
#define VIR_DOMAIN_PAUSED 2
#define VIR_ERR_INTERNAL_ERROR 1
#define _(s) s

typedef struct { void *ctx; } libxlDriverConfig;
typedef struct { int id; } virDomainDef;
typedef struct { virDomainDef *def; } virDomainObj;
#define DOMINFO_MAGIC 0x1d0f1d0fu
typedef struct { int paused; int has_label; unsigned int magic; } libxl_dominfo;

static int paused[3];
static int fail_pause[3];
static int fail_unpause[3];
static int fail_info[3];
static int vm_state;
static int dominfo_inits;
static int dominfo_disposes;
static int dominfo_violations;
static int dominfo_live;

__attribute__((unused)) static void libxl_dominfo_init(libxl_dominfo *info)
{
    memset(info, 0, sizeof(*info));
    info->magic = DOMINFO_MAGIC;
    dominfo_inits++;
}

__attribute__((unused)) static void libxl_dominfo_dispose(libxl_dominfo *info)
{
    if (info->magic != DOMINFO_MAGIC) {
        dominfo_violations++;
        return;
    }
    if (info->has_label)
        dominfo_live--;
    memset(info, 0, sizeof(*info));
    dominfo_disposes++;
}

static int libxl_get_stubdom_id(void *ctx, int domid)
{
    (void)ctx;
    (void)domid;
    return 2;
}

static int libxlDomainPauseWrapper(void *ctx, int domid)
{
    (void)ctx;
    if (fail_pause[domid])
        return -1;
    paused[domid] = 1;
    return 0;
}

static int libxlDomainUnpauseWrapper(void *ctx, int domid)
{
    (void)ctx;
    if (fail_unpause[domid])
        return -1;
    paused[domid] = 0;
    return 0;
}

static int libxl_domain_info(void *ctx, libxl_dominfo *info, int domid)
{
    (void)ctx;
    if (info->magic != DOMINFO_MAGIC)
        dominfo_violations++;
    if (fail_info[domid])
        return -1;
    info->paused = paused[domid];
    /* like libxl__xcinfo2xlinfo(), which allocates the security label */
    info->has_label = 1;
    dominfo_live++;
    return 0;
}

static int virDomainObjGetState(virDomainObj *vm, int *reason)
{
    (void)vm;
    (void)reason;
    return vm_state;
}

static void virDomainObjSetState(virDomainObj *vm, int state, int reason)
{
    (void)vm;
    (void)reason;
    vm_state = state;
}

static void virReportError(int code, const char *fmt, ...)
{
    (void)code;
    (void)fmt;
}

static int do_suspend(void)
{
    libxlDriverConfig cfg_storage = { NULL };
    libxlDriverConfig *cfg = &cfg_storage;
    virDomainDef def = { 1 };
    virDomainObj vm_storage = { &def };
    virDomainObj *vm = &vm_storage;
    int ret = -1;

#include SUSPEND_FRAGMENT
        virDomainObjSetState(vm, VIR_DOMAIN_PAUSED, 0);
    }
    ret = 0;
 endjob:
    return ret;
}

static int do_resume(void)
{
    libxlDriverConfig cfg_storage = { NULL };
    libxlDriverConfig *cfg = &cfg_storage;
    virDomainDef def = { 1 };
    virDomainObj vm_storage = { &def };
    virDomainObj *vm = &vm_storage;
    libxl_dominfo d_info;
    int stubdom_domid = 0;
    bool stubdom_paused = false;
    int ret = -1;

    /* stack memory that was never initialized */
    memset(&d_info, 0xAA, sizeof(d_info));
    (void)stubdom_domid;
    (void)stubdom_paused;

#include RESUME_FRAGMENT
        virDomainObjSetState(vm, VIR_DOMAIN_RUNNING, 0);
    }
    ret = 0;
 endjob:
    return ret;
}

static int check(const char *name, int ok)
{
    printf("%s %s (guest paused=%d stubdom paused=%d libvirt state=%s)\n",
           ok ? "PASS" : "FAIL", name, paused[1], paused[2],
           vm_state == VIR_DOMAIN_PAUSED ? "paused" : "running");
    return !ok;
}

static int check_dominfo(const char *name, int ok)
{
    int balanced = dominfo_violations == 0 && dominfo_live == 0 &&
                   dominfo_inits == dominfo_disposes;

    printf("%s %s (libxl_dominfo: %d init, %d dispose, %d used without init, %d labels left)\n",
           ok && balanced ? "PASS" : "FAIL", name, dominfo_inits,
           dominfo_disposes, dominfo_violations, dominfo_live);
    return !(ok && balanced);
}

int main(int argc, char **argv)
{
    const char *s = argc > 1 ? argv[1] : "";
    int ret;

    if (strcmp(s, "suspend_ok") == 0) {
        vm_state = VIR_DOMAIN_RUNNING;
        ret = do_suspend();
        return check(s, ret == 0 && paused[1] && paused[2] &&
                        vm_state == VIR_DOMAIN_PAUSED);
    }
    if (strcmp(s, "suspend_guest_fails") == 0) {
        vm_state = VIR_DOMAIN_RUNNING;
        fail_pause[1] = 1;
        ret = do_suspend();
        /* libvirt keeps the guest running, so the stubdomain must run too */
        return check(s, ret == -1 && !paused[1] && !paused[2] &&
                        vm_state == VIR_DOMAIN_RUNNING);
    }
    if (strcmp(s, "resume_ok") == 0) {
        vm_state = VIR_DOMAIN_PAUSED;
        paused[1] = paused[2] = 1;
        ret = do_resume();
        return check(s, ret == 0 && !paused[1] && !paused[2] &&
                        vm_state == VIR_DOMAIN_RUNNING);
    }
    if (strcmp(s, "resume_stubdom_fails") == 0) {
        vm_state = VIR_DOMAIN_PAUSED;
        paused[1] = paused[2] = 1;
        fail_unpause[2] = 1;
        ret = do_resume();
        /* libvirt keeps the guest paused, so the guest must stay paused */
        return check(s, ret == -1 && paused[1] && vm_state == VIR_DOMAIN_PAUSED);
    }
    if (strcmp(s, "resume_info_fails") == 0) {
        vm_state = VIR_DOMAIN_PAUSED;
        paused[1] = paused[2] = 1;
        fail_info[2] = 1;
        ret = do_resume();
        return check(s, ret == -1 && paused[1] && vm_state == VIR_DOMAIN_PAUSED);
    }
    if (strcmp(s, "resume_guest_fails") == 0) {
        /* the stubdomain was resumed first, so it has to be paused again */
        vm_state = VIR_DOMAIN_PAUSED;
        paused[1] = paused[2] = 1;
        fail_unpause[1] = 1;
        ret = do_resume();
        return check(s, ret == -1 && paused[1] && paused[2] &&
                        vm_state == VIR_DOMAIN_PAUSED);
    }
    if (strcmp(s, "resume_dominfo_lifecycle") == 0) {
        vm_state = VIR_DOMAIN_PAUSED;
        paused[1] = paused[2] = 1;
        ret = do_resume();
        return check_dominfo(s, ret == 0 && !paused[1] && !paused[2] &&
                                vm_state == VIR_DOMAIN_RUNNING);
    }
    if (strcmp(s, "resume_info_fails_lifecycle") == 0) {
        vm_state = VIR_DOMAIN_PAUSED;
        paused[1] = paused[2] = 1;
        fail_info[2] = 1;
        ret = do_resume();
        return check_dominfo(s, ret == -1 && vm_state == VIR_DOMAIN_PAUSED);
    }
    if (strcmp(s, "resume_stubdom_running") == 0) {
        /* a domain created paused has a stubdomain that already runs */
        vm_state = VIR_DOMAIN_PAUSED;
        paused[1] = 1;
        ret = do_resume();
        return check(s, ret == 0 && !paused[1] && !paused[2] &&
                        vm_state == VIR_DOMAIN_RUNNING);
    }
    fprintf(stderr, "unknown scenario '%s'\n", s);
    return 2;
}
