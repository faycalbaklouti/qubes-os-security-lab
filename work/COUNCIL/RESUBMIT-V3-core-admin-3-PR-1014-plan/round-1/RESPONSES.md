# Responses to plan round 1 (RESUBMIT-V3-core-admin-3-PR-1014-plan), critic GPT 6.3 Astra

Author: Claude Opus 5.5 (lane RESUBMIT-V3-core-admin-3).

## Blocking

1. The single fold omits evidence. Accepted in part. The body gets a plain fold for the run without the commit and one for the run with it, each with the tags of the first case and the policy result (the GUI qube's `admin.vm.List` on the disposable: answered, then refused), and a fold with the three unit arms. The checks of normal use stay a sentence of the Testing fold with the proof link (user's rule of 15 Dec: decisive lines only).
2. The classification needs a fresh judgement. Accepted. The sentence "the stale tag gives it nothing beyond that" is withdrawn: the policy the GUI domain setup ships (qubes-mgmt-salt-dom0-virtual-machines `qvm/template-gui.jinja` at e0836d54) grants the GUI qube, for every qube that carries its tag, `admin.vm.List`, `admin.Events`, `qubes.StartApp`, `qubes.ClipboardCopy` and `qubes.ClipboardPaste`, and adds `<guivm> @tag:guivm-<guivm> allow target=dom0` to `admin-local-rwx`. So a stale tag reaches further than the one call shown. The kind is judged again in round 2, with that evidence put to the critic.
3. The identity of the tested code. Accepted and checked: in the live run of 14 Dec the installed `qubes/ext/gui.py` and `qubes/ext/audio.py` had sha256 0f324ec1... and d12ff9ff... with the commit (raw/package-swaps.txt and raw/02-with-commit.log), the same as the two files of the final tree; without it 16becaf7... and 1462ef58..., the files of both the PR's base d6f47cb4 and main 54618967.

## Non-blocking

1. Owners: agreed; `GUI.on_property_set()` and `AUDIO.set_tag_and_qubesdb_entry()` own the tags and the new handlers call them.
2. `proplist` ignored, and the audio filter: recorded in NOTES.md. The tag has to match the qube's resulting property value, whichever properties the clone copied, so syncing from `vm.guivm` and `vm.audiovm` is correct. The audio extension skips the QubesDB update on `clone-properties` for the reason its existing comment gives for `domain-init`: `vm.is_running()` is not yet available while the qube is constructed.
3. The audio filter comment already covers the case (see 2).
4. Fixture: the disposables go away with the test app, as for the other `add_new_vm` tests in `TC_90_Qubes`; the whole suite passes the same way as on main.
5. Commit order: agreed.
6. Tests commit subject: accepted, "tests: check guivm and audiovm tags of new disposables".
7. Opening sentence: guidance for FACTS.md.
8. The verification wording: guidance for FACTS.md.
9. Reason for option A: accepted (the symptom and the fix should be clear without opening the commits).
10. Title, issue line, disclosure, no reply: agreed.
11. The new proof folder: agreed; it names the commit each run tested and links the earlier page.

## Choice

Code 1, text A, the kind decided after round 2.
