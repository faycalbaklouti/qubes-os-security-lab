# qubes-core-agent-linux: hardening series repaired

Repository: `/srv/qubes-lab/repos/qubes-core-agent-linux`, base `origin/main` 573c5c0.

- `fix/security-hardening`: rebuilt as 13 commits, one behaviour each, tip **555d488** (old tip a36974c had 6 commits).
- `fix/firewall-leaks-only`: origin/main plus the two firewall commits only, tip **fefc33c**.
- Patches in this directory: `qubes-core-agent-linux.patch` (13 commits) and `qubes-core-agent-linux-firewall-leaks.patch` (2 commits).

"Before" means the parent commit with the new test files copied in (origin/main for the first commit); "After" means the commit itself. Log files are under `logs/`.

## Changes and tests

| Change | Test | Before | After | Log file |
|---|---|---|---|---|
| tar2qfile exits with an error when a memory allocation fails (before, it stopped sending and still exited 0); it also frees its path buffers on that path | `qubes-rpc/tests/test-tar2qfile.c`: "allocation failure #N is fatal and leak-free" (fails every allocation in turn; `make -C qubes-rpc/tests check`, ASan + UBSan, `-Wall -Wextra -Werror`) | FAIL: 18 failures (exit 0 after a failed allocation, or leaked blocks) | PASS: 0 failures | `logs/10-tar2qfile-alloc-BEFORE.log`, `logs/10-tar2qfile-alloc-AFTER.log` |
| tar2qfile exits with an error on an invalid tar header (before, it skipped the rest of the archive and exited 0) | `test-tar2qfile.c`: "invalid header terminates with error" | FAIL: exit status 0 | PASS: 0 failures | `logs/11-tar2qfile-invalid-header-BEFORE.log`, `logs/11-tar2qfile-invalid-header-AFTER.log` |
| tar2qfile matches filters on whole path components, so a filter like `appvms/work` (R3 backup layout) no longer also sends `appvms/work2/...`; an empty filter still matches everything | `test-tar2qfile.c`: "filter without slash matches whole component only" (guards: trailing slash, single file, empty filter) | FAIL: filter `vm1` also sent `vm10/b` | PASS: 0 failures. Real GNU tar archives (gnu, pax, ustar, Qubes backup layout): same output as origin/main for every filter dom0 uses | `logs/12-tar2qfile-filter-components-BEFORE.log`, `logs/12-tar2qfile-filter-components-AFTER.log`, `logs/13-tar2qfile-real-archive-differential.log` |
| vm-file-editor opens `/tmp/mimeopen.log` for writing, so the output of qubes-open is logged (it was opened read-only); it also frees its cleanup paths | `qubes-rpc/tests/test-vm-file-editor.c` | FAIL: log stays empty; LeakSanitizer exit 86 | PASS: 0 failures | `logs/14-vm-file-editor-log-BEFORE.log`, `logs/14-vm-file-editor-log-AFTER.log` |
| qubes.GetImageRGBA removes its temporary files when a conversion fails | `qubesagent/test_getimgrgba.py::TestGetImageRGBA::test_failed_conversion_removes_temp_files` | FAIL: a `/tmp/qimg-*` file is left behind (1 failed, 3 passed) | PASS: 4 passed | `logs/15-getimagergba-tempfiles-BEFORE.log`, `logs/15-getimagergba-tempfiles-AFTER.log` |
| qubes.GetAppmenus finds the home directory with `getent` instead of `eval` (no security impact shown: the user name comes from whoami or dom0) | `qubesagent/test_rpc_scripts.py::TC_00_GetAppmenus::test_000_username_not_evaluated` | FAIL: `$(...)` in the user name was executed | PASS: 1 passed | `logs/16-getappmenus-no-eval-BEFORE.log`, `logs/16-getappmenus-no-eval-AFTER.log` |
| qvm-template-repo-query writes key files only inside its own keys directory (dom0 only sends such names) | `test_rpc_scripts.py::TC_10_TemplateRepoQuery::test_010_key_outside_keys_dir_rejected` (guard: `test_000_key_extracted`) | FAIL: 2 subtests (a key was written to `../../escaped` and to a path outside) | PASS: 3 passed, 2 subtests | `logs/17-repo-query-key-names-BEFORE.log`, `logs/17-repo-query-key-names-AFTER.log` |
| qvm-template-repo-query no longer expands mirror URLs as file name patterns; splitting the list is unchanged | `test_rpc_scripts.py::TC_10_TemplateRepoQuery::test_020_mirror_urls_not_globbed` (guard: `test_030_mirror_urls_on_several_lines`) | FAIL: `mirror?` was replaced by the local file name `mirror1` | PASS: 5 passed. The old series' version of this fix fails `test_030` (it drops the second line of mirrors) | `logs/18-repo-query-mirror-urls-BEFORE.log`, `logs/18-repo-query-mirror-urls-AFTER.log`, `logs/18b-repo-query-old-series-read-a.log` |
| gui-fatal passes `--no-markup` to zenity, so the error text is shown as written (zenity 3.32 to 4.x accept it for `--error`) | `qubes-rpc/tests/test-gui-fatal.c` | FAIL: zenity called without `--no-markup` | PASS: 0 failures | `logs/19-gui-fatal-no-markup-BEFORE.log`, `logs/19-gui-fatal-no-markup-AFTER.log` |
| F1: when qubes-firewall stops, it keeps its tables (forward chains with policy drop) and only flushes the per-qube accept rules; on start it replaces old tables in one nft transaction | `qubesagent/test_firewall.py::TestNftablesWorker::test_006_init`, `::test_007_cleanup`; `qubesagent/test_firewall_leaks.py::TestFirewallLeaks::test_000_stop_keeps_forward_chains`, `::test_010_start_replaces_tables_in_one_transaction` | FAIL: 6 (2 tests, 4 subtests) | PASS: 24 passed, 4 subtests. Real nft 1.0.9 in a throwaway network namespace: origin/main deletes both tables on stop; the fix keeps `policy drop` with an empty `qubes-forward`, and restart works | `logs/20-firewall-stop-restart-BEFORE.log`, `logs/20-firewall-stop-restart-AFTER.log`, `logs/21-firewall-stop-restart-live-nft.log` |
| F9: qubes-iptables loads `qubes-ipv6-disabled.nft` when IPv6 is off (the check compared with the old name `ip6tables`), keeps the user chains `ip6 qubes custom-input/custom-forward`, and removes the drop-all table when the IPv6 rules are loaded | `test_firewall_leaks.py::TestQubesIptables::test_000_ipv6_disabled_loads_disabled_rules` (guard: `test_010_ipv6_enabled_loads_ipv6_rules`) | FAIL: `qubes-ipv6.nft` loaded with IPv6 off | PASS: 4 passed. Real nft: the condition fix alone breaks the guides' line `nft add rule ip6 qubes custom-forward oifname eth0 counter drop` (exit 1) and leaves `qbs-filter` after IPv6 is enabled; this commit passes both | `logs/22-qubes-iptables-ipv6-disabled-BEFORE.log`, `logs/22-qubes-iptables-ipv6-disabled-AFTER.log`, `logs/23-qubes-iptables-ipv6-live-nft.log` |
| XSW-05: qubes.StartApp compares the `/hash-app-dispvm/` entry as bytes, so `service.app-dispvm.<ID>` works for app IDs longer than 37 characters | `qubesagent/test_startapp.py::TC_00_StartApp::test_000_long_id_opens_files_in_disposable` (guards: `test_010_short_id_legacy_entry`, `test_020_no_entry_keeps_normal_handlers`) | FAIL: a 47-character ID started with the normal file handlers | PASS: 3 passed | `logs/24-startapp-hash-bytes-BEFORE.log`, `logs/24-startapp-hash-bytes-AFTER.log` |
| XSW-02: vif-route-qubes rejects a mapped IP or gateway (net.fake-ip, net.fake-gateway) that is not a dotted IPv4 address before it reaches the nft program of the NAT namespace | `qubesagent/test_vif_route_qubes.py::TC_00_MappedIP::test_010_invalid_mapped_address_rejected` (guard: `test_000_mapped_ip_configures_nat`) | FAIL: 2 subtests; the nft program contained `ip saddr 10.137.0.99 counter comment "INJECTED" ip saddr set 10.137.0.50 fwd to vif12.0-p` | PASS: 2 passed, 2 subtests | `logs/25-vif-route-mapped-ip-BEFORE.log`, `logs/25-vif-route-mapped-ip-AFTER.log` |
| Firewall-only patch: the F1 and F9 commits alone on origin/main (branch `fix/firewall-leaks-only`) | `test_firewall.py` and `test_firewall_leaks.py`, run on the `git am` result | FAIL on origin/main with these test files: 7 (`test_006_init`, `test_007_cleanup`, 4 subtests, `test_000_ipv6_disabled_loads_disabled_rules`) | PASS: 26 passed, 4 subtests | `logs/52-fw-only-firewall-tests-BEFORE.log`, `logs/52-fw-only-firewall-tests-AFTER.log` |

