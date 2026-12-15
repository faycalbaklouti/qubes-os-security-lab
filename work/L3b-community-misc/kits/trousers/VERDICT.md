# TrouSerS: system.data SRK blob_size not bounded (patch 17, LOW)

Recommendation: DO_NOT_SEND (no `[RFC PATCH]` mail kit). Reason: the project is dormant and nobody would act on it, and the only demonstrated effect equals deleting the file.

## Project activity
- Upstream git `https://git.code.sf.net/p/trousers/trousers`: `master` = `HEAD` = `94144b0a1dcef6e31845d6c319e9bd7357208eb9` "Bumped version to 0.3.15" (2020-11-03, `git ls-remote` 2026-12-12). No commits in six years.
- `trousers-tech` archive: 1 message in 2021, 1 in 2024, none since. The last real thread was the 2020 SUSE CVE report (CVE-2020-24330/1/2), which a Red Hat developer and the maintainer handled. The list maintainers (IBM) have not posted since 2020.
- TPM 1.2 stacks are legacy; distros carry TrouSerS as-is. Fedora 41-rawhide ship 0.3.15-11..-19 with no related patch (earlier lane).

## Bug status
Still present at `94144b0` (`src/tcs/ps/ps_utils.c` `init_disk_cache()` reads `blob_size` bytes into `srk_blob[2048]`; `src/tcs/ps/tcsps.c` second sink). ASan harness pre/post from earlier lane `sub-f3` (`logs/trousers-ps-{pre,post,post-valid}.log`, `trousers-pub-*`).

## Threat model
Qubes AEM copies `system.data` from the AEM boot media and starts `tcsd` before unseal, so an evil maid controls the file. Downgraded to LOW in advisory 65: a Fedora-flags build stops at `stack smashing detected`, so the demonstrated effect is that `tcsd` dies and the AEM secret is not shown. The evil maid gets the same by deleting the file. The second sink (`psfile_is_pub_registered`) is not reachable from AEM (refuted).

## If the judge still wants it out
A mail would be an anonymous `[RFC PATCH]` to `trousers-tech@lists.sourceforge.net` without `Signed-off-by:`, with the 2-hunk `17-trousers-system-data-bounds-v2.diff`. A better reader would be Fedora's `trousers` package (src.fedoraproject.org), but that needs a Fedora account. Not prepared.
