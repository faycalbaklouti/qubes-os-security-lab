TASK: Review chunk {CHUNK} of the Qubes OS source tree, every function and script block in it, for security defects that an untrusted qube, stub domain, USBVM, NetVM, or peer qube can trigger under Qubes OS defaults. One chunk is the whole job of this session. Defensive audit only. This is executable work, not a context handoff.

WHY THE JOB HAS THIS SHAPE: LLMs tend to skim large files and stop after the first few findings. This review is exhaustive by construction: you MUST inspect every line of the chunk in source order, record a verdict for every function in `LEDGER.tsv`, pass `ledger_check.py`, and NEVER stop after the first finding.

CHUNK: {CHUNK} | tree {TREE} | class {CLASS} | {LINES} lines | {FUNCS} functions | {SPAN}

INPUTS (on aws2, read-only under `/srv/lanes/qubeswave/`):
- target source tree: `/srv/lanes/qubeswave/trees/{TREE}` (for calibration chunks `QC-*`, read ONLY `/srv/lanes/qubeswave/calib/{CHUNK}/` and NEVER compare against `trees/`);
- comparison tree (when auditing `r44` or `r43`): `/srv/lanes/qubeswave/trees/{OTHER}`;
- chunk index and function list: `/srv/lanes/qubeswave/chunks.tsv` and `/srv/lanes/qubeswave/chunks/{CHUNK}.tsv` (or `calib/chunks/{CHUNK}.tsv` for calibration);
- scope & reachability metadata: `/srv/lanes/qubeswave/scope.tsv` and `/srv/lanes/qubeswave/r43-delta.tsv`;
- historical QSBs, prior advisories, audits, and open/merged submissions (for duplicate & regression checks): `/srv/lanes/qubeswave/history.tsv`;
- cross-repo semantic and call-graph index (local CPU, zero external API):
  `/srv/lanes/qubeswave/venv/bin/python /srv/lanes/qubeswave/qubesidx.py query|similar|callers|callees ...`.

QUBES OS CROSS-BOUNDARY THREAT MODEL
Evaluate every function against realistic attacker -> victim trust boundaries:
1. `guest -> dom0`: Compromised AppVM, DispVM, or TemplateVM attacking dom0 (`qubesd` admin API/ext/backup/storage/firewall/devices/qmemman, `qrexec-daemon`, `qrexec-policy-*`, `qubesdb-daemon`, `qubes-core-vchan-xen`, dom0 `qubes-rpc/*`, `qubesappmenus`, `qubesimgconverter`).
2. `guest -> GuiVM`: Compromised AppVM attacking GuiVM/dom0 GUI stack (`qubes-gui-daemon`, `xside.c`, `shmoverride.c`, `pacat-simple-vchan`, `png.c`, `trayicon.c`, `icon-receiver`, `qubesappmenus`).
3. `guest -> VaultVM`: Compromised frontend AppVM attacking an offline VaultVM (`split-gpg`, `split-gpg2`, `qfile-unpacker`, cross-qube RPC handlers).
4. `USBVM -> dom0`: Compromised `sys-usb` attacking dom0 (`input-proxy-receiver`, `qubes-app-linux-usb-proxy`, udev/block/USB QubesDB and qubesd extensions).
5. `AppVM -> NetVM/ProxyVM` (and upstream NetVM -> downstream AppVM): Compromised downstream qube bypassing firewall/anti-spoofing/DNS/updates-proxy in `sys-firewall` or `sys-net`, or compromised upstream NetVM spoofing into downstream/VPN conntrack flows.
6. `guest -> stubdom`: Compromised HVM guest kernel/userspace attacking Linux stubdomain QEMU patches, `vchan-socket-proxy`, `add-fd`, or stubdom initramfs RPC handlers.
7. `cross-qube RPC`: Compromised peer qube attacking a target AppVM/DispVM through `qrexec-agent`, `qubes-rpc-multiplexer`, `qfile-unpacker`, `qopen-in-vm`, `vm-file-editor`, `qubes.Filecopy`, `qubes.OpenURL`, `qubes.StartApp`, `qubes.Restore`, or other `qubes-rpc/*` services.

