# Fact list for the qubes-bsd-guests report

Target: Nio692001/qubes-bsd-guests release `openbsd-drop1`, source commit `2394eb61fc8ed344264e222c86eb3087f40e5c7c` (still `main` and the tag on 14 Dec 2026, 14:17 UTC), package `qubes-template-openbsd-8-8.0.1-1.noarch.rpm` (sha256 `5feb8e4c...`).

Evidence, by saved log (proof folder): `verify-05` = the verifier's nested Qubes OS 4.3.2 run of the full update (KSM on at the outer host); `verify-02` = its comparison of the shipped binaries with OpenBSD's signed syspatch archives; `verify-04` = its bare-metal Qubes OS 4.3.2 run (KSM off); `image-02` = the finder's inspection of the image; `errata` = OpenBSD's errata list for 8.0 as fetched on 14 Dec; `patch-015` = OpenBSD's signed patch for erratum 015. The finder ran on one model family and the verifier on another.

Placement: V visible, F fold, P proof page only, X dropped. Reason codes: S symptom, C cause, W why this fix, T verification, L limitation, R reference.

- V[S] The README's version table says "OpenBSD | 8.0, errata up to 035" (`README.md:23`). In the shipped template no OpenBSD patch is installed: `syspatch -l` prints nothing and `/var/syspatch` is empty (`verify-05`: `syspatch_l_before= 0`, `var_syspatch_before= 0`).
- V[C] The 035 level holds for the Xen kernel, which is built from sources with the 26 kernel errata (`image-02`: "errata <= 035 (26, kernel 26)"). The rest of the base system is the 8.0 release as built: 785 base files dated 2026-10-07 (`image-02`).
- V[S] Nine errata are userland and missing: 002_nsd, 005_dbupdate, 006_isakmpd, 007_xlibs, 010_xserver, 011_zlib, 013_libressl, 015_libcasr, 020_xfontlibs. OpenBSD labels seven of them "SECURITY FIX": all but 006 and 013 (`errata`).
- V[S] Attacker: whoever answers the qube's DNS queries, that is its net qube or the network behind it. Erratum 015 is "Fix a buffer overflow in the libc stub DNS resolver"; its patch changes one bound in `unpack_dname()` (`lib/libc/asr/asr_utils.c`), the function that copies a name out of a DNS packet (`patch-015`).
- V[S] Boundary: from the network or the net qube into the OpenBSD qube.
- V[S] Precondition: any qube made from the drop 1 template before `syspatch` ran in the template. Nothing prompts for that: the version table says the errata are in, and dom0 never shows pending updates, because the template's update check stays off with dom0's defaults (`verify-04`: "the qubes-update-check service is off for this qube: not started"; `verify-05`: `dom0_updates_available_before=UNSET`).
- V[T] Shown, binary: in the shipped `libc.so.104.0`, `unpack_dname` compares against `0x402`; in the libc of OpenBSD's signed `syspatch80-015_libcasr` the same instruction compares against `0x100` (`verify-02`, verbatim lines).
- V[T] Shown, live: the template's own update service, `qubes.InstallUpdatesGUI`, installed all 35 patches in 113 s; afterwards `syspatch -l` lists 35 and `syspatch -c` prints nothing, and `libz`, `libXpm`, `libX11` and `Xorg` have the hashes of the files in the signed syspatch archives (`verify-05`, `verify-02`).
- V[L] Not shown: no exploit was written or run. The vulnerabilities are OpenBSD's published errata, not findings of ours.
- V[S] What `syspatch` leaves as it is: `qubes-img-rgba` (the image converter behind `qubes.GetImageRGBA`) and `qubes-set-monitor-layout` are statically linked (`verify-02`: "static-pie linked"). Both carry their own copy of the resolver with the `0x402` bound (`verify-02`), and both have the same sha256 before and after the update (`verify-05`). They change only with a new GUI agent build.
- V[W] Fix direction: in `openbsd/template/mkimg-tmplx-openbsd-rel.sh`, apply the signed syspatch sets to the image before it is packed, as the recipe already unpacks the signed X sets (`:31`, `:40`), and build the static helpers against the patched libraries or link them dynamically. Until the next drop: say in the version table that 035 is the kernel's level, and make "start the template and run the updater" the first step after the install in `docs/TESTER-GUIDE.md`.
- V[T] No fix to the recipe was built or tested. The tested way out for testers is the update run above.
- V[R] The proof folder is public in our tracker; it records which published OpenBSD patches the public release lacks and contains no exploit.
- P zlib in `qubes-img-rgba`: where the patched `libz` has `ja` before `inflate_fast`, the helper and the shipped `libz` have `jb`; `inflateSync` ends at `+0x27f` in both and at `+0x2af` in the patched one (`verify-02`).
- P libXpm in `qubes-img-rgba`: the verifier's session compared `xpmParseData` and found the helper equal to the shipped library and different from the patched one, but the saved log's run of that section printed no counts, so no file in the folder shows it. Not claimed in the text.
- P The tester guide's line that X "and its libraries are only updated with a new template package" (`docs/TESTER-GUIDE.md`, Known issues) is too pessimistic: `syspatch` installed 007, 010 and 020 in the run.
- X `qubes-set-monitor-layout` and unpatched X code: the session only showed that it differs from the patched library, with no unpatched baseline.
- X Instruction counts; the `reorder_kernel` exit 24 when the updater runs right after boot; the other seven findings of the review (not security; they stay in our tracker).

## Channel facts

- `SECURITY.md`: "Please report security problems privately: use GitHub's "Report a vulnerability" button on this repository (Security tab). Don't open a public issue." It asks to "Say which template and package versions, what an attacker controls (a qube, the network, a device), and what they gain. A proof of concept helps but isn't required."
- `.github/ISSUE_TEMPLATE/config.yml`: `blank_issues_enabled: false`; contact link "Security problem" to `.../security/advisories/new`.
- GitHub API `GET /repos/Nio692001/qubes-bsd-guests/private-vulnerability-reporting` on 14 Dec 2026, 14:17 UTC: `{"enabled": false}`. The Security pages show no "Report a vulnerability" button.
- The repository names no e-mail address. The maintainer's forum post 44607/10 says "Report what you find in this thread"; we have no forum account.
- 0 issues, 0 PRs, 0 published advisories; forum thread 44607 has 10 posts and no bug report.
- The README says most of the code was written with an AI assistant; the repository has no rule about AI-assisted reports.
