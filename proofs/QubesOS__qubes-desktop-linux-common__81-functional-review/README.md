# App menu migration: functional review

A second refresh can remove a standalone qube's Start shortcut. The new directory lookup also raises an exception with the qube objects used in integration tests.

Two model families verified the 14 functional, concurrency, performance, and packaging findings below. The security review (F1 and F2) is separate and awaits [second-family verification](#models-used).

The review covers [QubesOS/qubes-desktop-linux-common#81](https://github.com/QubesOS/qubes-desktop-linux-common/pull/81) at `496945d1ce` against `992d022cd3`. It uses [QubesOS/qubes-core-admin-client#534](https://github.com/QubesOS/qubes-core-admin-client/pull/534) at `02e525b17b` and checks the icon lookup in [QubesOS/qubes-desktop-linux-manager#353](https://github.com/QubesOS/qubes-desktop-linux-manager/pull/353) at `0c0a1996e0`.

## Blockers

| ID | Finding and evidence |
| --- | --- |
| B1 | **Refresh removes local menu entries.** With an empty archive returned by a test stand-in, the second refresh removed Start from the standalone qube. It also removed a locally synced editor entry from both standalone and AppVM fixtures. The base kept those entries.<br> [qubesappmenus/<wbr />\_\_init\_\_.py:126–138][b1] |
| B2 | **Directory lookup fails with server objects.** Offline tests used a real server-side template object with storage mocked. Both directory helpers worked on the base but raised `AttributeError` on the reviewed head. The client CLI uses a different object.<br> [qubesappmenus/<wbr />\_\_init\_\_.py:96–107][b2] · [qubesappmenus/<wbr />tests_integ.py:166–198][b2-tests] |

## Follow-up findings

| ID | Finding and evidence |
| --- | --- |
| N1 | **Inherited entries stop at an unreadable parent.** When a client fixture refused a read of the intermediate template's parent, only the qube and its immediate template contributed entries. Entries from the base template were missing.<br> [qubesappmenus/<wbr />\_\_init\_\_.py:140–164][n1] |
| N2 | **Cache replacement leaves a gap.** In a coordinated two-writer test, one writer saw the destination missing and one rename failed. In a separate single-writer test, a forced install error left no previous copy.<br> [qubesappmenus/<wbr />\_\_init\_\_.py:126–138][b1] |
| N3 | **A failed migration hides legacy entries.** After an injected copy error, the next load treated the destination as already migrated. The old files still existed, but the menu lookup did not list them.<br> [qubesappmenusext/<wbr />\_\_init\_\_.py:81–113][n3] |
| N4 | **Reusing a name can import a stale entry.** A creation fixture that reused a qube name copied an old entry that was still on disk. The test did not establish that normal deletion leaves such entries behind.<br> [qubesappmenusext/<wbr />\_\_init\_\_.py:168–191][n4] |
| N5 | **The app picker looks for icons in the old store.** Source comparison found the same old-path lookup on the manager head and its main branch. The picker can show a blank icon when the icon exists only in the new store. No GUI was rendered for this check.<br> [qubes_config/new_qube/<wbr />application_selector.py:146–167][n5] |
| N6 | **Queueing updates repeats template reads.** With caching off and 32 local children, the queue made 1,122 template-property reads. One walk through `derived_vms` made 34 on the same fixture. These are call counts, not timings.<br> [qubesappmenus/<wbr />receive.py:392–403][n6] |
| N7 | **Local lookup can take the remote path.** An offline client without a QubesDB name made one remote-fetch call in a fixture with a hostname other than `dom0`. This does not establish support for renaming dom0.<br> [qubesappmenus/<wbr />\_\_init\_\_.py:96–107][b2] |
| N8 | **The wrapper can succeed without writing an archive.** With the root branch selected and an empty group member list, a shell fixture observed exit status 0 and no output.<br> [qubesappmenus/<wbr />qubes.<wbr />GetAppMenuTemplates:8–15][n8] |
| N9 | **A hidden entry disappears on export.** The parser and local store accepted both `.editor.desktop` and `editor.desktop` in an offline round trip. Only `editor.desktop` survived export and import.<br> [qubesappmenus/<wbr />\_\_init\_\_.py:914–919][n9] |
| N10 | **An RPM upgrade reinstalls dropped icons.** All 19 dropped PNGs remained in the theme directory after an icon-only RPM upgrade. The package's icon directory contained only `qubes.png`. Erasing the new package left the 19 obsolete icons behind in the independent rerun.<br> [rpm_spec/<wbr />desktop-linux-common.spec.in:73–100][n10] |
| N11 | **A multi-qube export reads back only the first qube.** Direct CLI export wrote one archive per requested qube. The receiver stopped after the first archive. The service invokes the export for one qube at a time.<br> [qubesappmenus/<wbr />\_\_init\_\_.py:1001–1009][n11] · [qubesappmenus/<wbr />\_\_init\_\_.py:880–900][n11-reader] |
| N12 | **An icon field can be a placeholder rather than a path.** Without a custom icon, the CLI returned `%XDGICON%`. The manual promises a file path. The check also confirmed that a file-backed icon returned a path.<br> [doc/tools/<wbr />qvm-appmenus.rst:55–56][n12] |

## What passed and what wasn't tested

The offline runs used Python 3.12.3. All 40 desktop unit tests and 89 companion client unit tests passed with the pinned code. The desktop suite also passed with client release 4.4.3, which includes the reviewed client change. A separate round trip preserved a desktop entry and a PNG byte for byte.

The staged install matched the Debian manifest patterns. The RPC service had mode `0755` and the policy file `0644`. The icon upgrade used RPM 4.18.2 and xdg-icon-resource 1.1.3 with the reviewed icon payloads and scriptlets. The checks do not establish behavior on a live Qubes desktop or in a full distribution upgrade.

<details>
<summary>Passing desktop and companion client unit tests</summary>

```text
python3 -m unittest qubesappmenus.tests
Ran 40 tests in 0.839s
OK
python3 -m unittest qubesadmin.tests.devices qubesadmin.tests.errors qubesadmin.tests.features qubesadmin.tests.tags
Ran 89 tests in 0.009s
OK
```

Client release check:

```text
Successfully installed qubesadmin-4.4.3
Ran 40 tests in 0.950s
OK
```

</details>

<details>
<summary>Second refresh, server lookup, and CLI output excerpts</summary>

Base, second refresh:

```text
refresh 2 ['org.qubes-os.qubes-vm-settings._work.desktop', 'org.qubes-os.vm._work.qubes-start.desktop']
```

Reviewed head, second refresh and selected output from separate fixtures:

```text
refresh 2 ['org.qubes-os.qubes-vm-settings._work.desktop']
AttributeError: 'Qubes' object has no attribute 'local_name'
old exists: True listed after retry: []
requested: ['work', 'home'] read: ['work']
no custom icon: [['editor.desktop', 'Editor', '%XDGICON%']]
```

</details>

<details>
<summary>Queue template-property reads</summary>

```text
4 children; template reads (queue): 30
4 children; template reads (derived_vms): 6
16 children; template reads (queue): 306
16 children; template reads (derived_vms): 18
32 children; template reads (queue): 1122
32 children; template reads (derived_vms): 34
```

</details>

<details>
<summary>Staged file permissions and icon upgrade result</summary>

```text
755 regular file etc/qubes-rpc/qubes.GetAppMenuTemplates
644 regular file etc/qubes/policy.d/90-default-appmenus.policy
All manifest patterns checked
```

RPM verifier's count after the upgrade:

```text
19 removed, 20 theme PNGs, no removed PNG absent. Only extra: qubes.png.
```

</details>

## Models used

<details>
<summary>Models by review step</summary>

| Step | Model |
| --- | --- |
| Initial functional review and checks | GPT 6.3 Astra |
| Initial functional review and checks | Gemini 4 Neon |
| Cross-verification of Neon findings | GPT 6.3 Astra |
| Cross-verification of Astra findings | Gemini 4 Neon |
| Proof page writing | GPT 6.2 Sol |
| Proof page council review | Gemini 4 Neon |

Independent Claude verification is pending for the separate review and is not part of these results.

</details>

[b1]: https://github.com/QubesOS/qubes-desktop-linux-common/blob/496945d1cec977c2660b83a8d3ca480451595a98/qubesappmenus/__init__.py#L126-L138
[b2]: https://github.com/QubesOS/qubes-desktop-linux-common/blob/496945d1cec977c2660b83a8d3ca480451595a98/qubesappmenus/__init__.py#L96-L107
[b2-tests]: https://github.com/QubesOS/qubes-desktop-linux-common/blob/496945d1cec977c2660b83a8d3ca480451595a98/qubesappmenus/tests_integ.py#L166-L198
[n1]: https://github.com/QubesOS/qubes-desktop-linux-common/blob/496945d1cec977c2660b83a8d3ca480451595a98/qubesappmenus/__init__.py#L140-L164
[n3]: https://github.com/QubesOS/qubes-desktop-linux-common/blob/496945d1cec977c2660b83a8d3ca480451595a98/qubesappmenusext/__init__.py#L81-L113
[n4]: https://github.com/QubesOS/qubes-desktop-linux-common/blob/496945d1cec977c2660b83a8d3ca480451595a98/qubesappmenusext/__init__.py#L168-L191
[n5]: https://github.com/QubesOS/qubes-desktop-linux-manager/blob/0c0a1996e03901d88457bb3e79fd3b5f326c08f3/qubes_config/new_qube/application_selector.py#L146-L167
[n6]: https://github.com/QubesOS/qubes-desktop-linux-common/blob/496945d1cec977c2660b83a8d3ca480451595a98/qubesappmenus/receive.py#L392-L403
[n8]: https://github.com/QubesOS/qubes-desktop-linux-common/blob/496945d1cec977c2660b83a8d3ca480451595a98/qubesappmenus/qubes.GetAppMenuTemplates#L8-L15
[n9]: https://github.com/QubesOS/qubes-desktop-linux-common/blob/496945d1cec977c2660b83a8d3ca480451595a98/qubesappmenus/__init__.py#L914-L919
[n10]: https://github.com/QubesOS/qubes-desktop-linux-common/blob/496945d1cec977c2660b83a8d3ca480451595a98/rpm_spec/desktop-linux-common.spec.in#L73-L100
[n11]: https://github.com/QubesOS/qubes-desktop-linux-common/blob/496945d1cec977c2660b83a8d3ca480451595a98/qubesappmenus/__init__.py#L1001-L1009
[n11-reader]: https://github.com/QubesOS/qubes-desktop-linux-common/blob/496945d1cec977c2660b83a8d3ca480451595a98/qubesappmenus/__init__.py#L880-L900
[n12]: https://github.com/QubesOS/qubes-desktop-linux-common/blob/496945d1cec977c2660b83a8d3ca480451595a98/doc/tools/qvm-appmenus.rst#L55-L56

Written with AI assistance: GPT 6.3 Astra and Gemini 4 Neon checked the findings, and GPT 6.2 Sol wrote this page with review by Gemini 4 Neon and no human verification.
