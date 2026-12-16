**qubes-issues#11390: the issue's steps, run as written**

These are the steps of [QubesOS/qubes-issues#11390](https://github.com/QubesOS/qubes-issues/issues/11390), run exactly as the issue gives them on 16 Dec 2026. They ran against `update-rpmbuildinfo` from qubes-builderv2 12fc331, the base of [QubesOS/qubes-builderv2#272](https://github.com/QubesOS/qubes-builderv2/pull/272), with GnuPG 2.4.4 and a throwaway signing key. The host was an Ubuntu machine, not a Qubes OS system. The script only needs a shell, coreutils and gpg.

| Step | Result |
|---|---|
| `update-rpmbuildinfo t/build/x.buildinfo gpg $key` with the name `../outside.txt` | exit code 0 |
| `Signed-Checksums-Sha256:` in the signed file | `fbde0fa4...294b 35 ../outside.txt` |
| `sha256sum t/outside.txt` and its size | the same checksum, 35 bytes |

So the signed file carries the checksum and size of a file outside the build directory.

[`run.log`](run.log) has the full output and [`steps.sh`](steps.sh) the script that ran it. The end-to-end run with `./qb package sign`, before and after the PR, is in the [PR record](https://github.com/faycalbaklouti/qubes-os-security-lab/blob/1f686374023ae72da09372785de313105bc58bc0/proofs/QubesOS__qubes-builderv2__272/README.md).

Written with AI assistance: AI models ran these steps and wrote this page, with nothing checked by hand.
