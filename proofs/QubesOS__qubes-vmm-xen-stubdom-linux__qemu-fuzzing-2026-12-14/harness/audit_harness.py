#!/usr/bin/env python3
"""audit test-only harness changes for QEMU's generic-fuzz target.

None of this is part of any shipped build. Usage:
    audit_harness.py <qemu source tree> <harness dir> <qubes|upstream>

Changes, all marked first-round/audit in the source:
  * generic_fuzz.c: first-round's console refresh hook (AUDIT_GFX_UPDATE), a
    liveness check for PCI devices that an input unplugged, a fork-per-input
    mode (AUDIT_FORK) with shared coverage state, a child timeout that turns
    hangs into ASan stack traces (AUDIT_CHILD_TIMEOUT), and a hang watchdog
    for the normal reset mode (AUDIT_WATCHDOG).
  * tests/qtest/fuzz/meson.build: link the Xen hypercall stand-ins and the
    linker script that puts the coverage state on its own pages.
  * hw/i386/xen/xen_platform.c: allow realize under qtest (AUDIT_XEN_PLATFORM).
  * hw/xen/xen-host-pci-device.c: serve the host device from a captured
    sysfs directory with an in-memory configuration space and write mask
    (AUDIT_FAKE_SYSFS).
"""
import os
import shutil
import sys

src, hdir, flavour = sys.argv[1], sys.argv[2], sys.argv[3]


def patch(path, pairs):
    p = os.path.join(src, path)
    s = open(p).read()
    for old, new, count in pairs:
        n = s.count(old)
        assert n == count, (path, "anchor found %d times, expected %d" % (n, count), old[:80])
        s = s.replace(old, new)
    open(p, "w").write(s)
    print("patched", path)


console_h = open(os.path.join(src, "include/ui/console.h")).read()
refresh = "graphic_hw_update" if "void graphic_hw_update(" in console_h else "qemu_console_hw_update"

