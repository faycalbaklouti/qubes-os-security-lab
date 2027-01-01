#!/bin/bash
# Builds the cpufreq driver selection of a Xen tree that has the Qubes patch
# queue applied and runs it for three CPUs.
#
# usage: cpufreq_select.sh XEN_TREE {intel_hwp|intel_no_hwp|amd}
#
# The function cpufreq_driver_init() and the initial values of
# cpufreq_xen_opts[] and cpufreq_xen_cnt are cut out of the patched sources
# and compiled against a small model of the registration functions. Exit
# status: 0 the expected driver registers, 1 it does not, 2 setup error.
set -u
tree="$1"
scenario="$2"
arch_c="$tree/xen/arch/x86/acpi/cpufreq/cpufreq.c"
core_c="$tree/xen/drivers/cpufreq/cpufreq.c"
hdr="$tree/xen/include/acpi/cpufreq/cpufreq.h"

run_dir="$(mktemp -d /tmp/cpufreq-select.XXXXXX)"
trap 'rm -rf "$run_dir"' EXIT

awk '/^static int __init cf_check cpufreq_driver_init\(void\)/ { on = 1 }
     on { print }
     on && /^}/ { exit }' "$arch_c" >"$run_dir/init_fn.inc"
awk '/^enum cpufreq_xen_opt __initdata cpufreq_xen_opts/ { on = 1 }
     on { print }
     on && /cpufreq_xen_cnt = / { exit }' "$core_c" >"$run_dir/init_vals.inc"
awk '/^enum cpufreq_xen_opt \{/ { on = 1 }
     on { print }
     on && /^};/ { exit }' "$hdr" >"$run_dir/enum.inc"
for f in init_fn init_vals enum; do
    if [ ! -s "$run_dir/$f.inc" ]; then
        echo "cannot cut $f out of $tree" >&2
        exit 2
    fi
done

cat >"$run_dir/model.c" <<'EOF'
#include <errno.h>
#include <stdio.h>
#include <stdlib.h>
#include <string.h>

#define __init
#define __initdata
#define cf_check
#define IS_ENABLED(x) (x)
#define CONFIG_INTEL 1
#define CONFIG_AMD 1
#define XENLOG_WARNING ""
#define XENLOG_ERR ""
#define printk printf
#define ASSERT(x) do { if (!(x)) { puts("ASSERT failed"); exit(2); } } while (0)
#define X86_VENDOR_INTEL 0
#define X86_VENDOR_AMD 2
#define X86_VENDOR_HYGON 9
#define XEN_PROCESSOR_PM_PX 2
#define XEN_PROCESSOR_PM_CPPC 16

enum cpufreq_controller { FREQCTL_none, FREQCTL_dom0_kernel, FREQCTL_xen };
static enum cpufreq_controller cpufreq_controller = FREQCTL_xen;
static struct { int vendor; } boot_cpu_data;
static unsigned int xen_processor_pmbits = XEN_PROCESSOR_PM_PX | XEN_PROCESSOR_PM_CPPC;

#include "enum.inc"
#include "init_vals.inc"

static const char *registered = "none";
static int hwp_supported, acpi_supported;

static int hwp_register_driver(void)
{
    if (!hwp_supported)
        return -ENODEV;
    registered = "hwp";
    return 0;
}
static int acpi_cpufreq_register(void)
{
    if (!acpi_supported)
        return -ENODEV;
    registered = "acpi-cpufreq";
    return 0;
}
static int powernow_register_driver(void)
{
    registered = "powernow";
    return 0;
}
static int amd_cppc_register_driver(void)
{
    return -ENODEV;
}

#include "init_fn.inc"

int main(int argc, char **argv)
{
    const char *want;

    if (argc != 2)
        return 2;
    if (!strcmp(argv[1], "intel_hwp")) {
        boot_cpu_data.vendor = X86_VENDOR_INTEL;
        hwp_supported = acpi_supported = 1;
        want = "hwp";
    } else if (!strcmp(argv[1], "intel_no_hwp")) {
        boot_cpu_data.vendor = X86_VENDOR_INTEL;
        acpi_supported = 1;
        want = "acpi-cpufreq";
    } else if (!strcmp(argv[1], "amd")) {
        boot_cpu_data.vendor = X86_VENDOR_AMD;
        want = "powernow";
    } else {
        return 2;
    }
    int ret = cpufreq_driver_init();
    printf("%s: cpufreq_xen_cnt=%u init returned %d, registered %s, want %s\n",
           argv[1], cpufreq_xen_cnt, ret, registered, want);
    return strcmp(registered, want) ? 1 : 0;
}
EOF
cp "$run_dir"/*.inc "$run_dir/" 2>/dev/null

if ! gcc -std=gnu11 -g -O1 -fsanitize=address,undefined -fno-sanitize-recover=undefined \
        -Wall -Wextra -Werror -Wno-unused-parameter -Wno-unused-function \
        -I"$run_dir" -o "$run_dir/model" "$run_dir/model.c" 2>"$run_dir/cc.out"; then
    cat "$run_dir/cc.out" >&2
    exit 2
fi
"$run_dir/model" "$scenario"
