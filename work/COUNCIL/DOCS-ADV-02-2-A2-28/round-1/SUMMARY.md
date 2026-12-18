# Council DOCS-ADV-02-2-A2-28, round 1 (prose, faycalbaklouti/qubes-os-security-lab), author anthropic/claude-opus-5-5

| critic | state | blocking points | verdict | time |
|---|---|---|---|---|
| cut 28-LOW-LOCAL-linux-dom0-xen-core-gntalloc-gntdev-evtchn-privcmd.md: openai/gpt-6.3-astra | 26 cuts applied, 0 not found | - | - | 45 s |
| reader 28-LOW-LOCAL-linux-dom0-xen-core-gntalloc-gntdev-evtchn-privcmd.md: openai/gpt-6.3-astra | ok | 0 | lead restated | 33 s |

RESULT: clean (0 open reader points)

Next step for the author: take each cut text as your text, restoring only a required fact a cut removed (the security grounds, a behaviour change, the one case a reviewer would assume was tested), and delete the sentences the reader quoted in answer 6 unless they hold such a fact; the AI disclosure sentence always stays. Done: the text is clean.

## 28-LOW-LOCAL-linux-dom0-xen-core-gntalloc-gntdev-evtchn-privcmd.md

Cut text: `/srv/lanes/council/DOCS-ADV-02-2-A2-28/round-1/cut-28-LOW-LOCAL-linux-dom0-xen-core-gntalloc-gntdev-evtchn-privcmd.md` (26 cuts applied, 0 not found in the text).

### Cuts

- REPLACE "The Linux 6.18 kernel drivers behind the Xen device files have eight memory-corruption bugs: use-after-free, double free and out-of-bounds reads in kernel memory." WITH "The bugs in Linux 6.18 cause use-after-free, double free and out-of-bounds reads in kernel memory."
- REPLACE "A process that may open those device files can trigger them inside its own domain, dom0 or a qube." WITH "A process with access to `/dev/xen/*` can trigger them only in its own domain, dom0 or a qube."
- REPLACE "These bugs are not security vulnerabilities under the Qubes threat model, because every trigger needs local access to `/dev/xen/*` as a member of group `qubes`, in dom0 or in a qube." WITH "These bugs fall outside the Qubes threat model because every trigger requires local `qubes`-group access to `/dev/xen/*`."
- REPLACE "In default Qubes OS that group already has passwordless root, in dom0 and in default Fedora app qubes:" WITH "In dom0 and default Fedora app qubes, that group already has passwordless root:"
- REPLACE "They are still worth fixing in upstream Linux: they corrupt kernel memory." WITH "Kernel memory corruption warrants an upstream Linux fix."
- DELETE "Still worth fixing upstream."
- DELETE "The fold below the list gives the files, lines and mechanisms."
- REPLACE "The allocation path and the close path of `gntalloc` walk two different lists." WITH "`gntalloc` walks different lists when allocating and closing grants."
- DELETE "The hostile verifier checked every step across Linux 6.18 and Xen 4.19."
- REPLACE "It needs a PV dom0 and stays local." WITH "This affects only a local PV dom0."
- REPLACE "This code is built into the dom0 kernel image, not a module." WITH "This code is built into the dom0 kernel."
- REPLACE "The hostile verifier corrected that `kdata.num` is a 64-bit `__u64`, not 32-bit." WITH "`kdata.num` is a 64-bit `__u64`, not 32-bit."
- REPLACE "Make sure no untrusted account belongs to group `qubes` in dom0 or `sys-gui*`, and don't run untrusted processes as a member of `qubes`." WITH "Keep untrusted accounts out of `qubes` in dom0 and `sys-gui*`. Don't run untrusted processes as a group member."
- REPLACE "Each builds with Kbuild `-Werror`, fails before and passes after in a real-source ASan/UBSan test (`PRE FAIL -> POST PASS`), and passed a hostile review" WITH "Each builds with Kbuild `-Werror` and passed hostile review and a real-source ASan/UBSan test (`PRE FAIL -> POST PASS`)"
- REPLACE "The patched kernel booted as a PV dom0 kernel, `6.18.65-patched`, and the `/dev/xen/gntdev` `mremap` fix was checked live" WITH "`6.18.65-patched` booted as a PV dom0 kernel, and the `/dev/xen/gntdev` `mremap` fix was checked live"
- REPLACE "The bugs were found and checked by a line-by-line hostile verification (`v-w2-linux`), live `6.18.64` `objdump` disassembly of `xen-gntalloc.ko`, `xen-gntdev.ko`, `xen-evtchn.ko` and `xen-privcmd.ko`, and 9 ASan/UBSan/TSan regression harnesses that fail before the fix and pass after it" WITH "Verification included line-by-line review (`v-w2-linux`), live `objdump` disassembly of the four driver modules on `6.18.64`, and 9 ASan/UBSan/TSan regression harnesses that fail before the fixes and pass afterward"
- REPLACE "The state of each patch on 17 December 2026, from the" WITH "Status on 17 December 2026, from the"
- REPLACE "A separate check asked whether these bugs, and the `qrexec-daemon` bug reviewed with them, could give an attacker control of an instruction pointer (`RIP`)." WITH "A separate check tested whether these bugs or the related `qrexec-daemon` bug could give an attacker control of the instruction pointer (`RIP`)."
- DELETE "It found `0` dynamic indirect calls in `qrexec-daemon` and in the four driver modules."
- REPLACE "The proof index files `qrexec-daemon` as Class A1, with `0` dynamic indirect calls across the whole 4,919-instruction `.text`. It files `/dev/xen/*` as Class B: `0660 root:qubes`, local only, with `0` indirect calls across 4 `.ko` modules." WITH "The proof index classifies `qrexec-daemon` as A1 and `/dev/xen/*` as B (`0660 root:qubes`, local only)."
- DELETE "`PC_CONTROLLED = 0` before and after the fixes."
- REPLACE "What the check found, the proof files and the command to re-run it" WITH "Results, proof files and rerun command"
- REPLACE "On 12 December 2026 the file name changed from `28-HIGH-LOCAL` to `28-LOW-LOCAL`, to match the evidence." WITH "On 12 December 2026 the file was renamed from `28-HIGH-LOCAL` to `28-LOW-LOCAL` to match the evidence."
- REPLACE "On 18 December 2026 the upstream note was corrected again. It read as if `qubes-core-qrexec#256` fixed the bugs on this page." WITH "The 18 December 2026 correction removed the implication that `qubes-core-qrexec#256` fixed these kernel bugs."
- REPLACE "The ledger with the finding IDs, and the review (links)" WITH "Finding IDs and review"
- REPLACE "The finding IDs of the eight bugs are in the [master ledger of the fourth pass]" WITH "The [master ledger of the fourth pass] lists all eight finding IDs"