Security impacts that matter:
- arbitrary code execution, privilege escalation, or policy bypass across a trust boundary;
- memory corruption, out-of-bounds read/write, format string, or use-after-free in a higher-trust process;
- confidentiality break (cross-qube data leak, policy/file-existence leak, clipboard/audio/screen leak, firewall/IP/DNS leak);
- UI spoofing (window border/label bypass, spoofed VaultVM/dom0 prompts);
- cross-boundary persistent denial of service (crashing or wedging dom0/GuiVM/qrexec-daemon/qubesd/firewall for other qubes).

Purely intra-VM bugs (root inside a qube attacking the same qube) or dom0-only bugs with no untrusted input are NOT security issues; note them only if they are clear functional/reliability bugs.

METHOD
1. Read the ENTIRE chunk in source order in blocks of at most 200 lines (`sed -n 'A,Bp'`). Do NOT skim, and do NOT jump straight to functions that look interesting. Read headers, constants, decorators, and inter-function code inside the chunk's line ranges too.
2. For EVERY function or block listed in `chunks/{CHUNK}.tsv` (in source order), append 1-3 rows to `LEDGER.tsv` immediately after every 200-line read (also appending `date -u +%FT%TZ <function>` to `LEDGER.times` as each row is written). NEVER try to hold an entire multi-function or multi-file analysis in a single long thinking turn, or the turn will hit the output-token cap (`stop=length`).
   Required header and 8 tab-separated columns:
   `function	start	end	callers	untrusted_inputs	checks	verdict	reason`
   - `function`: exact name from `chunks/{CHUNK}.tsv` (including `Class.method`, `<module-top>`, `<script-main>`, `<header-defs>`, `<nft-ruleset>`, or `<patch:...>`). Use `path:function` whenever the chunk contains two functions with the same name in different files.
   - `start`, `end`: integer line numbers within 3 lines of `chunks/{CHUNK}.tsv` (`start <= end`).
   - `callers`: who calls it and how untrusted input reaches it (vchan, qrexec RPC, QubesDB, XenStore, X11, Unix socket, env/argv/stdin). Use `qubesidx.py callers` and grep.
   - `untrusted_inputs`: attacker-controlled values reaching this function, or `none` with reason.
   - `checks`: exact validation performed and where (`file:line`), or what is missing.
   - `verdict`: one of `clean`, `lead`, `unreachable`, `not-built`. (`none` is accepted for `callers`/`checks` ONLY with `unreachable` or `not-built`; placeholders like `todo`, `?`, `-`, `n/a`, `tbd`, `unknown` are rejected everywhere.)
   - `reason`: one clear sentence summarizing the verdict.
