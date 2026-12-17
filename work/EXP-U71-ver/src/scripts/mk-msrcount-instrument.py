#!/usr/bin/env python3
"""Turn Bochs' instrument/stubs into an MSR-write counter.

Only four hooks are live: init/exit of the environment, WRMSR and port output.
Every WRMSR Xen executes is counted by MSR index (0x48 MSR_SPEC_CTRL, 0x49
MSR_PRED_CMD), and each line written to COM1 (port 0x3f8) is copied to the
log prefixed with the running counts, so the writes between two console lines
can be read off directly.
"""
import pathlib
import re
import sys

stubs = pathlib.Path(sys.argv[1]) / "instrument" / "stubs"
hdr = (stubs / "instrument.h").read_text()

m = re.search(r"^#else\n(.*)^#endif", hdr, re.S | re.M)
if not m:
    sys.exit("could not find the #else block in instrument.h")
empty_block = m.group(1)

live = {
    "BX_INSTR_INIT_ENV()": "bx_instr_init_env()",
    "BX_INSTR_EXIT_ENV()": "bx_instr_exit_env()",
    "BX_INSTR_OUTP(addr, len, val)": "bx_instr_outp(addr, len, val)",
    "BX_INSTR_WRMSR(cpu_id, addr, value)": "bx_instr_wrmsr(cpu_id, addr, value)",
}
live_block = empty_block
for macro, call in live.items():
    pattern = re.compile(r"^#define " + re.escape(macro) + r"\s*$", re.M)
    live_block, n = pattern.subn(f"#define {macro} {call}", live_block)
    if n != 1:
        sys.exit(f"macro {macro} found {n} times")

new_hdr = f"""// MSR write counter (generated).
#if BX_INSTRUMENTATION

void bx_instr_init_env(void);
void bx_instr_exit_env(void);
void bx_instr_outp(Bit16u addr, unsigned len, unsigned val);
void bx_instr_wrmsr(unsigned cpu, unsigned addr, Bit64u value);

{live_block}
#else
{empty_block}
#endif
"""

new_cc = r'''// MSR write counter.
#include "bochs.h"

#if BX_INSTRUMENTATION

#include <stdio.h>
#include <stdlib.h>
#include <string>

static FILE *msr_log;
static unsigned long long w_spec_ctrl, w_pred_cmd, w_other;
static std::string line;

void bx_instr_init_env(void)
{
  const char *path = getenv("MSRCOUNT_LOG");
  msr_log = fopen(path ? path : "msrcount.log", "w");
}

void bx_instr_exit_env(void)
{
  if (!msr_log)
    return;
  fprintf(msr_log, "EXIT spec_ctrl=%llu pred_cmd=%llu other=%llu\n",
          w_spec_ctrl, w_pred_cmd, w_other);
  fclose(msr_log);
  msr_log = NULL;
}

void bx_instr_wrmsr(unsigned cpu, unsigned addr, Bit64u value)
{
  if (addr == 0x48)
    w_spec_ctrl++;
  else if (addr == 0x49)
    w_pred_cmd++;
  else
    w_other++;
}

void bx_instr_outp(Bit16u addr, unsigned len, unsigned val)
{
  char c = val & 0xff;

  if (addr != 0x3f8 || !msr_log)
    return;
  if (c == '\n') {
    fprintf(msr_log, "spec_ctrl=%llu pred_cmd=%llu | %s\n",
            w_spec_ctrl, w_pred_cmd, line.c_str());
    fflush(msr_log);
    line.clear();
  } else if (c != '\r') {
    line.push_back(c);
  }
}

#endif
'''

(stubs / "instrument.h").write_text(new_hdr)
(stubs / "instrument.cc").write_text(new_cc)
print("instrument/stubs replaced with the MSR counter")
