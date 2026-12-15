#!/usr/bin/env python3
"""EXP-U47 test-only harness changes for QEMU's generic-fuzz target.

None of this is part of any shipped build. Usage:
    expu47_harness.py <qemu source tree> <harness dir> <qubes|upstream>

Changes, all marked EXP-U20/EXP-U47 in the source:
  * generic_fuzz.c: EXP-U20's console refresh hook (EXPU20_GFX_UPDATE), a
    liveness check for PCI devices that an input unplugged, a fork-per-input
    mode (EXPU47_FORK) with shared coverage state, a child timeout that turns
    hangs into ASan stack traces (EXPU47_CHILD_TIMEOUT), and a hang watchdog
    for the normal reset mode (EXPU47_WATCHDOG).
  * tests/qtest/fuzz/meson.build: link the Xen hypercall stand-ins and the
    linker script that puts the coverage state on its own pages.
  * hw/i386/xen/xen_platform.c: allow realize under qtest (EXPU47_XEN_PLATFORM).
  * hw/xen/xen-host-pci-device.c: serve the host device from a captured
    sysfs directory with an in-memory configuration space and write mask
    (EXPU47_FAKE_SYSFS).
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
 * EXP-U20 test-only hook (not part of any shipped build): when EXPU20_GFX_UPDATE
 * is set, refresh every console after each clock step and at the end of each
 * input, the way the Qubes stubdom GUI backend refreshes the display all the time.
 */
static void expu20_gfx_update(void)
{
    static int enabled = -1;
    int i;

    if (enabled < 0) {
        enabled = getenv("EXPU20_GFX_UPDATE") != NULL;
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
 * EXP-U47 test-only harness changes (not part of any shipped build).
 *
 * 1. Devices removed during an input (xen-platform unplug, ACPI PCI hotplug
 *    eject) leave stale pointers in fuzzable_pci_devices. Before touching a
 *    device, check that the bus slot recorded at start-up still holds the
 *    same pointer, without dereferencing it.
 * 2. With EXPU47_FORK set, every input runs in a forked child, so whatever an
 *    input leaves behind (unplugged devices, xen_pt register state, the fake
 *    host device's configuration space) never leaks into the next input. The
 *    coverage counters and libFuzzer's TracePC object sit on pages shared
 *    with the child (expu47_fork.ld), as in QEMU's fork-based fuzzers before
 *    2023, so the parent still sees the child's coverage. A child that runs
 *    longer than EXPU47_CHILD_TIMEOUT seconds gets SIGABRT, so ASan prints
 *    where it hangs and libFuzzer's death callback saves the input.
 * 3. In the normal reset mode, EXPU47_WATCHDOG=<seconds> sends SIGABRT to the
 *    main thread when one input (including the reset after it) takes longer,
 *    because libFuzzer's own timeout cannot fire while QEMU's main loop is
 *    stuck (QEMU blocks SIGALRM and reads it from a signalfd).
 */
static GPtrArray *expu47_pci_bus;
static GArray *expu47_pci_devfn;
static int expu47_fork_mode;
static int expu47_child_timeout = 25;
static pthread_t expu47_main_thread;
static volatile int expu47_in_input;
static volatile gint64 expu47_input_start;

static void expu47_pci_record(void)
{
    expu47_pci_bus = g_ptr_array_new();
    expu47_pci_devfn = g_array_new(false, false, sizeof(int));
    for (guint i = 0; i < fuzzable_pci_devices->len; i++) {
        PCIDevice *dev = g_ptr_array_index(fuzzable_pci_devices, i);
        int devfn = dev->devfn;

        g_ptr_array_add(expu47_pci_bus, pci_get_bus(dev));
        g_array_append_val(expu47_pci_devfn, devfn);
    }
}

static bool expu47_pci_alive(guint i)
{
    PCIBus *bus = g_ptr_array_index(expu47_pci_bus, i);
    int devfn = g_array_index(expu47_pci_devfn, int, i);

    return bus->devices[devfn] == g_ptr_array_index(fuzzable_pci_devices, i);
}

extern char __FUZZ_COUNTERS_START, __FUZZ_COUNTERS_END;

static void expu47_counter_shm_init(void)
{
    size_t len = &__FUZZ_COUNTERS_END - &__FUZZ_COUNTERS_START;
    void *copy = g_malloc(len);

    memcpy(copy, &__FUZZ_COUNTERS_START, len);
    if (mmap(&__FUZZ_COUNTERS_START, len, PROT_READ | PROT_WRITE,
             MAP_SHARED | MAP_FIXED | MAP_ANONYMOUS, -1, 0) == MAP_FAILED) {
        perror("EXP-U47: mmap coverage state");
        abort();
    }
    memcpy(&__FUZZ_COUNTERS_START, copy, len);
    g_free(copy);
    printf("EXP-U47: fork mode, %zu bytes of coverage state shared [%p, %p)\n",
           len, (void *)&__FUZZ_COUNTERS_START, (void *)&__FUZZ_COUNTERS_END);
}

/* In fork mode: returns true in the parent, which must not run the input. */
static bool expu47_fork_begin(void)
{
    pid_t pid;
    int status, pfd, r;
    struct pollfd p;

    if (!expu47_fork_mode) {
        return false;
    }
    pid = fork();
    if (pid < 0) {
        perror("EXP-U47: fork");
        abort();
    }
    if (pid == 0) {
        prctl(PR_SET_PDEATHSIG, SIGKILL);
        return false;
    }
    pfd = syscall(SYS_pidfd_open, pid, 0);
    if (pfd < 0) {
        perror("EXP-U47: pidfd_open");
        abort();
    }
    p.fd = pfd;
    p.events = POLLIN;
    do {
        r = poll(&p, 1, expu47_child_timeout * 1000);
    } while (r < 0 && errno == EINTR);
    if (r == 0) {
        fprintf(stderr, "EXP-U47: input child %d still running after %d s, "
                "sending SIGABRT\n", pid, expu47_child_timeout);
        kill(pid, SIGABRT);
        p.revents = 0;
        do {
            r = poll(&p, 1, 20000);
        } while (r < 0 && errno == EINTR);
        if (r == 0) {
            fprintf(stderr, "EXP-U47: input child %d ignored SIGABRT, killing it\n",
                    pid);
            kill(pid, SIGKILL);
        }
    }
    close(pfd);
    while (waitpid(pid, &status, 0) < 0 && errno == EINTR) {
        /* retry */
    }
    if (!(WIFEXITED(status) && WEXITSTATUS(status) == 0)) {
        fprintf(stderr, "EXP-U47: input child %d ended with status 0x%x\n",
                pid, status);
    }
    return true;
}

static void *expu47_watchdog(void *opaque)
{
    int secs = GPOINTER_TO_INT(opaque);
    sigset_t all;

    /* Leave SIGALRM and friends to QEMU's signalfd and libFuzzer. */
    sigfillset(&all);
    pthread_sigmask(SIG_BLOCK, &all, NULL);
    for (;;) {
        sleep(1);
        if (expu47_in_input &&
            g_get_monotonic_time() - expu47_input_start > secs * G_USEC_PER_SEC) {
            fprintf(stderr, "EXP-U47: one input took more than %d s, "
                    "sending SIGABRT to the main thread\n", secs);
            pthread_kill(expu47_main_thread, SIGABRT);
            sleep(30);
        }
    }
    return NULL;
}

static void expu47_setup(void)
{
    const char *t;

    expu47_pci_record();
    t = getenv("EXPU47_CHILD_TIMEOUT");
    if (t) {
        expu47_child_timeout = atoi(t);
    }
    if (getenv("EXPU47_FORK")) {
        expu47_fork_mode = 1;
        expu47_counter_shm_init();
    } else if (getenv("EXPU47_WATCHDOG")) {
        pthread_t th;

        expu47_main_thread = pthread_self();
        pthread_create(&th, NULL, expu47_watchdog,
                       GINT_TO_POINTER(atoi(getenv("EXPU47_WATCHDOG"))));
        printf("EXP-U47: watchdog %s s\n", getenv("EXPU47_WATCHDOG"));
    }
}
'''.replace("REFRESH", refresh)

pci_pick = '''    memcpy(&a, data, sizeof(a));
    PCIDevice *dev = g_ptr_array_index(fuzzable_pci_devices,
                                  a.base % fuzzable_pci_devices->len);
'''
pci_pick_new = '''    memcpy(&a, data, sizeof(a));
    if (!expu47_pci_alive(a.base % fuzzable_pci_devices->len)) {
        return; /* EXP-U47: device was unplugged by this input */
    }
    PCIDevice *dev = g_ptr_array_index(fuzzable_pci_devices,
                                  a.base % fuzzable_pci_devices->len);
'''

patch("tests/qtest/fuzz/generic_fuzz.c", [
    ('#include "generic_fuzz_configs.h"\n',
     '#include "generic_fuzz_configs.h"\n#include "ui/console.h"\n'
     '#include "hw/pci/pci_bus.h"\n#include <poll.h>\n#include <sys/mman.h>\n'
     '#include <sys/prctl.h>\n#include <sys/syscall.h>\n#include <sys/wait.h>\n'
     'static bool expu47_pci_alive(guint i);\n', 1),
    ('static void op_clock_step(QTestState *s, const unsigned char *data, size_t len)\n{\n    qtest_clock_step_next(s);\n}\n',
     helpers + '\nstatic void op_clock_step(QTestState *s, const unsigned char *data, size_t len)\n{\n    qtest_clock_step_next(s);\n    expu20_gfx_update();\n}\n', 1),
    (pci_pick, pci_pick_new, 2),
    ('''    op_clear_dma_patterns(s, NULL, 0);
    pci_disabled = false;
    dma_bytes_written = 0;

    QPCIBus *pcibus = qpci_new_pc(s, NULL);
    g_ptr_array_foreach(fuzzable_pci_devices, pci_enum, pcibus);
    qpci_free_pc(pcibus);
''', '''    if (expu47_fork_begin()) {
        return; /* EXP-U47: the forked child ran this input */
    }
    expu47_input_start = g_get_monotonic_time();
    expu47_in_input = 1;
    op_clear_dma_patterns(s, NULL, 0);
    pci_disabled = false;
    dma_bytes_written = 0;

    QPCIBus *pcibus = qpci_new_pc(s, NULL);
    for (guint expu47_i = 0; expu47_i < fuzzable_pci_devices->len; expu47_i++) {
        if (expu47_pci_alive(expu47_i)) {
            pci_enum(g_ptr_array_index(fuzzable_pci_devices, expu47_i), pcibus);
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
    expu20_gfx_update();
    if (expu47_fork_mode) {
        _Exit(0);
    }
    fuzz_reset(s);
    expu47_in_input = 0;
}
''', 1),
    ('''    g_strfreev(result);
    printf("This process will try to fuzz the following MemoryRegions:\\n");
''', '''    g_strfreev(result);
    expu47_setup();
    printf("This process will try to fuzz the following MemoryRegions:\\n");
''', 1),
    ('''    qpci_device_enable(qdev);
    g_free(qdev);
''', '''    /*
     * EXP-U47: the same accesses as qpci_device_enable() without its asserts.
     * Through xen-pci-passthrough on Qubes, COMMAND reads back the host's
     * IO/MEM bits (Qubes patch 0005, qubes-issues#11403), so the asserts
     * would stop every input.
     */
    uint16_t expu47_cmd = qpci_config_readw(qdev, PCI_COMMAND);
    qpci_config_writew(qdev, PCI_COMMAND, expu47_cmd | PCI_COMMAND_IO |
                       PCI_COMMAND_MEMORY | PCI_COMMAND_MASTER);
    (void)qpci_config_readw(qdev, PCI_COMMAND);
    g_free(qdev);
''', 1),
])

shutil.copy(os.path.join(hdir, "expu47_fork.ld"), os.path.join(src, "tests/qtest/fuzz/expu47_fork.ld"))
shutil.copy(os.path.join(hdir, "expu47_xen_stubs.c"), os.path.join(src, "tests/qtest/fuzz/expu47_xen_stubs.c"))
patch("tests/qtest/fuzz/meson.build", [
    ("specific_fuzz_ss.add(files('generic_fuzz.c'))\n",
     "specific_fuzz_ss.add(files('generic_fuzz.c'))\n"
     "# EXP-U47 test-only: Xen hypercall stand-ins for xen-pci-passthrough/xen-platform\n"
     "specific_fuzz_ss.add(when: 'CONFIG_XEN', if_true: files('expu47_xen_stubs.c'))\n", 1),
    ("  link_args: fuzz_exe_ldflags +\n             ['-Wl,-wrap,qtest_inb',\n",
     "  link_args: fuzz_exe_ldflags +\n"
     "             ['-Wl,-T,' + (meson.current_source_dir() / 'expu47_fork.ld'),\n"
     "              '-Wl,-wrap,qtest_inb',\n", 1),
])

patch("hw/i386/xen/xen_platform.c", [
    ("    if (xen_mode == XEN_DISABLED) {\n        error_setg(errp, \"xen-platform device requires a Xen guest\");",
     "    /* EXP-U47 test-only: EXPU47_XEN_PLATFORM allows realize under qtest */\n"
     "    if (xen_mode == XEN_DISABLED && !getenv(\"EXPU47_XEN_PLATFORM\")) {\n"
     "        error_setg(errp, \"xen-platform device requires a Xen guest\");", 1),
])

fake = r'''
/*
 * EXP-U47 test-only fake host device (not part of any shipped build): with
 * EXPU47_FAKE_SYSFS=<dir>, sysfs files come from <dir>, which holds files
 * captured from a real device, and the configuration space is served from
 * memory: <dir>/config is the initial content and <dir>/config.wmask marks
 * the bits a write may change, as on the real device behind pciback.
 */
static uint8_t *expu47_cfg, *expu47_wmask;
static gsize expu47_cfg_size;

static void expu47_fake_load(void)
{
    const char *dir = getenv("EXPU47_FAKE_SYSFS");
    g_autofree char *cfg = g_strdup_printf("%s/config", dir);
    g_autofree char *wm = g_strdup_printf("%s/config.wmask", dir);
    gchar *data = NULL;
    gsize len = 0;

    if (expu47_cfg) {
        return;
    }
    if (!g_file_get_contents(cfg, &data, &len, NULL) ||
        (len != 256 && len != 4096)) {
        fprintf(stderr, "EXP-U47: bad %s\n", cfg);
        abort();
    }
    expu47_cfg = (uint8_t *)data;
    expu47_cfg_size = len;
    if (!g_file_get_contents(wm, &data, &len, NULL) || len != expu47_cfg_size) {
        fprintf(stderr, "EXP-U47: bad %s\n", wm);
        abort();
    }
    expu47_wmask = (uint8_t *)data;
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

    if (getenv("EXPU47_FAKE_SYSFS")) { /* EXP-U47 test-only */
        rc = snprintf(buf, size, "%s/%s", getenv("EXPU47_FAKE_SYSFS"), name);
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

    if (getenv("EXPU47_FAKE_SYSFS")) { /* EXP-U47 test-only */
        expu47_fake_load();
        if (pos < 0 || len < 0 || pos + len > expu47_cfg_size) {
            return -EIO;
        }
        memcpy(buf, expu47_cfg + pos, len);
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

    if (getenv("EXPU47_FAKE_SYSFS")) { /* EXP-U47 test-only */
        const uint8_t *in = buf;

        expu47_fake_load();
        if (pos < 0 || len < 0 || pos + len > expu47_cfg_size) {
            return -EIO;
        }
        for (int i = 0; i < len; i++) {
            expu47_cfg[pos + i] = (expu47_cfg[pos + i] & ~expu47_wmask[pos + i]) |
                                  (in[i] & expu47_wmask[pos + i]);
        }
        return 0;
    }
''', 1),
])
print("EXP-U47 harness applied to", src, "(" + flavour + "), console refresh via", refresh)