helpers = r'''
/*
 * first-round test-only hook (not part of any shipped build): when AUDIT_GFX_UPDATE
 * is set, refresh every console after each clock step and at the end of each
 * input, the way the Qubes stubdom GUI backend refreshes the display all the time.
 */
static void audit_gfx_update(void)
{
    static int enabled = -1;
    int i;

    if (enabled < 0) {
        enabled = getenv("AUDIT_GFX_UPDATE") != NULL;
    }
    if (!enabled) {
        return;
    }
    for (i = 0; ; i++) {
        QemuConsole *con = qemu_console_lookup_by_index(i);
        if (!con) {
            break;
        }
        REFRESH(con);
    }
}

/*
 * audit test-only harness changes (not part of any shipped build).
 *
 * 1. Devices removed during an input (xen-platform unplug, ACPI PCI hotplug
 *    eject) leave stale pointers in fuzzable_pci_devices. Before touching a
 *    device, check that the bus slot recorded at start-up still holds the
 *    same pointer, without dereferencing it.
 * 2. With AUDIT_FORK set, every input runs in a forked child, so whatever an
 *    input leaves behind (unplugged devices, xen_pt register state, the fake
 *    host device's configuration space) never leaks into the next input. The
 *    coverage counters and libFuzzer's TracePC object sit on pages shared
 *    with the child (audit_fork.ld), as in QEMU's fork-based fuzzers before
 *    2023, so the parent still sees the child's coverage. A child that runs
 *    longer than AUDIT_CHILD_TIMEOUT seconds gets SIGABRT, so ASan prints
 *    where it hangs and libFuzzer's death callback saves the input.
 * 3. In the normal reset mode, AUDIT_WATCHDOG=<seconds> sends SIGABRT to the
 *    main thread when one input (including the reset after it) takes longer,
 *    because libFuzzer's own timeout cannot fire while QEMU's main loop is
 *    stuck (QEMU blocks SIGALRM and reads it from a signalfd).
 */
static GPtrArray *audit_pci_bus;
static GArray *audit_pci_devfn;
static int audit_fork_mode;
static int audit_child_timeout = 25;
static pthread_t audit_main_thread;
static volatile int audit_in_input;
static volatile gint64 audit_input_start;

static void audit_pci_record(void)
{
    audit_pci_bus = g_ptr_array_new();
    audit_pci_devfn = g_array_new(false, false, sizeof(int));
    for (guint i = 0; i < fuzzable_pci_devices->len; i++) {
        PCIDevice *dev = g_ptr_array_index(fuzzable_pci_devices, i);
        int devfn = dev->devfn;

        g_ptr_array_add(audit_pci_bus, pci_get_bus(dev));
        g_array_append_val(audit_pci_devfn, devfn);
    }
}

static bool audit_pci_alive(guint i)
{
    PCIBus *bus = g_ptr_array_index(audit_pci_bus, i);
    int devfn = g_array_index(audit_pci_devfn, int, i);

    return bus->devices[devfn] == g_ptr_array_index(fuzzable_pci_devices, i);
}

extern char __FUZZ_COUNTERS_START, __FUZZ_COUNTERS_END;

static void audit_counter_shm_init(void)
{
    size_t len = &__FUZZ_COUNTERS_END - &__FUZZ_COUNTERS_START;
    void *copy = g_malloc(len);

    memcpy(copy, &__FUZZ_COUNTERS_START, len);
    if (mmap(&__FUZZ_COUNTERS_START, len, PROT_READ | PROT_WRITE,
             MAP_SHARED | MAP_FIXED | MAP_ANONYMOUS, -1, 0) == MAP_FAILED) {
        perror("audit: mmap coverage state");
        abort();
    }
    memcpy(&__FUZZ_COUNTERS_START, copy, len);
    g_free(copy);
    printf("audit: fork mode, %zu bytes of coverage state shared [%p, %p)\n",
           len, (void *)&__FUZZ_COUNTERS_START, (void *)&__FUZZ_COUNTERS_END);
}

/* In fork mode: returns true in the parent, which must not run the input. */
static bool audit_fork_begin(void)
{
    pid_t pid;
    int status, pfd, r;
    struct pollfd p;

    if (!audit_fork_mode) {
        return false;
    }
    pid = fork();
    if (pid < 0) {
        perror("audit: fork");
        abort();
    }
    if (pid == 0) {
        prctl(PR_SET_PDEATHSIG, SIGKILL);
        return false;
    }
    pfd = syscall(SYS_pidfd_open, pid, 0);
    if (pfd < 0) {
        perror("audit: pidfd_open");
        abort();
    }
    p.fd = pfd;
    p.events = POLLIN;
    do {
        r = poll(&p, 1, audit_child_timeout * 1000);
    } while (r < 0 && errno == EINTR);
    if (r == 0) {
        fprintf(stderr, "audit: input child %d still running after %d s, "
                "sending SIGABRT\n", pid, audit_child_timeout);
        kill(pid, SIGABRT);
        p.revents = 0;
        do {
            r = poll(&p, 1, 20000);
        } while (r < 0 && errno == EINTR);
        if (r == 0) {
            fprintf(stderr, "audit: input child %d ignored SIGABRT, killing it\n",
                    pid);
            kill(pid, SIGKILL);
        }
    }
    close(pfd);
    while (waitpid(pid, &status, 0) < 0 && errno == EINTR) {
        /* retry */
    }
    if (!(WIFEXITED(status) && WEXITSTATUS(status) == 0)) {
        fprintf(stderr, "audit: input child %d ended with status 0x%x\n",
                pid, status);
    }
    return true;
}

static void *audit_watchdog(void *opaque)
{
    int secs = GPOINTER_TO_INT(opaque);
    sigset_t all;

    /* Leave SIGALRM and friends to QEMU's signalfd and libFuzzer. */
    sigfillset(&all);
    pthread_sigmask(SIG_BLOCK, &all, NULL);
    for (;;) {
        sleep(1);
        if (audit_in_input &&
            g_get_monotonic_time() - audit_input_start > secs * G_USEC_PER_SEC) {
            fprintf(stderr, "audit: one input took more than %d s, "
                    "sending SIGABRT to the main thread\n", secs);
            pthread_kill(audit_main_thread, SIGABRT);
            sleep(30);
        }
    }
    return NULL;
}

static void audit_setup(void)
{
    const char *t;

    audit_pci_record();
    t = getenv("AUDIT_CHILD_TIMEOUT");
    if (t) {
        audit_child_timeout = atoi(t);
    }
    if (getenv("AUDIT_FORK")) {
        audit_fork_mode = 1;
        audit_counter_shm_init();
    } else if (getenv("AUDIT_WATCHDOG")) {
        pthread_t th;

        audit_main_thread = pthread_self();
        pthread_create(&th, NULL, audit_watchdog,
                       GINT_TO_POINTER(atoi(getenv("AUDIT_WATCHDOG"))));
        printf("audit: watchdog %s s\n", getenv("AUDIT_WATCHDOG"));
    }
}
'''.replace("REFRESH", refresh)

