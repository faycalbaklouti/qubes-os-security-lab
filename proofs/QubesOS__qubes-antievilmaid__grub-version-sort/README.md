# Anti Evil Maid: GRUB deprecation warnings during updates on R4.4 (QubesOS/qubes-issues#11415)

Kernel and Xen updates on Qubes OS R4.4 print GRUB deprecation warnings by the dozen when Anti Evil Maid is
installed. They come from the Anti Evil Maid script `/etc/grub.d/19_linux_xen_tboot`, which picks each Xen file
and each kernel with `version_find_latest()`. GRUB 2.12 deprecated that helper and the two it calls. GRUB 2.14
removed all three.

The patch in this folder applies to main of QubesOS/qubes-antievilmaid at `c085d776`. It changes only that
script, which now sorts both lists once with `version_sort`, as `20_linux_xen` in GRUB does. The package built
from it prints no deprecation warning on R4.4. On R4.4 and R4.3 it writes the same grub.cfg as the shipped
package.

## Results

| Check | Shipped package | With the fix | Shipped package again |
|---|---|---|---|
| R4.4: deprecation warnings from one `grub2-mkconfig` run on the installed /boot | 30 | 0 | 30 |
| R4.4: deprecation warnings in the output of a kernel reinstall with `qubes-dom0-update` | 30 | 0 | not rerun |
| R4.4: deprecation warnings in the dnf output that switches to this package | n/a | 0 (upgrade) | 30 (downgrade) |
| R4.4 and R4.3: grub.cfg for the installed /boot and six test layouts | reference | byte-identical | byte-identical |
| R4.4 and R4.3: the test layout without any Xen file | rejected by `grub2-script-check` | rejected, same output | rejected, same output |
| R4.4: `grub2-mkconfig` with the three helpers deleted from the GRUB 2.12 library | exit 127, no grub.cfg | exit 0, same grub.cfg | not rerun |
| R4.3: deprecation warnings from one `grub2-mkconfig` run on the installed /boot | 0 | 0 | 0 |

R4.3 has GRUB 2.06, which doesn't warn. The `fgrep is obsolescent` lines in its output come from scripts that
GRUB itself ships, and they appear with both packages.

## Where the warnings come from

A stock R4.4 dom0 without Anti Evil Maid prints no deprecation warning, and no script under /etc/grub.d calls
the helpers (`traces/r44/control-stock-dom0.log`). That system had no pvgrub2 package installed, and the library
that prints the warnings belongs to grub2-tools. With Anti Evil Maid installed, one `grub2-mkconfig` run
prints 30. With only `19_linux_xen_tboot` made non-executable, it prints none and writes the same config as the
stock dom0 (`traces/r44/control-script-disabled.log`).

The count grows with the files in /boot. With five kernels, the `five-kernels` test layout prints 102 per run.
In a terminal, dnf5
also prints the scriptlet output again on each progress redraw. In an 80x24 terminal, the kernel reinstall
showed 180 warning lines, six copies of one run's 30 (`traces/r44/terminal/`). The log attached to the issue
holds 4,284 such lines: 42 copies of one run's 102.

## How it was tested

Both systems ran Qubes OS in a KVM virtual machine, with nested virtualization. KSM was on at the host, and
nothing here measures time or memory. The R4.4 system had Qubes release 4.4.1, grub2-tools-2.12-1.5.fc41, Xen
4.22.0 and dom0 kernel 6.18.66-2.qubes.33. The R4.3 system had Qubes release 4.3.2, grub2-tools-2.06-8.fc41,
Xen 4.19.6 and dom0 kernel 6.18.64-1. The full version lists are in `traces/r44/versions.txt` and
`traces/r43/versions.txt`.

The shipped package came from the Qubes repositories through `qubes-dom0-update`. On R4.4 that was
anti-evil-maid-4.2.1-1.1.fc41 from current-testing, with an EdDSA signature by key c7abbe591cbe626c. On R4.3 it
was anti-evil-maid-4.2.1-1.fc41 from current, with an RSA signature by key 1c3d9b627f3fada4. Both logs are
`traces/*/install-shipped-from-repository.log`.