## Kept and dropped

Kept: all 13 rows above, including F1, F9, XSW-05 and XSW-02. Each commit has a test that fails before and passes after.

Dropped:

- **F6** (`qubes-nmhook` handling `down`, `dhcp6-change` and `dns-change`): when a VPN tunnel drops, it points `dnat-dns` back at the upstream resolvers, which bypasses sys-firewall's `specialtarget=dns` filtering and sends DNS to the ISP; `dns-change` fires on the same event. `qubes-nmhook` is unchanged from origin/main.
- **F2** (block forwarding when `qubes-firewall-user-script` or a `qubes-firewall.d` script exits non-zero): it cuts networking for existing scripts that exit non-zero. Dropped rather than made opt-in, together with its `init()` hunk (table `inet qubes-firewall-script-failed`), the test update of 29280bc and the extra mock line in `test_firewall.py`.
- **XSW-11** (`qvm-connect-tcp` port check): retracted as a security claim (client-side helper; qrexec checks the port itself). Its test also started `sudo socat` on unpatched code. `qvm-connect-tcp` is unchanged.
- Parts of kept commits:
  - tar2qfile "reject empty filters": not needed; an empty filter keeps its old meaning (match everything) and the new component check handles it.
  - vm-file-editor `O_CLOEXEC` (no effect: the descriptor is closed before exec) and log mode 0600 (an unrelated change).
  - qvm-template-repo-query `read -r -a` split: it read only the first line of mirrors (a regression, also noted in tracker verification/03 item 8). Replaced by `set -f` around the old split. The `urls` to `url_list` rename (no behaviour change) is dropped too.
  - The `// allow: SIZE_OK` line in `test-tar2qfile.c` (an unrelated lint marker that sat in the firewall commit).
  - `qubesagent/test_cross_software_agent.py`: its pytest-style functions are never run by upstream's runner (`unittest discover`). Replaced by unittest classes in `test_startapp.py` and `test_vif_route_qubes.py`.