pci_pick = '''    memcpy(&a, data, sizeof(a));
    PCIDevice *dev = g_ptr_array_index(fuzzable_pci_devices,
                                  a.base % fuzzable_pci_devices->len);
'''
pci_pick_new = '''    memcpy(&a, data, sizeof(a));
    if (!audit_pci_alive(a.base % fuzzable_pci_devices->len)) {
        return; /* audit: device was unplugged by this input */
    }
    PCIDevice *dev = g_ptr_array_index(fuzzable_pci_devices,
                                  a.base % fuzzable_pci_devices->len);
'''

patch("tests/qtest/fuzz/generic_fuzz.c", [
    ('#include "generic_fuzz_configs.h"\n',
     '#include "generic_fuzz_configs.h"\n#include "ui/console.h"\n'
     '#include "hw/pci/pci_bus.h"\n#include <poll.h>\n#include <sys/mman.h>\n'
     '#include <sys/prctl.h>\n#include <sys/syscall.h>\n#include <sys/wait.h>\n'
     'static bool audit_pci_alive(guint i);\n', 1),
    ('static void op_clock_step(QTestState *s, const unsigned char *data, size_t len)\n{\n    qtest_clock_step_next(s);\n}\n',
     helpers + '\nstatic void op_clock_step(QTestState *s, const unsigned char *data, size_t len)\n{\n    qtest_clock_step_next(s);\n    audit_gfx_update();\n}\n', 1),
    (pci_pick, pci_pick_new, 2),
    ('''    op_clear_dma_patterns(s, NULL, 0);
    pci_disabled = false;
    dma_bytes_written = 0;

    QPCIBus *pcibus = qpci_new_pc(s, NULL);
    g_ptr_array_foreach(fuzzable_pci_devices, pci_enum, pcibus);
    qpci_free_pc(pcibus);
''', '''    if (audit_fork_begin()) {
        return; /* audit: the forked child ran this input */
    }
    audit_input_start = g_get_monotonic_time();
    audit_in_input = 1;
    op_clear_dma_patterns(s, NULL, 0);
    pci_disabled = false;
    dma_bytes_written = 0;

    QPCIBus *pcibus = qpci_new_pc(s, NULL);
    for (guint audit_i = 0; audit_i < fuzzable_pci_devices->len; audit_i++) {
        if (audit_pci_alive(audit_i)) {
            pci_enum(g_ptr_array_index(fuzzable_pci_devices, audit_i), pcibus);
        }
    }
    qpci_free_pc(pcibus);
''', 1),
    ('''        g_array_set_size(dma_regions, 0);
    }
    fuzz_reset(s);
}
''', '''        g_array_set_size(dma_regions, 0);
    }
    audit_gfx_update();
    if (audit_fork_mode) {
        _Exit(0);
    }
    fuzz_reset(s);
    audit_in_input = 0;
}
''', 1),
    ('''    g_strfreev(result);
    printf("This process will try to fuzz the following MemoryRegions:\\n");
''', '''    g_strfreev(result);
    audit_setup();
    printf("This process will try to fuzz the following MemoryRegions:\\n");
''', 1),
    ('''    qpci_device_enable(qdev);
    g_free(qdev);
''', '''    /*
     * audit: the same accesses as qpci_device_enable() without its asserts.
     * Through xen-pci-passthrough on Qubes, COMMAND reads back the host's
     * IO/MEM bits (Qubes patch 0005, qubes-issues#11403), so the asserts
     * would stop every input.
     */
    uint16_t audit_cmd = qpci_config_readw(qdev, PCI_COMMAND);
    qpci_config_writew(qdev, PCI_COMMAND, audit_cmd | PCI_COMMAND_IO |
                       PCI_COMMAND_MEMORY | PCI_COMMAND_MASTER);
    (void)qpci_config_readw(qdev, PCI_COMMAND);
    g_free(qdev);
''', 1),
])

shutil.copy(os.path.join(hdir, "audit_fork.ld"), os.path.join(src, "tests/qtest/fuzz/audit_fork.ld"))
shutil.copy(os.path.join(hdir, "audit_xen_stubs.c"), os.path.join(src, "tests/qtest/fuzz/audit_xen_stubs.c"))
patch("tests/qtest/fuzz/meson.build", [
    ("specific_fuzz_ss.add(files('generic_fuzz.c'))\n",
     "specific_fuzz_ss.add(files('generic_fuzz.c'))\n"
     "# audit test-only: Xen hypercall stand-ins for xen-pci-passthrough/xen-platform\n"
     "specific_fuzz_ss.add(when: 'CONFIG_XEN', if_true: files('audit_xen_stubs.c'))\n", 1),
    ("  link_args: fuzz_exe_ldflags +\n             ['-Wl,-wrap,qtest_inb',\n",
     "  link_args: fuzz_exe_ldflags +\n"
     "             ['-Wl,-T,' + (meson.current_source_dir() / 'audit_fork.ld'),\n"
     "              '-Wl,-wrap,qtest_inb',\n", 1),
])

