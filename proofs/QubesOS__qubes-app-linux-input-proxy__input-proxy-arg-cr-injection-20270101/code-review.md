# Independent Cross-Family Code Review Record (Rounds 1 to 2)

All code and commit-message reviews were conducted read-only by `GPT-6.3 Astra` against commits written by `Claude Sonnet 5.5`. Round 2 passed both commits.


---

## Round 1

VERDICT: FAIL

The code and regression tests pass. The only submission blocker is the fix
commit's subject. The repository's `commit-msg` check exits 1:

```
FAIL subject: 62 characters, above 60 for QubesOS/qubes-app-linux-input-proxy
```

Remove `input-proxy-arg: ` from the subject of `9a4a3ec7070e`. I checked
`Allow only safe characters in qrexec argument` with the original body on
stdin. It passes with no warnings. This also clears the unfamiliar prefix
and capitalization warnings. The test subject passes with one nonblocking
capitalization warning after `tests:`. Neither change requires a source edit.
After rewording, refresh the commit IDs in `SUMMARY.md` and the patch exports.

## Removal-only review

Ship the code tree as reviewed. `qubes-rpc/input-proxy-arg` owns the
environment file used by all four sender units. There is no other field
sanitizer in the repository. The allow-list occurs zero times on base and
three times on HEAD (lines 20, 28 and 41), once per independently normalized
field. Filtering after assembly would also replace the intended `+`
separators. The old colon replacements are gone. Keep the quote removal,
slash handling and `LC_ALL=C` for compatibility and byte-wise matching.
No helper, branch, test case or installed file needs to be added or removed.

The shape checker reported 11 changed production lines and no failures or
warnings. The fix touches only the existing helper. The next commit adds
only `tests/test-input-proxy-arg.sh`. The Makefiles, RPM spec, Debian install
lists and Arch package recipe already cover the helper and do not install
the test.

## Verification

I ran the unmodified test as root with `TMPDIR` in the review directory,
using the helper extracted with `git archive` for base and the checked-out
helper for HEAD. Bash 5.2.21, ShellCheck 0.9.0 and systemd 255.4 were used.
`bash -n` and `shellcheck` passed separately on both helpers and the test.

| `bash tests/test-input-proxy-arg.sh <helper>` | Ordinary cases | CR cases | Exit |
|---|---:|---:|---:|
| Base | 3/3 | 0/3 | 1 |
| HEAD | 3/3 | 3/3 | 0 |
| Base again | 3/3 | 0/3 | 1 |

The output matched `SUMMARY.md` verbatim. On base, systemd replaced or
cleared the argument or changed the target. On HEAD all three cases kept
the expected argument and `dom0`. The test binds fake sysfs but inherits
the host's opt-outs. Its expected results assume both flags are absent.

I separately compared complete output files in private mount namespaces
with synthetic `/sys/class/input` and `/run/qubes-service`. All 16 pairs
matched byte for byte, including the final LF. I used
`usb-0000:00:14.0-1/input0`, `3/46a/c077/111`, four serial states and
each combination of `input-proxy-exclude-port` and `input-proxy-exclude-serial`.
The serials were `AA:BB:CC:DD:EE:FF`, `ABC-123.4`, absent and explicitly
empty. The submitted `normal` case omits `UNIQ` (test line 28). An explicit
`UNIQ=""` retains a trailing `+` on both revisions unless serial is excluded.

For all three fields I checked ten inputs under `C`, `C.utf8` and
`en_US.utf8`. CR, space, tab, single quote, backslash, `=` and `+` became
`_` on HEAD. UTF-8 `é雪` became five underscores. Two details qualify the
summary: double quotes are removed before filtering, not replaced, and
`A<LF>B` yields `A` on both revisions because grep reads separate lines.
Literal plus signs in identifiers now change, so exact policy matches using
them may need updating.

PHYS port and UNIQ lengths of 63, 64, 65, 1,024 and 4,096 ASCII bytes each
produced identical, untruncated output on both revisions. In local
`qubes-core-qrexec` at `e0e9458a9e3a439a4e81bed97fe6b0a8a5ec1770`,
`libqrexec/qrexec.h:42,146-163` puts the 64-byte service field in protocol
2. The v4 client sends the full descriptor plus NUL
(`agent/qrexec-client-vm.c:255-262`); the agent checks that size against
65,000 bytes (`agent/qrexec-agent.c:899-901`). There is no 64-character
argument cap to add here. This was a source check, not a live RPC.

These runs exercised synthetic sysfs and real systemd expansion, not a
physical input device, udev activation or Qubes policy. The separate Python
integration suite did not run: `qubes.tests.extra` is unavailable, and the
local fallback lacks the sender/receiver binaries and an X display.

## Reviewed history

Branch `fix/w55-t3-01-input-proxy-arg-sanitize`, clean before and after.

| Revision | Commit | Tree |
|---|---|---|
| Base | `7d6ceb87f1b25bdff97811a91fc508f9fe783544` | `2d54dac9b66637e1c4c1c242e79f06bc391e4b9b` |
| Fix | `9a4a3ec7070e333a8c46f56b5d9864a505956907` | `8155ab8ae8bdc322d6ddbe694342a35bebc90b11` |
| Tests / HEAD | `957f020cef3a9b94e9c759bec88eff65b3d56231` | `98170008e60021b3950594473c1d1fa8855cd377` |

Both commits use `faycalbaklouti <133955468+faycalbaklouti@users.noreply.github.com>`
as author and committer, with neither `Signed-off-by` nor `Co-authored-by`.
`git diff --check` passed per commit and across the range. Both exports
match `git format-patch -1 --stdout` apart from series numbering.


---

## Round 2 (Final PASS)

VERDICT: PASS

Both trees match Round 1 exactly. The revised commit messages resolve the
subject failure and all warnings. The base remains `7d6ceb87f1b25bdff97811a91fc508f9fe783544`.

| Revision | Current commit | Tree |
|---|---|---|
| Fix | `354c9110cb70b871bcab9bfd8f0473f5b1a799e7` | `8155ab8ae8bdc322d6ddbe694342a35bebc90b11` |
| Tests / HEAD | `0e7f1e3cebdf4bb56cccb00ce16caa26c0388be9` | `98170008e60021b3950594473c1d1fa8855cd377` |

I passed each full commit message from `git cat-file commit` to
`style-check --kind commit-msg --repo QubesOS/qubes-app-linux-input-proxy /dev/stdin`.

| Revision | Exit | Checker output |
|---|---:|---|
| Fix | 0 | `result: 0 failures, 0 warnings` |
| Tests / HEAD | 0 | `result: 0 failures, 0 warnings` |

`out/0001-*.patch` and `out/0002-*.patch` each match the corresponding
numbered `git format-patch` export byte for byte. Each `From` SHA resolves
to the tree above. `SUMMARY.md` matches Git for the branch, base, subjects,
commit IDs and tree IDs.

Round 2 covered metadata and exports only. I did not rerun the Round 1 tests.
