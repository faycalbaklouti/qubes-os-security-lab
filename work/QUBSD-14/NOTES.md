# Lane QUBSD-14: BawdyAnarchist/quBSD#14 (and #13) vs upstream main ff1a077

Status: done, two judge-queue items (not posted by the lane).

Live state read 12 Dec ~15:35Z: #13 and #14 open, no maintainer comments or reviews on either; #14 head 86d7cc8 (base f433e66), mergeable_state dirty.
Upstream pushed 11 commits on 12 Dec 11:51-14:36Z (341f635..ff1a077) that address most of #13/#14 without commenting.

## Hunk-by-hunk (#14 head 86d7cc8 vs main ff1a077)

| #14 hunk | main ff1a077 | Verdict |
|---|---|---|
| c_code/xephyr-xclip.c release sets ctrl_dn/shift_dn=1 -> 0 | unchanged, bug still there | KEEP (only remaining hunk) |
| ops.sh mount -o rw,nosuid,noexec | unchanged | drop from PR (hardening only, no boundary demo); listed as "your call" in #13 comment |
| query.sh query_cell_shell case filter | assert_shell (b934f99, ead4e21) | fixed upstream |
| exec.created resolvconf via chroot + host-side write | jexec for both (e1a07c9) | fixed upstream |
| exec.poststart compat name filter, -L checks, `chflags -fRh` | name filter + `-L compat/$_c` (ff1a077) | names fixed upstream; our `-fRh` is BROKEN (chflags refuses -R with -h -> no schg, securelevel stays -1; live). Remaining: intermediate symlinks (/compat, /usr/local) -> host schg (live, see below) -> design question in #13, not in PR |
| qb-cmd _shquote + _CMD quoting (non-X, X11, compat, daemon -t) | quote() (b934f99, 46b8ec3) | fixed upstream |
| qb-cmd CELL/_USER/_SHELL/_COMPAT/_DPI/_REDIRECT/_socket validation | _SHELL via assert_shell; others are host CLI args (host root caller), _socket digits-only from sed | not a boundary; drop |
| qb-cmd .Xresources symlink checks + jexec cat + -nocpp | jexec -U $_USER cat .Xresources + -nocpp (2f23ecd) | fixed upstream (simpler) |
| qb-cmd _is_x11_app quoting of $_SHELL in host chroot | probe now jexec (ac75170) | superseded; our branch still had host chroot -> must drop |
| DPI `echo Xft.dpi` quoting/validation | unchanged | host CLI only, not a boundary; drop |

## Verification (FreeBSD 14.5-RELEASE-p5 under KVM on aws4, hostuuid 7805d91b-ecba-4780-97bd-f6fa48e7e52a, KSM on at the KVM host)
- xclip: main serves CLIPBOARD after Ctrl tap + plain v and after Shift tap + Insert (3/3); fix denies (3/3); Ctrl+V and Shift+Insert served on both; no-key and plain-v-only denied on both. Builds -Wall -Wextra -Werror clean.
- `chflags -fRh` -> "the -R and -h options may not be specified together", exit 1; pr14 tree: appjail /bin,/etc no schg, securelevel -1 (regression in our old head).
- main: rootjail root symlinks /compat and /usr/local to host paths -> starting appjail `work` sets schg on host /var/q14host/... (host root then gets EPERM writing). Integrity nuisance only, nothing else shown.
- Proof: https://github.com/faycalbaklouti/qubes-os-security-lab/blob/05c121f10b0fbd61e8dc7a9573707b7250bbc657/proofs/BawdyAnarchist__quBSD__14-rebase-ff1a077/README.md

## Rebased branch
- aws4:/srv/qubes-lab/runs/QUBSD-14/quBSD branch fix/xephyr-xclip-key-release = ff1a077 + e818bf6 (unsigned; judge re-signs with C639016166787AC6).
- Bundle: QUBSD-14/qubsd-xclip-fix.bundle (main..branch; prerequisite ff1a077). Patch: proof/0001-xephyr-xclip.patch.
- Push target: faycalbaklouti/quBSD fix/host-eval-and-xephyr-clipboard (force-push replaces 86d7cc8).

## Matrix (orchestrator)
- Lead resolved: B2F follow-up on #14 conflicts -> rebased to a 2-line xclip fix; new unconfirmed->confirmed low-impact lead: host-side chflags through rootjail symlinks (question to maintainer, no PR).
- FreeBSD VM q14-fbsd still running on aws4 (qemu pid in aws4:/srv/qubes-lab/runs/QUBSD-14/vm/qemu.pid, ssh port 2246); kill when no longer needed.
