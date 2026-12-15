# A Debian 13 qube can't copy files with some recent Unicode names to a Fedora qube

A Debian 13 qube can't copy a file to a Fedora 44 qube when the file name holds one of 640 characters that the Debian 13 library accepts and the Fedora 44 library rejects. Unicode 15.1 and 16.0 added these characters. The copy stops with "Forbidden character in file or link target". The runs showed this for three of the characters, and the check of both libraries covers all 640. The same files copy from a Fedora qube, and between two Debian 13 qubes.

The cause is in the Debian packaging of qubes-linux-utils. Qubes checks file names against a table of allowed characters in `libqubes-pure`. The RPM build compiles the table that is checked into the repository. The Debian build generates the table again from the ICU library on the build host, and Debian 13 has ICU 76, which follows Unicode 16.0. So the library in Debian 13 templates accepts 640 code points more than the library in Fedora 44 templates.

This is a low-priority bug (`bug:low`) with no security impact shown: the receiving qube refuses the name, and nothing arrives. It wasn't sent upstream. A search found no report of it, and the Qubes maintainers [asked](http://www.mail-archive.com/qubes-devel@googlegroups.com/msg06016.html) for user-reported problems to come before bugs found by analysis.

## How a copy is checked

The sending qube checks each name against its own table and picks the service from the result. The receiving qube checks the name again against its own table, unless the sender asked for the service variant that accepts every name.

| Step | What it does |
|---|---|
| Sender, `qubes-fs-tree-check` | exits 0 if every name is in the table, 2 if one isn't |
| Sender, `qvm-copy` | status 0 selects `qubes.Filecopy`, status 2 selects `qubes.Filecopy+allow-all-names` |
| Receiver, `qfile-unpacker` | refuses a name outside the table, unless it was started for `+allow-all-names` |

A Debian 13 sender finds the new characters in its larger table, so it asks for the strict service. A Fedora receiver doesn't have them and refuses. A Fedora sender doesn't have them either. It asks for `+allow-all-names`, and the copy goes through.

## Setup

| What ran | Where | KSM | Versions |
|---|---|---|---|
| Copies, first run | Qubes OS 4.3.2 on bare metal | off | dom0 `qubes-core-dom0` 4.3.53, `qubes-core-qrexec-dom0` 4.3.15, Xen 4.19.6-7 |
| Enumeration inside the templates, first run | Qubes OS 4.3.2 in a virtual machine | on at its host | `debian-13-xfce`, `fedora-44-xfce` |
| Copies and enumeration, second run | another Qubes OS 4.3.2 in a virtual machine | on at its host | dom0 `qubes-core-dom0` 4.3.53, qubes with `qubes-core-agent` 4.3.48 |
| Package builds, both runs | Debian trixie containers with `libicu-dev` 76.1-4 | not applicable | qubes-linux-utils tag `v4.3.19` and `main` |

Apart from the senders with a rebuilt library below, the Debian 13 qubes had `libqubes-pure0` 4.3.19+deb13u1, and the Fedora 44 qubes had `qubes-utils-libs` 4.3.19-1.fc44. The second run was done independently of the first, by another model and on another system. No result on this page depends on timing or memory accounting.

## Results

### Copies

Each run copied a file with a plain ASCII name and three files whose names contain U+1C89, U+1CCF0 and U+2EBF0. These are the results of the first run, on bare metal, on 14 December 2026:

| Sender | Sender check for the three names | Copy to a Fedora 44 qube | Copy to a Debian 13 qube |
|---|---|---|---|
| Debian 13 | exit status 0 | refused, exit status 84 | copied |
| Fedora 44 | exit status 2 | copied | copied |

The file with the plain name was copied in every run. The refusal reads:

```text
qfile-agent: Fatal error: Forbidden character in file or link target. Name might look somewhat like "tst-___-tje.txt" (error type: Invalid or incomplete multibyte or wide character)
```

The second run repeated both directions between a Debian 13 and a Fedora 44 qube. It got three refusals with exit status 84 from Debian to Fedora, and four copies from Fedora to Debian. Its own call of the sender check returned 127 for every file, probably because it called the tool without its path, so that run doesn't show the check result. The policy log in dom0 shows which service each sender asked for:

```text
Dec 14 15:16:22 dom0 qrexec-policy-daemon[143110]: qrexec: qubes.Filecopy+: check-deb -> check-fed: allowed to check-fed
Dec 14 15:16:26 dom0 qrexec-policy-daemon[143110]: qrexec: qubes.Filecopy+allow-all-names: check-fed -> check-deb: allowed to check-deb
```