## Tests failing only on the branch

None.

- Required run on the final tip 555d488: `qubesagent/test_firewall.py` (including `test_006_init`) and `qubesagent/test_firewall_leaks.py` with `PYTHONPATH=<wt>:<wt>/test-packages /srv/qubes-lab/.venv/bin/python -m pytest`: 26 passed, 4 subtests, exit 0 (`logs/36-required-firewall-tests-final.log`).
- Full `qubesagent` suite, with pytest (`logs/30-full-pytest-main.log`, `logs/30-full-pytest-new.log`) and with upstream's runner `python3 -m unittest discover -p 'test_*.py'` (`logs/31-full-unittest-main.log`, `logs/31-full-unittest-new.log`): origin/main 31 passed, 2 skipped, 1 error; branch 46 passed (31 plus 15 new), 2 skipped, the same 1 error. The error (`test_xdg.py` cannot import `gi`) and the 2 skips (`test_tools.py`: qfile-agent is not built) are identical on both trees and come from the lab host.
- C tests at the tip: `test-tar2qfile`, `test-vm-file-editor`, `test-gui-fatal`: 0 failures (`logs/32-c-tests-final.log`).
- Firewall-only branch: 35 passed, 2 skipped, the same 1 error; no test fails only on that branch (`logs/53-fw-only-full-pytest.log`).

## Linters

- Upstream CI (`.gitlab-ci.yml`) runs `./run-tests` and `shellcheck -e SC1117 $(grep -l '^#!/bin/\(ba\)\?sh' $(git ls-files))`; the included QubesOS CI templates add no lint job. With that command (ShellCheck 0.9.0): 0 findings on origin/main and 0 on the branch, 113 files, including the touched `qubes-iptables`, `vif-route-qubes`, `qubes.GetAppmenus` and `qubes.GetImageRGBA` (`logs/34-shellcheck-ci-main.log`, `logs/34-shellcheck-ci-new.log`).
- `qvm-template-repo-query` starts with `#!/usr/bin/bash`, so the CI command skips it. Checked on its own: the same 3 old findings (SC2207, SC2178, SC2128) before and after, none new (`logs/35-shellcheck-repo-query-main.log`, `logs/35-shellcheck-repo-query-new.log`).
- New linter findings: none.
- The touched C programs build with the package Makefile flags (`-O2 -Wall -Wextra -Werror`) with 0 warnings on both trees (`logs/33-qubes-rpc-touched-build-main.log`, `logs/33-qubes-rpc-touched-build-final.log`). A full `make -C qubes-rpc all` stops at `vm-log.c` on both trees, because `qubesdb-client.h` is not installed on the lab host (`logs/33-qubes-rpc-build-main.log`, `logs/33-qubes-rpc-build-final.log`).