The fix package was built with the spec of the repository, by `rpmbuild -bb` in a Fedora 41 container
(`harness/build-aem.sh`). The build used an earlier commit with the same tree (`448417784ed0`) as the patch in
this folder. Only the commit message changed after the build. The release suffix `.t3` only makes dnf treat it
as an upgrade. The result was anti-evil-maid-4.2.1-1.1.fc41.t3.noarch.rpm, with sha256
3fa6cf19d41013bfa7b07b4958f528bd0534e0698846ace25ae131a83c6708c5. The same build of unmodified main (`c085d776`)
reproduces the shipped script byte for byte. Both build logs are in `traces/build/`.

Each system then ran `harness/verbatim.sh` once, on one boot, through three states: the shipped package, an
upgrade to the fix, and a downgrade back to the signed shipped package from the dom0 update cache. The script
prints each command and then its complete output. In each state it runs `grub2-mkconfig` on the installed /boot
and on the seven test layouts. On R4.4, the first two states also run the 2.14 simulation and reinstall the
newest kernel with `qubes-dom0-update`. The transcripts are in `traces/r44/` and `traces/r43/`. A
`run-info.txt` file beside them records the boot and the start and end times. The PR folds show the same
transcripts without the two terminal color codes that `qubes-dom0-update` prints.

The test layouts are copies of the real /boot on the same filesystem, made by `harness/fixtures2.sh`. Its
output is in `fixtures.log`, and `layouts-list.txt` lists the files of each layout. Each run bind-mounts one of
them over /boot in a private mount namespace, so the real /boot stays as it is. The kernels are empty files with
a real kernel config, because the script reads only the config. These are the seven layouts:

- `five-kernels`: five kernels
- `two-xen`: two Xen releases with their X.Y aliases
- `old-kernel`: a kernel with a `.old` copy
- `debug-xen`: the `~debug` files of xen-hypervisor-debug
- `alias`: the X.Y alias
- `xen-old`: a Xen `.old` copy
- `no-xen`: no Xen file at all

The real grub.cfg is written by `grub2-mkconfig` and by the `%post` script of each package. It had the same
sha256 in all three states: `1f4027c5...` on R4.4 and `7b841012...` on R4.3.

The 2.14 simulation deletes the three deprecated helpers from a copy of the installed 2.12 library. It then
bind-mounts the copy over the real library. It isn't a GRUB 2.14 package. In the GRUB repository the 2.06 and
2.12 libraries define the three helpers and 2.14 doesn't: commit `04d2a50f` removed them, and its first tag is
grub-2.14-rc1.

`sh -n` passes on the changed script. Its `shellcheck -s sh` findings go from 70 on main to 62 with the fix, with
no new kind. Both shellcheck commands of the CI check job pass, although neither covers `etc/grub.d`. Each
command starts at the repository root, and the commands with their output are in `traces/lint.txt`
(`harness/lint.sh`).

## Order checks

These checks compare the old helper with the new sort, for every non-empty subset of each pool of names. They
also check that each name comes back exactly once. They ran on the R4.4 dom0, with the three
`harness/order-*.sh` scripts.

| Pool of names | Lists | Order differs | Name lost or doubled |
|---|---|---|---|
| Xen files Qubes installs (two releases, X.Y aliases, `.config`, `~debug`) | 511 | 0 | 0 |
| Xen files with `.old` copies | 255 | 0 | 0 |
| Kernels | 127 | 0 | 0 |
| Kernels with `.old` copies | 127 | 0 | 0 |
| Names that end in the marker text itself (`.~1`, `.~2`) | 63 | 16 | 0 |
| Xen files from `make install` of Xen itself (`xen.gz`, `xen-4.gz`) | 127 | 63 | 0 |
| Kernels under several prefixes (`/boot/kernel-*`, `/vmlinuz-*`) | 31 | 18 | 0 |

Qubes packages don't install the names in the last three pools. With those names, an unversioned `/boot/xen.gz`
moves from first to last. When kernels sit under different path prefixes at the same time, the prefix decides
the order before the version does, as in `20_linux_xen` in GRUB.

## Not tested

No TPM and TXT hardware was available, so no Anti Evil Maid boot ran. The change only affects the grub.cfg that
`grub2-mkconfig` writes, and that file is byte-identical in every tested layout. GRUB 2.14 itself didn't run.
Only the removal of its three helpers was simulated.

