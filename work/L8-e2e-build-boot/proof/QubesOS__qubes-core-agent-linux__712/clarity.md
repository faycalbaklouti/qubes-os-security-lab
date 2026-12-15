# Clarity judgement: QubesOS/qubes-core-agent-linux#712

Live PR: open, ready for review, head `ba4c3a6ed88c` (this matches the SHA the proof ran). Title `archlinux: remediate leaked pacman master key on upgrade [bug:high]`. No human comments or reviews, only codecov, so nothing has been quoted and the body can be replaced in full. The diff has 4 files: `PKGBUILD.in` (fstab.qubes `mode=000`, installs the hook and the script), `PKGBUILD.install` (`update_qubesconfig()` call), the new script (719 lines) and the new hook.

Verdict: the planned body is a real improvement on the live one (live proof, before/after table, the "I can rebase" offer dropped). It needed the fixes below before it goes out. Final body: `QubesOS__qubes-core-agent-linux__712.final-body.md` (11.7 KB, 3 folds, balanced, no em dashes or arrows).

## What a maintainer needs first
That published Arch templates leak the pacman master secret key, so one AppVM can sign packages its sibling AppVMs trust, and that upgrading `qubes-vm-core` fixes existing templates. The planned first line said this, but as one 45-word sentence. I split it into two plain sentences.

## Fixes applied
1. **Accuracy (fstab).** The planned body said the PR sets `mode=000` "in `fstab.qubes` and `/etc/fstab`". The script's `ensure_fstab_ramfs` only does two things: it appends a `mode=000` line when `/etc/fstab` has none, and it changes `tmpfs` to `ramfs` in legacy lines. The After trace shows `/etc/fstab` still at `mode=600`, and a reader would spot that contradiction. I reworded the bullet and added one sentence above the After trace.
2. **Accuracy (key count).** The table claimed `83` trusted keys on stock, but the raw log at `2fae825` has no count before the upgrade (`trusted_pubkeys=83` appears only after). The stock cell now says "Not counted in this run". I removed "preserved".
3. **Broken reference.** A bare `#6242` in a core-agent-linux PR links to the wrong repo. It now reads `QubesOS/qubes-issues#6242` (Privilege escalation vulnerability in Arch templates, closed).
4. **Untested scope.** The untested scope was buried in one 90-word sentence. It now has its own short "Not tested" paragraph:
   - The package was installed with `pacman -U -d`.
   - No remote `pacman -Syu` over UpdatesProxy was run.
   - R4.2 and devel templates were tested only in containers, not live (this is newly stated, and it is true per the planned body).
5. **Trace noise.**
   - After fold: cut the pacman prompts, SELinux note, getty symlink line (it had a `→`), unrelated hooks and the fstrim output. Each cut is marked `[...]` and noted above the block.
   - Regression fold: cut the empty `[Regression] pacman-key --list-keys` header, which had no output under it and invited questions, plus the duplicate version line.
   - Before fold: cut the boot_id line, which only matters internally.
6. **Repetition.** There were three "Raw log" lines. They're now one "Full logs" line under the folds. The proof README link stays visible above the folds.
7. **Change bullets.** These were dense parenthetical chains. I split them into short sentences with the same content, as plain bullets with no bold labels.

Preserved: every version and SHA, KSM off, the container and shellcheck scope, the `release4.3`/`release4.2` note, the overlap with #681, #689, #703 and #708, the tracker permalinks at `2fae82546b84e4658b259ca82d71b945f1c06777`, all three folds with the decisive verbatim lines, `Related to QubesOS/qubes-issues#11350`, and `Written with AI assistance.` as the last line.

## Open point for the author (not changed in the body)
- The After trace shows two `gpg: error reading key: No public key` lines during `pacman-key --populate` (raw log lines 79-80). They're kept verbatim. A maintainer may ask whether they also appear with stock `pacman-key --populate` on this template. If the author confirms that, add one sentence. I didn't add an explanation because nothing in the proof backs one.
- Optional: log the trusted-key count on stock in a rerun, so that row can show stock and after side by side.
