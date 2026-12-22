# xenconsoled: one guest's output disrupts another log's timestamps

When two guests write interleaved console output, Xen's console daemon can skip a timestamp in one log and insert one mid-line in the other.

In `tools/console/daemon/io.c`, `log_time_guest_needts` tracks whether the next output starts a new line. The daemon shares that flag across guest logs instead of tracking each log separately.

## Observed result

In the two-guest test, one log opened with `Logfile Opened` and no timestamp. The other log had a timestamp between `GUEST_A_PART1` and `GUEST_A_PART2` on the same line. The result was the same in guest-only and all-console timestamp modes. In the single-guest control, all seven lines had a timestamp in both modes.

[Selected console output](observations.txt) shows the affected lines and the corresponding control lines for both modes.

## Test environment

Unmodified release build of nested x86-64 Xen 4.22.0 (`RELEASE-4.22.0`, `qubes-vmm-xen` revision `9b0525df4bcc`). The dom0 ran Debian 13, and the two 64-bit PV guests used Xen Test Framework revision `453490df6f65`. KSM was off on both the host and dom0 (`0`). QEMU memory merging was off.

The test demonstrated no security impact under the Xen or Qubes OS threat models. It did not cover a shipped Qubes OS installation or a fix.

## Models used

| Step | Model |
| --- | --- |
| Source inspection and live tests | Neon |
| Proof page and excerpt checks | Sol |
| Independent prose review | Neon |

Written with AI assistance: GPT 6.2 Sol wrote the page and checked its excerpts against the logs, and Gemini 4 Neon ran the lab tests and reviewed the prose.