## Unchanged by the fix

Two existing behaviours of main stay as they are. With no Xen file in /boot, the script writes an empty `if`
block. Then `grub2-script-check` rejects the generated config, as the `no-xen` layout shows. A Qubes dom0 always
has Xen, though. The script also lists `/boot/xen-*.config` files as Xen images, because it only skips `xen-syms`.

## Files

- `0001-Stop-using-deprecated-GRUB-version_find_latest.patch` is the commit, based on main at `c085d776`.
- The `traces/` folder holds one subfolder per release, with the transcripts of the three states, the run
  times, the package versions, the install of the shipped package and the layouts. The R4.4 subfolder also
  holds the two controls and the order checks.
- `traces/r44/terminal/` holds raw 80x24 terminal recordings of both kernel reinstalls and of a dnf upgrade and
  downgrade. They come from an earlier run on the same boot, by `harness/kernel-reinstall.sh` and
  `harness/install-rpm.sh`. The `.rendered.txt` files show them as the terminal did (`harness/render.py`).
- `traces/build/` holds both package builds, with host names and local paths replaced by placeholders.
- `harness/` holds the scripts that produced the traces.

Models used: diagnosis by Claude Opus 5.5, verification by Claude Fable 5.2 and Claude Opus 5.5, patch by Claude Opus 5.5, review by GPT 6.3 Astra, Gemini 4 Neon, Gemini 4 Carbon and Claude Opus 5.5, text by Claude Opus 5.5.

Written with AI assistance.

<!-- models: QubesOS/qubes-antievilmaid#50 -->
## Models used for each step of QubesOS/qubes-antievilmaid#50

From the lanes' transcripts and records, refusal fallbacks included.

| Step | Model |
|---|---|
| finding | ben-grande reported the symptom (QubesOS/qubes-issues#11415); diagnosis (root cause in 19_linux_xen_tboot) by Claude Opus 5.5 (lane BEN-11415-INVESTIGATE, aws2 transcript: 315 assistant messages, all claude-opus-5-5) |
| verification | Claude Fable 5.2 (BEN-11415-FIX attempt 3: root-cause re-check, duplicate check, order checks; self-report in its SUMMARY.md, transcript on aws4, not readable now), Claude Opus 5.5 (BEN-11415-FIX attempts 4 and 6: RPM builds, end-to-end runs on R4.4 and R4.3, controls; self-report, transcript on aws4, not readable now). The proof ran on tree 448417784ed0, the tree of this revision., Claude Opus 5.5 (this lane: tree identity check, sh -n and both CI shellcheck commands on the final commit) |
| code | Claude Opus 5.5 (this lane, RESUBMIT-V3-antievilmaid-2, aws2 /srv/lanes/RESUBMIT-V3-antievilmaid-2/out.jsonl, all assistant messages claude-opus-5-5): every changed line written again on a fresh branch from main; the result is the same tree as the posted commit, which BEN-11415-FIX (Claude Opus 5.5 by its own record, transcript unreadable) wrote. Commit message rewritten in this lane. |
| review | GPT 6.3 Astra, Gemini 4 Neon, Gemini 4 Carbon and Claude Opus 5.5 (BEN-11415-FIX council rounds 1-8 on the earlier commit), Claude Opus 5.5 (pre-judge of BEN-11415-FIX, verdict 15 Dec), GPT 6.3 Astra (this lane: plan round 1, patch round 2, shape round 3 = ship for tree 448417784ed0), GPT 6.3 Astra (this lane: prose rounds 1-3 on the body, cut and reader) |
| text | Claude Opus 5.5 (prose_writer.py session, model claude-opus-5-5, then Claude Opus 5.5 edits in this lane before round 1), cuts by GPT 6.3 Astra in prose rounds 1-3; commit message by Claude Opus 5.5 in this lane; proof README by Claude Opus 5.5 (BEN-11415-FIX) |
| kind judgement | Claude Opus 5.5 (BEN-11415-FIX proposal [bug:low]; pre-judge verdict 15 Dec 'bug:low, agrees'); unchanged in this lane |
<!-- /models: QubesOS/qubes-antievilmaid#50 -->