### Reader

1. This advisory describes eight memory-corruption bugs in Linux Xen drivers. They require access to Xen devices inside the affected domain, and the investigation found no way for one qube to compromise another qube or dom0.

2. A local process with access to `/dev/xen/*` can corrupt kernel memory, crash its own domain or, in one case, read kernel heap data. This matters most on hardened systems where members of `qubes` don't already have passwordless root. Seven bugs affect the examined Qubes kernel; the eighth requires a disabled build option.

3. The advisory identifies four standalone Linux patches that replace a withdrawn combined patch. It also corrects the claim that a Qubes `qrexec-daemon` PR fixed these kernel bugs. How each patch fixes its respective bugs is not stated in the visible text.

4. The low severity reflects the existing privileges of local users with device access and the absence of a demonstrated cross-domain attack. Why the four patches replace the combined patch is not stated.

5. I'd check three points before merging:
   - Why does the upstream status page say “Qubes OS not affected” for both privcmd reports when bug 7 describes an affected Qubes kernel?
   - Does “confirmed live with `objdump`” mean the vulnerable instructions were present, or were the failures reproduced on the running kernel? Only the `gntdev` relocation fix is explicitly described as tested live.
   - Does the upstream summary distinguish the portions of the evtchn and privcmd patches actually submitted from the remaining fixes? The corrections section implies all the kernel fixes went upstream, but the table says two patches were never sent.

6. I would have skimmed or skipped these sentences:

   > So this is dom0, or root in a qube, attacking itself.

   > No privilege escalation on a default installation is claimed, because `%qubes` already has `NOPASSWD: ALL`.

   > The tested package was `kernel-6.18.64-1.qubes.fc41.x86_64`, with `CONFIG_XEN_PV_DOM0=y`, `CONFIG_FIND_NORMAL_PAGE=y`, `CONFIG_XEN_GNTDEV_DMABUF=y`, `CONFIG_PANIC_ON_OOPS=y` and `CONFIG_DEBUG_LIST=y`, together with the Linux `6.18.63` source.

   > See also Advisory 39 (`S3b-03`–`S3b-06`) and Advisory 48, whose `P2-06` fixes a `gntdev` `copy_to_user` deadlock and is rebased on `11331c`.

   > A maintainer asked for separate issues, so on 3 December 2026 it was narrowed to a `qrexec-daemon` bug, and on 12 December its policy-handler part moved to #11399.

   > The `/dev/xen/*` device nodes are reachable only by local `root` or `qubes` processes in the same domain.

   > On 12 December 2026 the file was renamed from `28-HIGH-LOCAL` to `28-LOW-LOCAL` to match the evidence.

   > On 12 December 2026 the upstream note was corrected: `#11331` was split as a maintainer asked, and its policy-handler part became `#11399`.

7. Yes, but there's no collapsed “Testing and verification” section here. I'd follow the links in “Fix and how it was tested” to distinguish the sanitizer results from the live kernel checks and confirm which fixes each test covered.
