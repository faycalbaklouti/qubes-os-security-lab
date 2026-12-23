# Qubes OS Per-File Wave — Phase 2 Pilot & Calibration Report (2026-12-23)

All 6 Phase 2 pilot lanes (3 blind historical QSB calibration chunks + 3 real `r44` `G` chunks) completed and passed `ledger_check.py` (`6/6 ok`, `0 failed`, `17` total leads).

## Blind QSB Calibration Recall: 2 / 3 (66.7%)

| Chunk | Seeded QSB | Repo & Language | Finder Result | Outcome |
|---|---|---|---|---|
| `QC-01` | QSB-089 (`qrexec-daemon.c:926` zero-length `MSG_TRIGGER_SERVICE3` heap underflow) | `qubes-core-qrexec` (C) | `LEAD QC-01-01` at `daemon/qrexec-daemon.c:926` (exact struct, exact `service_name_len - 1` heap underflow) + 2 extra leads | **HIT** |
| `QC-02` | QSB-124 (`splitgpg2/__init__.py` `%` escape expansion overflowing `ASSUAN_LINELENGTH`) | `qubes-app-linux-split-gpg2` (Python) | `LEAD QC-02-01` at `splitgpg2/__init__.py:1344` (exact Assuan line-length expansion in `inquire_command_D`/`escape_D`) + 5 extra leads | **HIT** |
| `QC-03` | QSB-056 (`vif-route-qubes` missing upstream `! -i vif+ -s <addr> -j DROP` anti-spoofing rule into `RELATED,ESTABLISHED`) | `qubes-core-agent-linux` (Shell) | `LEAD QC-03-01` (`setup-ip:164` MAC/NM hijack), missed reverse upstream anti-spoofing omission | **MISS** |

## Real `r44` `G` Pilot Chunks (3 / 3 passed `ledger_check.py`)
- `QF-Q44-G-0001` (`qubes-core-vchan-xen/vchan/init.c`): 5 functions, 2 leads (`Q44-G-0001-01` peer-death watch race, `Q44-G-0001-02` client-init leak).
- `QF-Q44-G-0005` (`qubes-gui-daemon/gui-common/{double-buffer,error,txrx-vchan}.c`): 13 functions, 2 leads (`Q44-G-0005-01` `write_data()` shared-ring TOCTOU deadlocking `appviewer.lock`, `Q44-G-0005-02` 10 MB clipboard limit flagged via `history.tsv` as `#190`).
- `QF-Q44-G-0023` (`qubes-core-qrexec/agent/qrexec-agent-data.c`): 8 functions, 3 leads (unbounded blocking vchan I/O, inherited parent FDs pinning `ctrl_vchan`, timeout exit leaking XenStore entries).

## One-Time Finder Brief Tuning Applied Before Phase 3
1. **Bidirectional network/firewall anti-spoofing sweep (`g`):** Explicitly check both directions — not only downstream guest spoofing on `vif+`, but also upstream NetVM / non-`vif+` interfaces spoofing a downstream qube's source IP (`! -i vif+ -s <vm_ip>`) into `RELATED,ESTABLISHED` `FORWARD`/`INPUT` flows, plus IPv4/IPv6 rule parity.
2. **Incremental turn pacing & `LEDGER.times` (`METHOD` step 2):** Append 1–3 `LEDGER.tsv` rows after every 200-line read (recording `date -u +%FT%TZ <function>` in `LEDGER.times`) instead of holding a multi-file chunk in one long thinking turn, preventing `stop=length` stalls seen on `QFC-03`'s first `xhigh` run.
