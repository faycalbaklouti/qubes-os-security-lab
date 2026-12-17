# UPSTREAM-DELTA-20261217T0257Z: review of the 17 Dec 02:57 UTC refresh

The refresh found 10 new commits in 4 repositories: 6 real changes and 4 merge commits. None of them is a possible security issue, so this lane has no leads. Two of them are hardening notes: the new dom0 tool `qvm-set-wallpaper` and the rewrite of the Thunderbird add-on. None of the 10 commits conflicts with, supersedes or needs a rebase of any open PR or queued item of ours. Our only PR in these repositories that changed state, qubes-app-linux-img-converter#27, was merged on 16 Dec 20:55 UTC, before this range. The maintainer merged exactly the tree our judge pushed.

skills loaded: qubes-code-quality qubes-description-quality clear-human-communication 2026-12-17T03:07Z (no edits were made in any repository, so no repository guide applies)

## Commits

| Repo | Commit | What changed | Security relevance | Effect on our items |
|---|---|---|---|---|
| openqa-tests-qubesos | `c99d5eb50c3b` (fepitre) | Adds `app-linux-split-ssh` to the PR test templates and to `utils/github_package_mapping.json` (`qubes-split-ssh`, `qubes-split-ssh-dom0`). | None. This is openQA job configuration and crosses no Qubes boundary. | Our PR #70 (`api/gitlab_api.py`) still applies cleanly on the new head `b80457c18ce3`, so it needs no rebase and no new proof. Side effect: openQA can now run on split-ssh PRs, including our open QubesOS/qubes-app-linux-split-ssh#3. Nothing to do; watch for a result. |
| openqa-tests-qubesos | `b80457c18ce3` | Merge of origin/pr/53 (the commit above). | None. | Same as above. |
| qubes-app-linux-img-converter | `61fb77f5b640` (hippalectryon) | New dom0 tool `qvm-set-wallpaper VMNAME SRC`. It fetches an image from a qube through `qubesimgconverter.Image.get_from_vm()` (`qubes.GetImageRGBA`), writes a PNG with `gm convert` and sets it as the XFCE, GNOME or KDE wallpaper. Also adds it to the dom0 spec. Fixes qubes-issues#215. | Hardening note. This is a new dom0 consumer of qube-supplied data, the qube to dom0 boundary, but it uses the same parser as `qvm-get-image`. `get_from_stream` checks the header with a regex, caps the size at 8192x5120 and requires the exact RGBA length. dom0 only writes a PNG from raw pixels (`gm convert -size WxH rgba:-`) and never parses the original file. One design point remains, but the user accepts it by running the tool: a compromised source qube picks the pixels of a dom0 wallpaper, which has no qube border, so it could draw a still image of a fake dom0 window. It can't capture input, and it takes a user command naming that qube. Not a finding. Details below. | None. PR #27 changed `qvm-convert-img.gnome` only, is merged and doesn't overlap. |
| qubes-app-linux-img-converter | `a0f752e` | Merge of origin/pr/26 (the commit above). | None. | None. |
| qubes-app-linux-img-converter | `75af5cf5c373` (marmarek) | `.gitlab-ci.yml`: drops R4.2, adds devel. | None (CI only). | None. |
| qubes-app-linux-input-proxy | `b621ad6545dc` (fepitre) | `qubes-input-trigger.sudoers`: the four `NOPASSWD: /bin/systemctl --no-block start qubes-input-sender-*@event[0-9].service` rules move from user `user` to group `%qubes`, so a renamed default user still works (qubes-issues#7984, #2372). | None. The rule lives in the sending qube (usually sys-usb) and still lets its user start only the four sender units. dom0's `qubes.Input*` policy still decides whether input is accepted. core-agent-linux adds only the default user to `qubes` (`rpm_spec/core-agent.spec.in:483-486`, `debian/qubes-core-agent.preinst:41-53`), and root inside a qube is not a Qubes boundary. `visudo -cf` passes. | None. We have no PR or queued item in this repository. |
| qubes-app-linux-input-proxy | `7d6ceb8` | Merge of origin/pr/43 (the commit above). | None. | None. |
| qubes-app-thunderbird | `2e1848a7cbf1` (hippalectryon) | Rewrites the XUL add-on, which doesn't load in Thunderbird 78 or newer, as a MailExtension (TB 102+). A Python native-messaging host `/usr/lib/qubes/qubes-attachment-host` writes the attachments to a `mkdtemp` directory and runs `/usr/bin/qvm-open-in-dvm` or `/usr/lib/qubes/qvm-copy-to-vm.gnome` on them. The "open attachments in a disposable by default" option is dropped. | Hardening note. Untrusted mail still reaches only the mail qube. A user click hands the file to the existing `qubes.OpenInVM` (@dispvm) or `qubes.Filecopy` (dom0 policy) path. No new boundary is crossed. The host maps the action to one of two fixed commands, reduces each name with `basename` and `lstrip('.')`, and passes absolute paths. In the harness, no hostile name escaped the directory and every malformed message got a clean error. The dropped option was not working on any supported template, because the old add-on doesn't load in TB 78+. `qubes.StartApp` applies the `app-dispvm` service by switching `XDG_DATA_DIRS` to `/usr/share/qubes/xdg-override` (core-agent-linux `qubes-rpc/qubes.StartApp:24-38`), which supports the commit's statement that this service now covers the option. | None. We have no PR or queued item in this repository. Advisory 41's coverage ledger lists qubes-app-thunderbird as verified clean, but that covered the old XUL code. This review covers the new code. |
| qubes-app-thunderbird | `586fc1bf7f96` (marmarek) | `.gitlab-ci.yml`: drops R4.1 and R4.2, adds R4.3 and devel. | None (CI only). | None. |
| qubes-app-thunderbird | `e9a2fb7` | Merge of origin/pr/19 (the rewrite). | None. | None. |

## Our items in these repositories

| Item | State | Effect of this delta | Action needed |
|---|---|---|---|
| QubesOS/qubes-app-linux-img-converter#27 (`bug:low`) | Merged 2026-12-16 20:55:28 UTC (anonymous API) as `bff28bc2a66e`, tree `8ac32095176b`, which is the tree from the judge's push record. The maintainer changed nothing. The commit is already in the old base `6daae099118c`, so it is not part of this range. | None. | None from this lane. `docs/submissions.md` still shows its state as `-`, so the next refresh should show it as merged. |
| JUDGE-QUEUE/items/RESUBMIT-V3-app-linux-img-converter-PR-27.json (pr-revision) | `done/` says posted (pushed `bff28bc2a66e`). | Obsolete: the PR is merged. | The orchestrator can retire the copy left in `items/`. Its PR-27/PR-27.bundle is also no longer on disk. |
| JUDGE-QUEUE/items/EXP-U13-ver-img-converter-mv-T-pr.json (new-pr, same fix) | `done/` has a posted record. | Obsolete: the fix is merged through #27. | Retire the copy in `items/` so no one opens a second PR for it. |
| QubesOS/openqa-tests-qubesos#70 (`sec:low`, open, head `077adcd14c34`) | Open, MERGEABLE in the 02:43 UTC snapshot, no reviews. | None: the patch applies cleanly on `b80457c18ce3`, and upstream touched `templates.json` and `utils/github_package_mapping.json` only. | None. |
| JUDGE-QUEUE/items/RESUBMIT-V3-openqa-tests-qubesos-PR-70.json (pr-keep) and EXP-U46-FABLE-PR.json (new-pr that became #70) | `done/` says posted. | None. | None. |
| JUDGE-QUEUE/items/EXP-U46-ver-openqa-repo-artifact-unpack-pr.json (new-pr, `sec:low`, branch fix/safe-repo-artifact-unpack) | Not in `done/`. Its `.patch` applies cleanly on `b80457c18ce3`. | None from this delta. | Not caused by this delta, but the orchestrator should see it. The item's notes say it supersedes the held symlink item. Open PR #70 comes from that same branch, `fix/repo-artifact-symlinks`, and fixes the same unpack problem. Posting it as a new PR would give us two PRs for one problem. It should go out as a revision of #70, or be dropped. Its planned `fix-safe-repo-artifact-unpack.bundle` is also missing from `EXP-U46-ver/finding-01/patch/`, which holds only the `.patch`. |
| JUDGE-QUEUE/held/EXP-U46-openqa-repo-artifact-symlinks-pr.json | Held (withdrawn). | None. | None. |
| QubesOS/qubes-app-linux-split-ssh#3 (`sec:mid`, open) | Not in these repositories, but openqa commit `c99d5eb50c3b` now maps split-ssh packages. | openQA can now run on this PR. | None. Watch for an openQA result. |
| JUDGE-QUEUE items EXP-U51-qubes-doc-gui-domain-admin-rights and EXP-U54-BSD-GUESTS-base-errata | Matched the keyword search only, because they mention Thunderbird or `GetImageRGBA`. | None. | None. |

No item of ours in qubes-app-linux-input-proxy or qubes-app-thunderbird: none in the GitHub snapshot (INDEX.json taken 2026-12-17T02:43:28Z), none in `docs/submissions.md`, and none among the queue's `items`, `claimed`, `done` and `held` entries.

## Checks run

All checks ran on aws2 in scratch under /srv/lanes/UPSTREAM-DELTA-20261217T0257Z/scratch/, with the files taken from the upstream commits. Full output is in `test-output.txt` in this lane dir.

| Check | Result |
|---|---|
| qubes-linux-utils `imgconverter` unit tests (`python3 -m unittest qubesimgconverter.test`, origin/main `3272160`) | `Ran 14 tests ... OK`, including `test_12_get_from_stream_too_big` and `test_23_get_from_stream_header_too_long` |
| `qvm-set-wallpaper` from `61fb77f5b640`, run with a fake `qubesadmin` whose qube answers through a real pipe | Valid 4x2 frame: PNG written (`ok.out PNG 4x2 ... 8-bit`), and with no desktop set the tool exits with "Unsupported desktop environment, image saved to ...". 9000x9000 header: "Image size constraint violation". Short data: "Image data length violation (is 10, should be 32)". PNG bytes instead of a header: "Image format violation". Unknown qube: "No such VM". |
| `qubes-attachment-host` from `2e1848a7cbf1`, harness with the two commands swapped for a stub that records its arguments | `../../../../tmp/ud-escape` became `ud-escape`, `/etc/passwd` became `passwd`, `..`, ` .. `, empty and missing names became `attachment`, `.bashrc` became `bashrc`, `-rf` stayed `-rf` but as an absolute path, `a\b` became `a_b`, and duplicates became `dup.txt`, `dup_1.txt`, `dup_2.txt`. Unknown actions `rm` and `__class__` were refused. Empty file list: "no files". Bad base64: "Incorrect padding". A NUL byte: "embedded null byte". No file escaped the temporary directory, and the directory was removed afterwards. |
| `visudo -cf` on the new `qubes-input-trigger.sudoers` | `parsed OK`, 4 `%qubes` rules |
| `py_compile` on both new Python programs | OK |

Not done: no live run in a Qubes OS 4.3.2 dom0 for `qvm-set-wallpaper`, and none in Thunderbird for the MailExtension. The verdicts above rest on source reading and the harnesses, not on live runs. None was needed for a verdict of "no issue". A live run would matter only if someone wants functional proof that the add-on loads from its system extension directory in current Thunderbird.

## Minor notes for the tracker (not security, nothing queued)

- `qubes-attachment-host`: an attachment name longer than 255 bytes makes the whole action fail ("File name too long"), because `safe_name()` doesn't shorten names. This is functional and low impact. It stays here, because non-security submissions are stopped and this is code we didn't write.
- `qvm-set-wallpaper`: a qube supplies the pixels of a dom0 surface that has no qube border. This is the user's explicit choice, and the tool's epilog already names the trust question (it decodes in the source qube). Worth one line in the docs if the feature gets a docs page. Nothing to report.

## Model record

| Step | Model |
|---|---|
| Commit review, classification, effect on our items | Claude Opus 5.5 (`anthropic/claude-opus-5-5`, this session; no refusal fallback answered) |
| Harness scripts and checks | Claude Opus 5.5 |
| This summary | Claude Opus 5.5 |

No text, patch or queue item was prepared for posting, so the council, style-check and second-family review steps don't apply. This is an internal lane note.
