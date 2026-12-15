/*
 * audit test-only (not part of any shipped build), after QEMU's
 * tests/qtest/fuzz/fork_fuzz.ld (removed in 2023): put libFuzzer's coverage
 * counters and its TracePC object on pages of their own, so that
 * audit_counter_shm_init() can map them shared with forked children.
 */
SECTIONS
{
  .data.fuzz_start : ALIGN(4K)
  {
      __FUZZ_COUNTERS_START = .;
      __start___sancov_cntrs = .;
      *(_*sancov_cntrs);
      __stop___sancov_cntrs = .;
  }
}
INSERT AFTER .data;

SECTIONS
{
  .data.fuzz_ordered :
  {
      FuzzerTracePC*(.bss*);
      *(.bss._ZN6fuzzer3TPCE);
  }
}
INSERT AFTER .data.fuzz_start;

SECTIONS
{
  .data.fuzz_end : ALIGN(4K)
  {
      __FUZZ_COUNTERS_END = .;
  }
}
INSERT AFTER .data.fuzz_ordered;