### The 640 code points

`scripts/uni.py` loads the installed library and asks it about every code point from 0 to U+10FFFF.

| Library | Accepted code points |
|---|---|
| `qubes-utils-libs` 4.3.19-1.fc44, in a `fedora-44-xfce` qube | 115,608 |
| `libqubes-pure0` 4.3.19+deb13u1, in a `debian-13-xfce` qube | 116,248 |
| `libqubes-pure0` 4.3.19+deb12u1, taken from the Qubes repository for Debian 12 | 115,608 |

Both runs counted the same numbers in the two templates. The second run also compared the two sets: 640 code points are accepted only by the Debian 13 library, and none only by the Fedora one.

| Code points | Count | What they are | Added in |
|---|---|---|---|
| U+2EBF0 to U+2EE5D | 622 | CJK Unified Ideographs Extension I | [Unicode 15.1](https://www.unicode.org/versions/Unicode15.1.0/) |
| U+1CCF0 to U+1CCF9 | 10 | outlined digits | Unicode 16.0 |
| U+A7CB to U+A7CD, U+A7DA to U+A7DC | 6 | Latin letters | Unicode 16.0 |
| U+1C89, U+1C8A | 2 | Cyrillic letters | Unicode 16.0 |

All 640 are letters or decimal digits, and none is written right to left. Both libraries still reject the right-to-left override U+202E and the zero-width joiner U+200D.

The Debian 12 package is built the same way, but the table it generates equals the checked-in one. So the difference starts with Debian 13. It will probably grow with each newer ICU, because the Debian build takes the table from whatever ICU the build host has.

### Package builds with and without the change

The first run built the Debian packages in a container with `dpkg-buildpackage -b` and ran the same enumeration on each built library.

| Source | Table at build time | Accepted code points |
|---|---|---|
| tag `v4.3.19` (`2c79ddbf`), the version in the Debian 13 templates | generated from ICU 76 | 116,248 |
| `main` (`3272160c`) with the change | the checked-in table | 115,608 |
| `main` (`3272160c`) without the change | generated from ICU 76 | 116,248 |

The second run built the library from `main` with `make` in its own container, stock, with the change and with the change taken out again. It counted 116,248, 115,608 and 116,248. The test of the library (`make -C qrexec-lib check`) passes with either table, so it doesn't notice the difference.

### The rebuilt library in a running qube

In the first run, on bare metal, two new sender qubes were created from the Debian 13 clone. The first got the library package built from `main` without the change, and the second the package with the change. Each then copied the same files to a Fedora 44 qube.

| Library in the Debian 13 sender | Sender check for the three names | Copy to the Fedora 44 qube |
|---|---|---|
| built from `main`, table generated | exit status 0 | refused, exit status 84 |
| built from `main` with the change | exit status 2 | copied |

## The tested change

The change adds `NO_REBUILD_TABLE=1` to the two `make` calls in the Debian rules file. The RPM spec already passes that variable. The patch is in `patch-tested/`, and it is the change that the builds and the copy above tested. It has not been sent upstream.

The commit message of that patch says the names also fail on dom0. No run copied a file to dom0, so the records here don't show that part.

Regenerating the checked-in table from ICU 76 would let Fedora qubes accept these names too. But Debian builds would still follow the ICU of their build host unless the change above is applied as well. That choice is for the maintainers.

## Where the code is

| What | Where |
|---|---|
| The Debian build doesn't pass the variable | [`debian/rules`, lines 12 to 17][rules] |
| The RPM build passes it | [`rpm_spec/qubes-utils.spec.in`, lines 102 to 111][spec] |
| The table is generated again unless the variable is set | [`qrexec-lib/Makefile`, lines 34 to 42][makefile] |
| The sender picks the service from the status of its check | [`qubes-rpc/qvm-copy`, lines 100 to 108][qvm-copy] in qubes-core-agent-linux |

[rules]: https://github.com/QubesOS/qubes-linux-utils/blob/3272160ced6ab83cdb43549c19b9e0c049f52e13/debian/rules#L12-L17
[spec]: https://github.com/QubesOS/qubes-linux-utils/blob/3272160ced6ab83cdb43549c19b9e0c049f52e13/rpm_spec/qubes-utils.spec.in#L102-L111
[makefile]: https://github.com/QubesOS/qubes-linux-utils/blob/3272160ced6ab83cdb43549c19b9e0c049f52e13/qrexec-lib/Makefile#L34-L42
[qvm-copy]: https://github.com/QubesOS/qubes-core-agent-linux/blob/e1cf5585c03149ec9e331983515b0431779f2da0/qubes-rpc/qvm-copy#L100-L108

The first three links point at qubes-linux-utils `main`, commit `3272160c`. The branch `release4.3` (`252cbdb3`) has the same content in these three files.

## Check your own system

`python3 scripts/uni.py`, run in a qube, prints a JSON object. Its `count` is 116248 in a Debian 13 template and 115608 in a Fedora 44 template.

To see the failure, put a file with one of the 640 characters in its name into a Debian 13 qube and copy it to a Fedora qube. The log of the second run shows the script that creates such files.

## Why no security impact is claimed

The check that protects the receiver holds. A Fedora receiver refuses the name, and nothing is written.

A Debian 13 receiver accepts these names from a Debian 13 sender without the all-names variant. The characters are ordinary letters and digits of scripts the table already allows. None of them is a formatting character, and none is written right to left. A Fedora sender delivers the same names to a Debian 13 qube anyway, through the variant that accepts every name.

## Related reports

On 14 December 2026, a GitHub search found no report of this in the Qubes issue tracker or repositories ([`logs/issue-search-2026-12-14.log`](logs/issue-search-2026-12-14.log)). Two closed issues show the same error line for other reasons. [QubesOS/qubes-issues#8332](https://github.com/QubesOS/qubes-issues/issues/8332) led to the `+allow-all-names` variant. [QubesOS/qubes-issues#9506](https://github.com/QubesOS/qubes-issues/issues/9506) was about the file manager action in a Fedora 39 qube.

## Not tested

- A copy to dom0.
- A running Debian 12 qube. The Debian 12 library was taken from the repository package and enumerated outside a qube.
- `qvm-move`.
- Copies from the other Debian 13 templates. The freshly installed `debian-13` and `debian-13-minimal` templates have the same larger table, as the [generated tables of the template comparison](../QubesOS__templates__debian-minimal-gnome-comparison/difference-tables.generated.md#libqubes-pure-file-name-allow-list-fresh) show.
- A package built by the Qubes builder. The first run built the packages with `dpkg-buildpackage` in a container, and the second run built the library with `make`.

## Names in the logs

The test qubes had unique names on test systems that other tests share. The logs show them with the prefix `test-` for the first run and `check-` for the second.

| Name in the logs | Role |
|---|---|
| `test-usrc` | sending qube, first run |
| `test-udst` | receiving qube, first run |
| `test-d13x` | clone of the `debian-13-xfce` template with the current Qubes packages |
| `check-deb`, `check-fed` | the Debian 13 and the Fedora 44 qube of the second run |

In the names of test files, a short tag reads `tst` now (`tstv` in the second run). It has the length of the original tag and was replaced in the byte dumps too, so every size and offset in the logs still fits. Host names and work directories were replaced in the same way. Nothing else was changed.

The copy log of the first run is cut from a longer run log at its section headers and holds the five copy sections. The two logs of the second run each hold the header of its run log and the section for this finding.

## Files

- [`logs/first-pass/copy-runs-bare-metal.log`](logs/first-pass/copy-runs-bare-metal.log): the copies on bare metal, in five sections. The last two are the runs with the rebuilt library.
- [`logs/first-pass/enumeration/`](logs/first-pass/enumeration/): the output of `uni.py` for the two templates and for the Debian 12 package, and the list of the 640 code points in groups, with one example name per group.
- [`logs/first-pass/build-arms/`](logs/first-pass/build-arms/): the three package builds, the enumeration of each built library, and the output of the library test.
- [`logs/second-pass/copy-and-enumeration.log`](logs/second-pass/copy-and-enumeration.log): copies, enumeration and the policy log lines of the second run.
- [`logs/second-pass/enumeration-summary.json`](logs/second-pass/enumeration-summary.json): the set comparison of the second run.
- [`logs/second-pass/container-builds.log`](logs/second-pass/container-builds.log): the three builds of the second run.
- [`logs/issue-search-2026-12-14.log`](logs/issue-search-2026-12-14.log): the search for existing reports.
- [`patch-tested/`](patch-tested/): the tested change.
- [`scripts/`](scripts/): `uni.py`, and the script that built and enumerated the packages.

Models used: finding by Claude Opus 5.5, verification by Gemini 4 Neon, Claude Fable 5.2 and Claude Fable 5.1, patch by Claude Opus 5.5, review by GPT 6.3 Astra, Gemini 4 Neon, Gemini 4 Carbon and Claude Opus 5.5, text by Claude Fable 5.2, revision by Claude Fable 5.1 and Claude Opus 5.5.

Written with AI assistance.
