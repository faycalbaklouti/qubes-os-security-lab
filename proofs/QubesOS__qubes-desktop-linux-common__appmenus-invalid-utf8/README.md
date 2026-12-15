# One desktop file with invalid UTF-8 stops a qube's menu updates

One desktop entry file with invalid UTF-8 stops the automatic menu updates of its qube. New applications from later package installs then don't appear in that qube's menu in dom0. The update that the qube starts fails in dom0 with a `UnicodeDecodeError`, and nothing from that update is applied, not even unrelated new applications. The script that runs in the qube after a package install still ends with status 0, so its exit status doesn't show the failure. An update started from dom0 still works, because that path skips the bad line.

This is a low-priority reliability bug (`bug:low`) in dom0 code that is the same for every template. No security impact is claimed: the qube only loses its own menu update. It was not sent upstream, and a search found no report of it.

## Setup

Both runs used one Qubes OS 4.3.2 system that runs in a virtual machine, with KSM on at its host. Dom0 had `qubes-desktop-linux-common` 4.3.1-1.fc41 and `qubes-core-dom0` 4.3.53. The first run used a clone of the `debian-13-xfce` template, the second an app qube based on that template. The second run was done independently of the first, by another model. No result on this page depends on timing or memory accounting.

## Result

The qube starts a menu update with the service `qubes.SyncAppMenus`. A template does this after a package install or removal, through its `qubes.PostInstall` script. The first run started the update that way, three times in a row:

| Step | Desktop files added in the qube | New entries in dom0 afterwards |
|---|---|---|
| A | one plain entry | that entry |
| B | a second plain entry, and one entry whose `Comment` line holds the bytes 0xff 0xfe | none |
| C | the entry with the bad bytes removed again | the second plain entry |

The script in the qube ended with status 0 in all three steps. The second run called the service directly, with its own files, and saw the status of each call. The status was 0 with a new entry in A and 1 with no new entry in B. In C the second run removed the bad file and added a third plain entry, and the status was 0 again.

Fed a similar entry on standard input, the dom0 tool ends like this:

```text
  File "/usr/lib/python3.13/site-packages/qubesappmenus/receive.py", line 132, in get_appmenus
    untrusted_line = sys.stdin.readline(appmenus_line_size)
  File "<frozen codecs>", line 325, in decode
UnicodeDecodeError: 'utf-8' codec can't decode byte 0xff in position 86: invalid start byte
```

Both runs also started an update from dom0 (`qvm-sync-appmenus` with the name of the qube) while a bad file was in place. The first run did this in a separate check before steps A to C, with files of its own. The second run did it between B and C. Each time dom0 created the plain entry and the entry with the bad bytes. The log of the first run shows that entry without its `Comment` line.

## Cause

`get_appmenus()` in [`qubesappmenus/receive.py`][receive] has two branches.

| Update started by | How the lines are read | A line that doesn't decode |
|---|---|---|
| the qube, over standard input | as UTF-8 text, one line at a time | raises `UnicodeDecodeError` if it isn't valid UTF-8, and the tool exits |
| dom0 | as bytes, then decoded as ASCII | is skipped, also when it is valid UTF-8 that isn't ASCII |

The qube side sends the bytes of the desktop files unchanged. The link points at `main` (`992d022c`). The file is the same in tag `v4.3.1`, the version installed in dom0.

[receive]: https://github.com/QubesOS/qubes-desktop-linux-common/blob/992d022cd39bc4523d67d62d52f2f4374b6ff0e1/qubesappmenus/receive.py#L124-L156

If the tool read standard input as bytes and skipped the lines that don't decode, as its other branch does, both paths would accept the same input. No such change was built or tested.

## Why no security impact is claimed

The failing process is started once per call and exits before it writes anything. The only effect is that the menu of the calling qube is not updated.

The second run also fed the dom0 tool hostile values, in the form in which the service delivers them. One entry had a name with shell syntax and a non-ASCII letter, and an icon path that points to a parent directory. Another entry was named `..`. Dom0 dropped the first entry, because its name didn't pass the filter. It wrote the second into the menu directory of that qube, with a start command that dom0 builds itself.

## Check your own system

The second run used these commands in a test qube. The second line creates the bad file, and the third starts the update and prints its status:

```sh
mkdir -p /home/user/.local/share/applications
printf '[Desktop Entry]\nType=Application\nName=TSTV Bad\nComment=bad \377\376 bytes\nExec=true\n' > /home/user/.local/share/applications/tstv-bad.desktop
qrexec-client-vm dom0 qubes.SyncAppMenus /etc/qubes-rpc/qubes.GetAppmenus; echo sync_rc=$?
```

The status is 1 while the file exists. Removing the file brings the updates back, and the same call then prints 0:

```sh
rm /home/user/.local/share/applications/tstv-bad.desktop
qrexec-client-vm dom0 qubes.SyncAppMenus /etc/qubes-rpc/qubes.GetAppmenus; echo sync_rc=$?
```

## Related reports

On 14 December 2026, a GitHub search found no report of this in the Qubes issue tracker or repositories ([`logs/issue-search-2026-12-14.log`](logs/issue-search-2026-12-14.log)).

## Not tested

- A Fedora caller with the dom0 side checked. The first run started an update from a Fedora 44 clone with a bad file present, but its checks looked at a dom0 directory that doesn't exist on this release. The failing code runs in dom0 and doesn't depend on the template.
- A fix.
- How often real packages ship such files.

## Names in the logs

The test qubes had unique names on a test system that other tests share. The logs show the template clone of the first run as `test-fp-d13` and the qube of the second run as `check-deb`. In the names of test files, a short tag reads `tst` now (`tstv` in the second run). It has the length of the original tag and was replaced in the byte dumps too, so the byte position in the error message still fits. Host names were replaced in the same way. Nothing else was changed. The log of the second run holds the header of its run log and the section for this finding. That header also starts `check-fed`, the Fedora 44 qube of the second run, which this finding doesn't use.

## Files

- [`logs/first-pass/utf8-ab.log`](logs/first-pass/utf8-ab.log): steps A, B and C.
- [`logs/first-pass/traceback.log`](logs/first-pass/traceback.log): the dom0 tool fed directly, without and with the bad line.
- [`logs/first-pass/followup-d13.log`](logs/first-pass/followup-d13.log): the update started from dom0 with a bad file present, and the entries it wrote.
- [`logs/second-pass/status-and-hostile-values.log`](logs/second-pass/status-and-hostile-values.log): the same steps in the second run, its error output, the update from dom0, and the hostile values.
- [`logs/issue-search-2026-12-14.log`](logs/issue-search-2026-12-14.log): the search for existing reports.

Models used: finding by Claude Opus 5.5, verification by Gemini 4 Neon, Claude Fable 5.2 and Claude Fable 5.1, review by GPT 6.3 Astra, Gemini 4 Neon, Gemini 4 Carbon and Claude Opus 5.5, text by Claude Fable 5.2, revision by Claude Fable 5.1 and Claude Opus 5.5.

Written with AI assistance.
