# Steps of qubes-issues#11387, run on 14 Dec 2026

The steps of [QubesOS/qubes-issues#11387](https://github.com/QubesOS/qubes-issues/issues/11387) as written, on Ubuntu 24.04 with Git 2.43 and GnuPG 2.4.4, then two controls.

| tag `v4.2.38` in the agent clone | stock check, `release4.2` at `b166e17` | check of QubesOS/qubes-gentoo#41 at `e122cb9` |
|---|---|---|
| moved to the commit of `v4.2.26`, no signature | `rc=0` | `die: Tag header mismatch for v4.2.38` |
| the signed release tag | `rc=0` | `rc=0` |

`run.log` has the full output. KSM was on in this host, and the results don't depend on timing or memory.

Models used: verification by Claude Fable 5.2, text by Claude Opus 5.5.

Written with AI assistance.