## git am proof

- `git am qubes-core-agent-linux.patch` on a fresh worktree at origin/main 573c5c0: **git am exit status: 0**, 13 commits applied, tree identical to fix/security-hardening 555d488 (`logs/40-git-am-full.log`).
- `git am qubes-core-agent-linux-firewall-leaks.patch` on a fresh worktree at origin/main 573c5c0: **git am exit status: 0**, 2 commits applied, tree identical to fix/firewall-leaks-only fefc33c (`logs/51-git-am-fw-only.log`). Both commits have the same diff and message as 7220a60 and 019ea31 in the full series (`logs/50-fw-only-cherry-pick.log`).
- Neither patch contains `security@qubes-os.org` or `ubuntu@ip-`; every `From:` line is `faycalbaklouti <faycalbaklouti@users.noreply.github.com>`.

## Final commits

`git log --format='%h %an <%ae> %s' origin/main..fix/security-hardening`:

```
555d488 faycalbaklouti <faycalbaklouti@users.noreply.github.com> vif-route-qubes: reject a mapped address that is not dotted IPv4
0d0349d faycalbaklouti <faycalbaklouti@users.noreply.github.com> qubes.StartApp: compare the app-dispvm hash entry as bytes
019ea31 faycalbaklouti <faycalbaklouti@users.noreply.github.com> qubes-iptables: load the IPv6-disabled rules when IPv6 is off
7220a60 faycalbaklouti <faycalbaklouti@users.noreply.github.com> qubes-firewall: keep forwarding filtered while the service is stopped
0485748 faycalbaklouti <faycalbaklouti@users.noreply.github.com> gui-fatal: show the message as plain text in the zenity dialog
a4db205 faycalbaklouti <faycalbaklouti@users.noreply.github.com> qvm-template-repo-query: do not glob-expand mirror URLs
4aaac39 faycalbaklouti <faycalbaklouti@users.noreply.github.com> qvm-template-repo-query: reject key files outside the keys directory
3dcbcdd faycalbaklouti <faycalbaklouti@users.noreply.github.com> qubes.GetAppmenus: look up the home directory without eval
c7868d6 faycalbaklouti <faycalbaklouti@users.noreply.github.com> qubes.GetImageRGBA: remove temporary files on every exit path
3facff3 faycalbaklouti <faycalbaklouti@users.noreply.github.com> vm-file-editor: open the qubes-open log for writing
b4b52b6 faycalbaklouti <faycalbaklouti@users.noreply.github.com> tar2qfile: match filters on whole path components
1a29b36 faycalbaklouti <faycalbaklouti@users.noreply.github.com> tar2qfile: exit with an error on an invalid tar header
2bfc313 faycalbaklouti <faycalbaklouti@users.noreply.github.com> tar2qfile: exit with an error when a memory allocation fails
```

`git log --format='%h %an <%ae> %s' origin/main..fix/firewall-leaks-only`:

```
fefc33c faycalbaklouti <faycalbaklouti@users.noreply.github.com> qubes-iptables: load the IPv6-disabled rules when IPv6 is off
4463593 faycalbaklouti <faycalbaklouti@users.noreply.github.com> qubes-firewall: keep forwarding filtered while the service is stopped
```

Every commit has exactly one `Co-authored-by: sisyphus-dev-ai <sisyphus-dev-ai@users.noreply.github.com>` trailer, and the committer is also faycalbaklouti.

## Notes

- The old tip a36974c is no longer on any branch; it is still in the reflog.
- Not done here, because it is outside this task's write scope: copying the patches to `/srv/qubes-lab/patches/` or the tracker. The live Qubes VM was not used (task rule). The live checks above use real nft in throwaway network namespaces on the lab host.
- A `git fetch` in `/srv/qubes-lab/repos/qubes-linux-utils` (used only to build the test libraries from its origin/main) rewrote that repository's `.git/FETCH_HEAD`; no ref or tracked file there changed.
- Follow-up, not changed here (from reading the code, not tested): qvm-template-repo-query builds its DNF cache stamp name from the repo file after rewriting the keys path to a random temporary directory. The name therefore changes on every run, so the cache is never reused and each run leaves a new `/tmp/qvm-template-*` file. The tests in this series remove the stamp files they cause.
- The scratch worktrees under `scratch/` were removed, and so were the files the test runs left in the lab host's `/tmp`.

IMPROVE_COMPLETE
