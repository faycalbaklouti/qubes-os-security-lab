#!/usr/bin/env python3
"""Add a read-only rdmsrl(MSR_SPEC_CTRL) diagnostic printk inside XENVER_extraversion
for non-dom0 domains in /usr/src/xen-4.19.6/xen/common/kernel.c. spec_ctrl.c is untouched."""
from pathlib import Path

p = Path("/usr/src/xen-4.19.6/xen/common/kernel.c")
src = p.read_text()

inc_anchor = "#include <xen/version.h>\n"
inc_add = "#include <xen/version.h>\n#include <asm/msr.h>\n#include <asm/spec_ctrl.h>\n"
assert inc_anchor in src
if "#include <asm/spec_ctrl.h>" not in src:
    src = src.replace(inc_anchor, inc_add, 1)

case_anchor = (
    "    case XENVER_extraversion:\n"
    "    {\n"
    "        xen_extraversion_t extraversion;\n"
    "\n"
    "        memset(extraversion, 0, sizeof(extraversion));"
)

case_add = (
    "    case XENVER_extraversion:\n"
    "    {\n"
    "        xen_extraversion_t extraversion;\n"
    "\n"
    "        if ( current->domain->domain_id != 0 )\n"
    "        {\n"
    "            uint64_t val = 0;\n"
    "            struct cpu_info *ci = get_cpu_info();\n"
    "            rdmsrl(MSR_SPEC_CTRL, val);\n"
    '            printk("XL043_RDMSR dom=d%u mode=%s cpu=%u rdmsr_spec_ctrl=0x%08"PRIx64'
    ' " cpu_info_xen_spec_ctrl=0x%08x default_xen_spec_ctrl=0x%08x scf=0x%02x\\n",\n'
    "                   current->domain->domain_id,\n"
    '                   is_hvm_domain(current->domain) ? "HVM" : "PV",\n'
    "                   smp_processor_id(), val, ci->xen_spec_ctrl,\n"
    "                   default_xen_spec_ctrl, ci->scf);\n"
    "        }\n"
    "\n"
    "        memset(extraversion, 0, sizeof(extraversion));"
)

assert case_anchor in src
if "XL043_RDMSR" not in src:
    src = src.replace(case_anchor, case_add, 1)

p.write_text(src)
print("Patched", p)