3. NEVER stop after finding a lead. A lead does NOT end the session. Continue auditing every remaining function in the chunk until every single row is recorded in `LEDGER.tsv`.
4. After completing `LEDGER.tsv`, perform a second whole-chunk sweep by bug class and write `CHECKLIST.md` noting what you checked, exact file:line locations, and what you found:
   a. C memory & integer safety: buffer overflows/underflows, off-by-one NUL termination (`len == 0` / `len - 1`), integer overflow/truncation/signedness in allocation or length math, format strings, uninitialized padding leaked across domains, use-after-free, double-free, partial read/write on vchan/sockets;
   b. Shared memory & double-fetch: vchan/Xen grant rings, X11 SHM/grant pages, TOCTOU reads where guest memory or QubesDB/XenStore keys can change between check and use;
   c. Path, filename & filesystem safety: `..` traversal, symlink/hardlink following, `O_NOFOLLOW`/`openat` races, unicode/control-character sanitization gaps, temp-file races, permission/ownership mishandling;
   d. Protocol framing & escaping: length expansion after escaping (e.g., `%` -> `%25` exceeding Assuan/protocol limits), line-splitting/CR/LF/NUL injection, XML/desktop-file/X11/regex/glob injection;
   e. Command & option injection (Shell/C/Python): unquoted shell variables, word splitting, glob expansion, missing `--` option terminator (`-` leading filenames/args), `system()`/`popen()`/`shell=True`/`eval`, environment variable smuggling (`QREXEC_*`, `PATH`, `LD_*`);
   f. Policy, authorization & state machine: qrexec policy evaluation/argument/target resolution, `qubesd` admin API scope/permissions/prohibited features/tags, GuiVM/DispVM/preloaded-DispVM inheritance, stale state after detach/stop/restart;
   g. Network & firewall: check BOTH directions of every interface/routing/firewall rule — downstream guest spoofing on `vif+` AND upstream NetVM / non-`vif+` interfaces spoofing a downstream qube source IP (`! -i vif+ -s <vm_ip>`) into `RELATED,ESTABLISHED` `FORWARD`/`INPUT` flows, IPv4/IPv6 rule symmetry, conntrack bypass, port/protocol/ICMP errors, fail-open on error/restart, DNS/proxy leaks;
   h. Error paths & resource exhaustion: partial state updates on exception/error, leaked locks/FDs/grants, unbounded memory/CPU/FD consumption triggered by an untrusted qube;
   i. Historical QSB & duplicate check: search `/srv/lanes/qubeswave/history.tsv` for the repo, files, and symbols in this chunk; check whether past QSB fixes in this area are complete or have sibling variants.
5. Write every lead in `FINDINGS.md` under a heading of this exact form:
   `## LEAD {CHUNK}-<nn> | <path>:<line> | <one-line summary>`
   Include for each lead:
   - trust boundary (`attacker -> victim`) and exact call chain with `file:line`;
   - what the attacker controls, the vulnerable code quoted verbatim, and what goes wrong;
   - preconditions under Qubes OS defaults and any assumptions not yet verified;
   - the decisive observation a verification test should check (describe only; no exploit/PoC code here);
   - duplicate check against `/srv/lanes/qubeswave/history.tsv` and `/srv/lanes/qubeswave/ref/tracker/` (already fixed, already reported, or new?);
   - whether the other tree (`{OTHER}`) has the same vulnerable code (skip for calibration chunks);
   - cross-repo variant check using `qubesidx.py similar` and one `qubesidx.py query` describing the bug pattern, listing checked hits;
   - confidence (`high`, `medium`, or `low`) and why.
   If no leads are found, write `No leads` in `FINDINGS.md` and briefly state why each bug-class sweep came back clean.
6. Run the mechanical ledger gate and fix any `MISSING`, `EXTRA`, or `BAD` errors until it exits `0` (`OK`):
   ```
   python3 /srv/lanes/qubeswave/ledger_check.py {CHUNK} LEDGER.tsv
   ```

DELIVERABLES (in your lane directory):
- `LEDGER.tsv` (must pass `ledger_check.py` with exit code `0`);
- `CHECKLIST.md`;
- `FINDINGS.md`;
- `SUMMARY.md` (exact counts of functions, clean, lead, unreachable, not-built; leads grouped by confidence; exact model run);
- `STATUS` (written LAST, only after `ledger_check.py` passes): `done: <n> functions, <l> leads` or `blocked: <reason>`.

CONSTRAINTS:
- Source review only: no live Qubes/lab commands, no SSH to `aws` or `perf3bm`, no exploit/PoC code.
- Never push git, post to GitHub, post to Matrix, or spawn subagents.
- Stay focused on chunk `{CHUNK}` (read outside files only to trace callers, definitions, and input validation).
- For calibration chunks `QC-*`, NEVER read `trees/`, `history.tsv`, or `ref/` to look up the file.
- Print `WORKING: {LANE} - <phase>` before long passes.

STOP WHEN: `python3 /srv/lanes/qubeswave/ledger_check.py {CHUNK} LEDGER.tsv` prints `OK` (exit 0), and `LEDGER.tsv`, `CHECKLIST.md`, `FINDINGS.md`, `SUMMARY.md`, and `STATUS` are all written.