patch("hw/i386/xen/xen_platform.c", [
    ("    if (xen_mode == XEN_DISABLED) {\n        error_setg(errp, \"xen-platform device requires a Xen guest\");",
     "    /* audit test-only: AUDIT_XEN_PLATFORM allows realize under qtest */\n"
     "    if (xen_mode == XEN_DISABLED && !getenv(\"AUDIT_XEN_PLATFORM\")) {\n"
     "        error_setg(errp, \"xen-platform device requires a Xen guest\");", 1),
])

fake = r'''
/*
 * audit test-only fake host device (not part of any shipped build): with
 * AUDIT_FAKE_SYSFS=<dir>, sysfs files come from <dir>, which holds files
 * captured from a real device, and the configuration space is served from
 * memory: <dir>/config is the initial content and <dir>/config.wmask marks
 * the bits a write may change, as on the real device behind pciback.
 */
static uint8_t *audit_cfg, *audit_wmask;
static gsize audit_cfg_size;

static void audit_fake_load(void)
{
    const char *dir = getenv("AUDIT_FAKE_SYSFS");
    g_autofree char *cfg = g_strdup_printf("%s/config", dir);
    g_autofree char *wm = g_strdup_printf("%s/config.wmask", dir);
    gchar *data = NULL;
    gsize len = 0;

    if (audit_cfg) {
        return;
    }
    if (!g_file_get_contents(cfg, &data, &len, NULL) ||
        (len != 256 && len != 4096)) {
        fprintf(stderr, "audit: bad %s\n", cfg);
        abort();
    }
    audit_cfg = (uint8_t *)data;
    audit_cfg_size = len;
    if (!g_file_get_contents(wm, &data, &len, NULL) || len != audit_cfg_size) {
        fprintf(stderr, "audit: bad %s\n", wm);
        abort();
    }
    audit_wmask = (uint8_t *)data;
}
'''

patch("hw/xen/xen-host-pci-device.c", [
    ('''static void xen_host_pci_sysfs_path(const XenHostPCIDevice *d,
                                    const char *name, char *buf, ssize_t size)
{
    int rc;
''', fake + '''
static void xen_host_pci_sysfs_path(const XenHostPCIDevice *d,
                                    const char *name, char *buf, ssize_t size)
{
    int rc;

    if (getenv("AUDIT_FAKE_SYSFS")) { /* audit test-only */
        rc = snprintf(buf, size, "%s/%s", getenv("AUDIT_FAKE_SYSFS"), name);
        assert(rc >= 0 && rc < size);
        return;
    }
''', 1),
    ('''static int xen_host_pci_config_read(XenHostPCIDevice *d,
                                    int pos, void *buf, int len)
{
    int rc;
''', '''static int xen_host_pci_config_read(XenHostPCIDevice *d,
                                    int pos, void *buf, int len)
{
    int rc;

    if (getenv("AUDIT_FAKE_SYSFS")) { /* audit test-only */
        audit_fake_load();
        if (pos < 0 || len < 0 || pos + len > audit_cfg_size) {
            return -EIO;
        }
        memcpy(buf, audit_cfg + pos, len);
        return 0;
    }
''', 1),
    ('''static int xen_host_pci_config_write(XenHostPCIDevice *d,
                                     int pos, const void *buf, int len)
{
    int rc;
''', '''static int xen_host_pci_config_write(XenHostPCIDevice *d,
                                     int pos, const void *buf, int len)
{
    int rc;

    if (getenv("AUDIT_FAKE_SYSFS")) { /* audit test-only */
        const uint8_t *in = buf;

        audit_fake_load();
        if (pos < 0 || len < 0 || pos + len > audit_cfg_size) {
            return -EIO;
        }
        for (int i = 0; i < len; i++) {
            audit_cfg[pos + i] = (audit_cfg[pos + i] & ~audit_wmask[pos + i]) |
                                  (in[i] & audit_wmask[pos + i]);
        }
        return 0;
    }
''', 1),
])
print("audit harness applied to", src, "(" + flavour + "), console refresh via", refresh)
