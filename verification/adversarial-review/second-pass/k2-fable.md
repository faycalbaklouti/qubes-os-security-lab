# K2 review (fable lane): XSW-05 and XSW-06

Date: 2026-11-30. Lane: fable, done independently of the other model family.
Everything was read or run on the lab host. The live Qubes VM and the dom0-exec scripts were not used.

Short answer: both bugs are real in the code that ships today. Neither meets the strict bar for the "in threat model / QSB" folder as published. The advisory should be split in two, moved to folder 02 and rated LOW. Its workaround for XSW-06 must be corrected, because it does nothing on a default install.

Code versions used:

- qubes-core-agent-linux: upstream HEAD `573c5c0` (origin/main). Installed `qubes-core-agent-4.3.48` = tag `v4.3.48` = `e1cf558` (branch release4.3). The lab clone has no release4.3 tags, so the tag was fetched into scratch.
- qubes-core-admin: upstream HEAD `afb1946`. Installed `qubes-core-dom0-4.3.53` = tag `v4.3.53` = `16d5a73`.
- qubes-core-qubesdb: upstream HEAD `0e21ba3`. Installed `python3-qubesdb-4.3.3` = tag `v4.3.3` = `aeb3c8d`.
- Published fix on `fix/security-hardening`: agent `a36974c`, admin `8a21666`. The admin branch starts from `525f223`, 5 upstream commits behind HEAD; the exported patch still applies to HEAD with `git am`.

## (a) Verdict table

| Claim | Defect at HEAD (Y/N/PARTIAL, file:line@sha) | Installed tag affected | Attacker & preconditions | Common install? | Published evidence level | Patch verdict | Verdict | Severity | One-line reason |
|---|---|---|---|---|---|---|---|---|---|
| XSW-05 | Y. `qubes-rpc/qubes.StartApp:24@573c5c0` compares the bytes returned by QubesDB (`python/qubesdb.c:104@0e21ba3`) with a str, so the check is always false. For long IDs dom0 writes only that key (`qubes/ext/services.py:79@afb1946`). | Yes. qubes-core-agent 4.3.48 (`v4.3.48`, `e1cf558`): the file is byte-identical to HEAD. dom0 4.3.53 and python3-qubesdb 4.3.3 behave the same. | Someone who sends a malicious file or link and also has an exploit for the local viewer. The user must have (1) installed an app whose .desktop ID is longer than 37 characters, (2) typed `service.app-dispvm.<ID>` for it by hand, (3) started it from the Qubes menu, (4) not noticed that files open in the same qube. No qube boundary is crossed. | No. None of the 77 Fedora-shipped .desktop files in the installed fedora-44-xfce package set is longer than 37 characters. It needs a third-party app (4.1% of Flathub IDs) plus an opt-in, hand-typed service. | LIVE-PARTIAL (live: only the return type of `QubesDB.read()` and the text of the file) plus HARNESS (pytest with a fake QubesDB). No live end-to-end run. | Correct and minimal: one line, `== arg.encode()`. Pre-fix fail and post-fix pass reproduced. The commit also carries two unrelated fixes. | MOVE-OUT-OF-QSB to `advisories/02-outside-threat-model-worth-fixing/` (defect confirmed, HIGH to LOW) | LOW | Real silent failure of an opt-in hardening feature, but only for app IDs that no default template ships, with no cross-qube effect, no live demonstration, and a published example ID that does not exist. |
| XSW-06 | Y. `qubes/vm/dispvm.py:411` and `:421@afb1946` copy firewall and tags when the disposable is created; `is_preload_outdated` (`:570-608`) never compares them; `qubes/vm/mix/dvmtemplate.py:171-179` refreshes only on property changes and `:771` hands the stale qube out. | Yes. qubes-core-dom0 4.3.53 (`v4.3.53`, `16d5a73`): `dispvm.py:397`, `:405`, `:449-481` and `dvmtemplate.py:162-170`, `:716`. | Nobody can trigger it from a qube. The dom0 user must change the firewall or tags of a disposable template while it has preloaded disposables. The next 1 or 2 disposables from that template keep the old rules and tags, until they are used or the machine suspends or reboots. Who gains: malicious content opened in one of them, or a compromised qube that asks for a disposable in that window. | Partly. Preloading is on by default for default-dvm on machines with 15 GB RAM or more (1 preloaded qube, 2 from 32 GB). Changing that template's firewall or tags afterwards is uncommon. | HARNESS (a pytest that uses mock objects only) plus SOURCE. Nothing live: the "Live-verified" label covers XSW-05 only, and the lab snapshot had no preloaded disposable. | Correct but incomplete. It detects rule and tag drift on real objects (pre-fix fail, post-fix pass; 100 upstream tests pass on HEAD plus patch). It adds no refresh on firewall or tag events, ignores features, and the published workaround does nothing on a default install. | MOVE-OUT-OF-QSB to `advisories/02-outside-threat-model-worth-fixing/` (defect confirmed, HIGH to LOW; MEDIUM at most after a live capture) | LOW | Real stale-settings bug in a default-on feature, but it needs a dom0 settings change, lasts for 1 or 2 disposables, cannot be triggered by an attacker, and is backed only by a mock test. |

## (b) Notes per claim

### XSW-05: `service.app-dispvm.<app>` does nothing for app IDs longer than 37 characters

1. Decisive line, same at HEAD and installed (file sha256 `948247b3...` in both): `qubes-rpc/qubes.StartApp:24@573c5c0` and `:24@e1cf558`: `if qubes_db.read("/hash-app-dispvm/" + arg_hash) == arg:` where `arg` is a `str` taken from `sys.argv`.
2. The read returns bytes: `python/qubesdb.c:104@0e21ba3` (same line at `v4.3.3`, `aeb3c8d`): `PyObject *val = PyBytes_FromStringAndSize(value, value_len);`. In Python 3 `bytes == str` is always False, so line 24 never sets `force_open_dvm`.
3. The only other path is `StartApp:27-31`: `len(arg) <= 37 and qubes_db.read("/qubes-service/app-dispvm." + arg) is not None`. For long IDs dom0 never writes that key (`qubes/ext/services.py:96-103@afb1946`: `if len(service) > 48:` ... `continue`); it writes only `:79`: `vm.untrusted_qdb.write(f"/hash-app-dispvm/{app_hash}", app_name)`. `services.py` is identical at `v4.3.53`.
4. Checked by running both real sides together in scratch (real `services.py` writer, real `StartApp`, QubesDB stand-in that stores and returns bytes): IDs of 27 and 37 characters get the disposable handler; IDs of 38, 41, 45 and 47 characters do not. Same result with the installed tags; with the patch all six get it. So the comparison bug is confirmed and long IDs have no other working path.
5. What is lost: lines 33-38 are skipped. `XDG_DATA_HOME` and `GNOME_DESKTOP_SESSION_ID` stay set and `XDG_DATA_DIRS` is not replaced by `/usr/share/qubes/xdg-override`, the directory where `qvm-edit-in-dvm.desktop` (`Exec=/usr/bin/qvm-open-in-dvm -- %u`) is the only handler for every file type. The app keeps the qube's normal default programs.
6. What the user sees: a clicked link or attachment opens at once in a local program of the same qube, with the same border colour and qube name in the title. No disposable starts and there is no error. An attentive user sees it on the first try.
7. Documented, but not a GUI option: official docs, "Disposable customization", section "Make a particular application open everything in a disposable"; `qvm-service` man page (`doc/manpages/qvm-service.rst:258-272@5b0fa85`), which says "It is known to work with Thunderbird" and Element. In Qube Settings the Services tab lists only `supported-service.*` names plus "(custom...)" (`qubesmanager/settings.py:1836-1860@d7d1016`), so the user must type `app-dispvm.<ID>` by hand.
8. Real IDs over 37 characters: installed fedora-44-xfce package set matched against the Fedora 44 file lists: 77 `.desktop` files, 0 over 37. All of Fedora 44: 75 of 3798 (screensavers, COSMIC and Budgie panels, IBus helpers, `org.torproject.torbrowser-launcher.settings`). Debian 13 main: 158 of 3427, of which 143 are `in.lsp_plug.*` audio plug-in launchers. Qubes agent packages: none in `applications/`. Flathub: 141 of 3439 (4.1%), for example `com.github.IsmaelMartinez.teams_for_linux` (41) and `io.github.ungoogled_software.ungoogled_chromium` (47). Chrome web-app launchers such as `chrome-agimnkijcaahngcdmfeangnmldooml-Default` (45, from upstream issue #7421) also qualify.
9. The advisory's example `io.gitlab.librewolf-community.librewolf` (39) is not a real ID. Flathub has `io.gitlab.librewolf-community` (29 characters, not affected). The example in the earlier review, `com.github.xournalpp.xournalpp`, has 30 characters and is not affected either.
10. History: the hash key came with commit `06fd5a03` (2025-08-28, upstream issue #7421), whose main effect was that long-named apps can start at all. Before it, dom0 refused a service name over 48 bytes. So this feature has never worked for long IDs; 4.3 turned a loud failure into a silent one. No upstream report of the bytes/str bug was found.
11. Threat model: the file stays in the qube whose app already handles it. No qube-to-qube isolation is broken, and harm needs a second exploit against the local viewer. This is an opt-in hardening feature that fails open, not a QSB-class isolation break.
12. Patch: `== arg.encode()` is right (`None == b"..."` stays False, UTF-8 on both sides) and is one line. The published test fails on HEAD and on `v4.3.48` and passes on the fix branch. The exported patch applies to HEAD with `git am` and gives the same tree as the branch. Nit: commit `a36974c` also contains two unrelated fixes.
13. Workaround and self-check: the `sed` line is correct. But `/etc/qubes-rpc/qubes.StartApp` is `%config(noreplace)` (`rpm_spec/core-agent.spec.in:949@573c5c0`), so a hand-edited copy is not replaced by later package updates; the advisory should say so. The self-check only shows that the code is present. A user is affected only if a `service.app-dispvm.*` feature with an ID over 37 characters exists (dom0 one-liner in recipe 1).

### XSW-06: preloaded disposables keep the firewall rules and tags they were created with

1. The copy happens when the disposable object is created: `qubes/vm/dispvm.py:411@afb1946` `self.firewall.clone(template.firewall)` and `:421` `self.tags.update(template.tags)` (installed: `:397` and `:405@16d5a73`). It is not taken at first use. For a preloaded disposable, creation can be hours before use.
2. The staleness check, `dispvm.py:570-608@afb1946` (installed `:449-481`), looks at the private volume size, `vol.is_outdated()`, (HEAD only) the `ephemeral-storage` feature, and then only `for k in props.keys() & appvm_props.keys()`. It never looks at firewall rules, tags or other features.
3. Refresh triggers on the template: `qubes/vm/mix/dvmtemplate.py:171-179@afb1946` (installed `:162-170`): `@qubes.events.handler("property-reset:*", "property-set:*")` leads to `refresh_outdated_preload(delay=30)`. Others: shutdown of the template or disposable template, system suspend (all preloads dropped) and, at HEAD only, the `ephemeral-storage` feature. Nothing handles `firewall-changed` (the only handler, `qubes/vm/mix/net.py:758`, reloads the template's own rules) or tag changes (only `created-by-*` handlers exist).
4. Hand-out: `dvmtemplate.py:771@afb1946` (installed `:716`): `if outdated_reason := qube.is_preload_outdated():` discards, otherwise `dispvm = qube` and `break`. `use_preload()` (`dispvm.py:1069-1103`) attaches the network but does not copy the firewall again.
5. Checked with the real classes in scratch (upstream test fixtures, real `DispVM`, `Firewall`, `Rule`) on HEAD and on `v4.3.53`: template changed to `drop`, preloaded qube still `accept`; `is_preload_outdated()` returns `{}`; `request_preload()` hands out the stale qube. Refresh calls: 0 after `firewall-changed`, 0 after adding a tag, 1 after a property change. So no existing path refreshes or discards them. The defect is confirmed.
6. Is preloading on by default: yes on machines with 15 GB RAM or more. The first-boot option "Preload disposable qubes based on the default DispVM" is pre-selected there (`qubes-anaconda-addon` `utils.py:185-194` and `service/qubes.py:105@d19b7de`), and salt `qvm/disposable-preload.sls:28-32@e0836d5` sets the dom0 feature `preload-dispvm-max` to 2 (32 GB or more) or 1. That global value applies only to the system default disposable template.
7. Lab snapshot: dom0 has `preload-dispvm-max 2`, but the global `default_dispvm` is unset (`D None`), `default-dvm` has no `preload-dispvm` list and no net qube. So no preloaded disposable existed in the lab, and nothing about XSW-06 was observed live.
8. Size of the window: at most the preload count (1 or 2 by default). It closes when those qubes are used, at suspend, at reboot, or after any property change or template update. It only opens when the user changes firewall or tags on a template that preloads, which by default means editing `default-dvm` itself.
9. Impact: the next 1 or 2 disposables run with the old rules and tags, for example allow-all instead of drop. The code's own design note (`dispvm.py:181-182@afb1946`) says preloading "must be transparent, indistinguishable from working with normal (non-preloaded) unnamed disposable qubes", so this is a bug against the stated design. But the Qubes docs also say "Firewalling in Qubes is not intended to be a leak-prevention mechanism". QSB-047 did treat ineffective network limits on disposables as a problem ("we still consider this type of potentially ineffective network isolation to be a problem"), but that case was permanent and in the default setup; this one is short-lived and needs a settings change. No qube boundary is crossed.
10. Published evidence: the regression test builds the firewall from `types.SimpleNamespace(rules=["allow-all"])` and stubs the qube, so it is a mock harness. The "Live-verified" label in the advisory header is not true for this claim.
11. Patch hunk (12 lines in `is_preload_outdated`): works on real objects because `Rule.__eq__` compares `api_rule` (`qubes/firewall.py:436-439@afb1946`). On HEAD plus the exported patch: `{'firewall': ['rules']}`, `{'tags': ['restricted']}`, stale qube discarded, fresh preload not flagged, and upstream `dispvm`, `dvmtemplate` and `firewall` tests give 100 passed, 2 xfailed. The `hasattr` guards are dead code. Ignoring `created-by-`, `guivm-`, `audiovm-` tags is enough (`relayvm-` tags exist only on RemoteVM).
12. Patch gaps: no handler for `firewall-changed` or tag events, so stale qubes stay in memory until the next request, and that request then falls back to a slow, freshly created disposable; features copied at `dispvm.py:412-420` are still not compared; the fix branch is 5 commits behind HEAD (applies cleanly).
13. The published workaround (WORKAROUNDS section 8, step 2) is wrong. On a default install the per-template handlers stop early (`dvmtemplate.py:206` and `:255@16d5a73`: `if self.is_global_preload_set(): return`), so the command changes nothing (scratch: list still `disp42`, 0 cleanup calls). On a per-template setup it does flush, but leaves preloading switched off (max 0, was 2). Correct commands are in recipe 3.
14. Placement: a real dom0-side bug in a default-on feature, but it needs a legitimate dom0 settings change plus timing, an attacker cannot trigger it, and it has no live demonstration. That does not meet the strict QSB bar. Move it to folder 02 as LOW; MEDIUM at most if recipe 2 reproduces on a default install.

## What was run in scratch

Scratch directory: `/srv/qubes-lab/runs/2026-11-30-hostile2/scratch/k2-fable/`. No worktree was added to the read-only repos. Source trees were made with `git archive`; the release4.3 tags came from two bare clones kept in scratch.

- Trees: `admin-main` and `agent-main` (HEAD), `admin-4353` and `agent-4348` (installed tags), `admin-fix` and `agent-fix` (fix branch), `am-admin` and `am-agent` (HEAD plus the exported patch file applied with `git am`).
- `k2_startapp_e2e.py`: real `services.py` writer plus real `qubes.StartApp` reader, six app IDs.
- `test_k2_real.py`: real `DispVM`, `Firewall`, `Rule` on upstream's own test fixtures; stale hand-out, missing refresh, and whether a disposable's firewall is saved to disk.
- `test_k2_workaround.py`: the published workaround and a corrected one, for a global and a per-template preload setup.
- `longids_fedora.out`, `longids_debian.out`, `flathub_ids.json`: the app ID counts.

Results, copied from the runs:

```text
== k2_startapp_e2e.py, dom0 side v4.3.53 + qube side v4.3.48 (HEAD gives the same lines)
RESULT len=27 forced_dispvm_handler=True  dom0_wrote=['hash-app-dispvm', 'qubes-service'] id=net.thunderbird.Thunderbird
RESULT len=37 forced_dispvm_handler=True  dom0_wrote=['hash-app-dispvm', 'qubes-service'] id=xxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxx
RESULT len=38 forced_dispvm_handler=False dom0_wrote=['hash-app-dispvm'] id=yyyyyyyyyyyyyyyyyyyyyyyyyyyyyyyyyyyyyy
RESULT len=41 forced_dispvm_handler=False dom0_wrote=['hash-app-dispvm'] id=com.github.IsmaelMartinez.teams_for_linux
RESULT len=45 forced_dispvm_handler=False dom0_wrote=['hash-app-dispvm'] id=chrome-agimnkijcaahngcdmfeangnmldooml-Default
RESULT len=47 forced_dispvm_handler=False dom0_wrote=['hash-app-dispvm'] id=io.github.ungoogled_software.ungoogled_chromium
== same script, fix branch on both sides: all six lines say forced_dispvm_handler=True

== test_k2_real.py on v4.3.53 (HEAD gives the same lines)
RESULT fresh_preload_outdated={}
RESULT refresh_calls after_firewall_changed=0 after_tag_add=0 after_property_set=1
RESULT template_rules=['action=drop'] preloaded_rules=['action=accept']
RESULT outdated_after_firewall_and_tag_change={}
RESULT outdated_after_tag_change_only={} restricted_in_preload=False
RESULT request_preload=HANDED_OUT name=disp42 rules=['action=accept'] template_rules=['action=drop']

== test_k2_real.py on HEAD + exported patch
RESULT fresh_preload_outdated={}
RESULT refresh_calls after_firewall_changed=0 after_tag_add=0 after_property_set=1
RESULT outdated_after_firewall_and_tag_change={'firewall': ['rules']}
RESULT outdated_after_tag_change_only={'tags': ['restricted']} restricted_in_preload=False
RESULT request_preload=DISCARDED (falls back to a freshly created disposable)

== test_k2_real.py, is the disposable's firewall saved? (same on v4.3.53, HEAD and HEAD + patch)
RESULT disposable_dir_exists=True disposable_firewall_xml_exists=False save_calls=['test-vm']
RESULT in_memory_rules=['action=drop']
RESULT rules_after_reload_from_disk=['action=accept'] template_rules_after_reload=['action=drop']

== test_k2_workaround.py (same on v4.3.53, HEAD and HEAD + patch)
RESULT global_config: preload_list_after_workaround='disp42' remove_preload_excess_calls=0 scheduled=[] effective_max=2
RESULT local_config: preload_list_after_workaround='' remove_preload_excess_calls=1 scheduled=['scheduled'] effective_max_after=0 (was 2)
RESULT corrected_global_flush: preload_list_after='' cleanup_calls=1 events_fired=1
```

Test counts:

- Published `test_xsw05_*`: HEAD 1 failed, `v4.3.48` 1 failed, fix branch 1 passed.
- Published `test_xsw06_*`: HEAD 1 failed. Whole published file on HEAD plus exported patch: 3 passed.
- Upstream `qubes/tests/vm/dispvm.py` and `qubes/tests/vm/mix/dvmtemplate.py`: HEAD 47 passed, fix branch 47 passed, `v4.3.53` 27 passed and 1 skipped. With `qubes/tests/firewall.py` added, on HEAD plus exported patch: 100 passed, 2 xfailed.
- Exported patches: `qubes-core-agent-linux.patch` (6 commits) and `qubes-core-admin.patch` (2 commits) both apply to HEAD with `git am`. The agent result equals the fix branch tree. The admin result differs from the branch tree only in the 8 files that upstream changed after `525f223`.
- Not run: anything on the live VM, the full core-admin test suite, and the agent's shell and C tests (they do not touch these two hunks).

To run the scratch checks again:

```sh
S=/srv/qubes-lab/runs/2026-11-30-hostile2/scratch/k2-fable
T=admin-4353      # or admin-main (HEAD), am-admin (HEAD + exported patch)
cd $S/$T && PYTHONPATH=$S/$T:$S/qrexec-py PYTHONDONTWRITEBYTECODE=1 python3 -m pytest \
  $S/test_k2_real.py $S/test_k2_workaround.py -q -s -p no:cacheprovider --rootdir=$S/$T -k 'k2 or K2'
K2_ADMIN=$S/admin-4353 K2_AGENT=$S/agent-4348 PYTHONPATH=$S/qrexec-py PYTHONDONTWRITEBYTECODE=1 \
  python3 $S/k2_startapp_e2e.py
```

## PoC recipes for the live lab

None of these were run by this lane; the live VM belongs to another lane. Steps marked "lab only" are needed because the snapshot has no system default disposable template, `default-dvm` has no net qube, and `tcpdump` is not in the fedora-44-xfce package list.

### Recipe 1: XSW-05 end to end, no extra software

In a terminal of the qube `personal`:

```sh
mkdir -p ~/.local/share/applications
echo 'k2 test file' > ~/k2-test.txt
cat > ~/k2-probe.sh <<'EOF'
#!/bin/sh
# write down the handler search path this app really got, then open a file the normal way
printenv XDG_DATA_DIRS > "$HOME/$1.env"
gio open "$HOME/k2-test.txt"
sleep 60
EOF
chmod +x ~/k2-probe.sh
for id in k2short k2-long-application-identifier-0123456789; do
  printf '[Desktop Entry]\nType=Application\nName=%s\nExec=%s/k2-probe.sh %s\n' "$id" "$HOME" "$id" \
    > ~/.local/share/applications/$id.desktop
done
```

The second ID has 41 characters. In dom0:

```sh
qvm-prefs personal default_dispvm default-dvm      # lab only
qvm-features personal service.app-dispvm.k2short 1
qvm-features personal service.app-dispvm.k2-long-application-identifier-0123456789 1
qvm-run -p personal 'qubesdb-read /qubes-service/app-dispvm.k2short; qubesdb-list /hash-app-dispvm/'
qvm-run --service personal qubes.StartApp+k2short &
qvm-run --service personal qubes.StartApp+k2-long-application-identifier-0123456789 &
sleep 20
qvm-run -p personal 'for f in ~/k2*.env; do echo "$f: $(cat "$f")"; done'
qvm-ls --running --raw-list | grep '^disp'
```

- Before the fix: `k2short.env` contains `/usr/share/qubes/xdg-override` and the test file opens in a new disposable. The long ID's `.env` file contains something else (the qube's normal directories) and the test file opens in a local editor inside `personal`. That difference is the bug.
- Fix, in `personal` as root: the `sed` line from WORKAROUNDS section 8 step 1. It lasts until the qube restarts; apply it in the template to keep it.
- After the fix: run the two `qubes.StartApp` lines again. Both `.env` files contain `/usr/share/qubes/xdg-override` and both open a disposable.
- Clean up: `qvm-features -D personal service.app-dispvm.k2short`, the same for the long name, `qvm-prefs -D personal default_dispvm`, and in the qube `rm -f ~/k2* ~/.local/share/applications/k2*.desktop`.

A better "Am I affected?" check for dom0. It prints a line only for a rule that is silently not applied:

```sh
for vm in $(qvm-ls --raw-list); do
  qvm-features "$vm" 2>/dev/null | awk -v vm="$vm" '$1 ~ /^service\.app-dispvm\./ {
    id = substr($1, 20); if (length(id) > 37 && $2 != "") print vm ": " id " (" length(id) " characters) is NOT protected" }'
done
```

### Recipe 2: XSW-06 end to end, on a test template so `default-dvm` and `sys-firewall` are left alone

dom0, terminal 1:

```sh
qvm-create --class AppVM --template fedora-44-xfce --label red k2-dvm
qvm-prefs k2-dvm template_for_dispvms True
qvm-prefs k2-dvm netvm sys-firewall
qvm-features dom0 preload-dispvm-threshold 0       # lab only, so low free memory does not skip preloading; set 1638 again afterwards
qvm-features k2-dvm preload-dispvm-max 1
until D=$(qvm-features k2-dvm preload-dispvm 2>/dev/null) && [ -n "$D" ] && qvm-check -q --paused "$D"; do sleep 3; done
echo "preloaded: $D"; qvm-firewall "$D" list --raw
```

Tighten the template and look. No network is needed for this part:

```sh
qvm-firewall k2-dvm add --before 0 drop
qvm-firewall k2-dvm list --raw          # action=drop comes first
qvm-firewall "$D" list --raw            # BUG: still only action=accept
qvm-tags k2-dvm add k2-restricted
qvm-tags "$D" list | grep -c k2-restricted     # BUG: 0
```

Use the disposable and look at what `sys-firewall` enforces for it:

```sh
qvm-run -p --dispvm=k2-dvm 'hostname; ping -c 3 -W 2 9.9.9.9 >/dev/null 2>&1; echo PING_RC=$?; sleep 40' &
sleep 15
IP=$(qvm-prefs "$D" ip)
qvm-run -p -u root sys-firewall "nft list chain ip qubes-firewall qbs-$(echo "$IP" | tr . -)"
```

- Before the fix: `hostname` prints the name in `$D`, so the stale preloaded qube was handed out. Its chain starts with `accept`, with no `drop` before it. `PING_RC=0` if the lab has outbound ICMP. A second run of the `qvm-run` line gets a freshly made qube whose chain starts with `drop`.
- Packet view, optional, needs `tcpdump` in `sys-firewall` (terminal 2, start it before the `qvm-run` line): `qvm-run -p -u root sys-firewall 'timeout 60 tcpdump -lni eth0 "icmp[icmptype] = icmp-echo and dst host 9.9.9.9"'`. Before the fix: 3 echo requests. After: 0 packets.
- Fix in dom0: apply the 12-line `is_preload_outdated` hunk from `patches/qubes-core-admin.patch` to `/usr/lib/python3.13/site-packages/qubes/vm/dispvm.py`, then `systemctl restart qubesd`. This restart is disruptive; agree it with the lane that owns the VM.
- After the fix, start clean and repeat: `qvm-firewall k2-dvm del --rule-no 0`, then `qvm-features k2-dvm preload-dispvm-max 0; sleep 10; qvm-features k2-dvm preload-dispvm-max 1`, the `until` loop again, `qvm-firewall k2-dvm add --before 0 drop`, and the `qvm-run` line. Now `hostname` prints a different name than `$D`, the chain starts with `drop`, `PING_RC=1`, and `journalctl -u qubesd --since -5min | grep 'Discarding preloaded disposable as it has firewall: rules'` matches.
- Clean up: `qvm-features -D k2-dvm preload-dispvm-max; sleep 10; qvm-remove -f k2-dvm; qvm-features dom0 preload-dispvm-threshold 1638`.

### Recipe 3: check the published workaround, and the corrected one

This needs the setup a default install has: a system default disposable template with the dom0-wide preload value.

```sh
qvm-features -D k2-dvm preload-dispvm-max; sleep 10     # remove the per-template value from recipe 2
qubes-prefs default_dispvm k2-dvm                        # lab only: the dom0 value (2) now applies to k2-dvm
until [ "$(qvm-features k2-dvm preload-dispvm 2>/dev/null | wc -w)" -ge 1 ]; do sleep 3; done
qvm-features k2-dvm preload-dispvm                       # note the names
qvm-features k2-dvm preload-dispvm-max 0 && sleep 2 && qvm-features -D k2-dvm preload-dispvm-max    # published workaround
sleep 10; qvm-features k2-dvm preload-dispvm             # expected: the same names, nothing was flushed
old=$(qvm-features dom0 preload-dispvm-max); qvm-features dom0 preload-dispvm-max 0; sleep 10       # corrected workaround
qvm-features k2-dvm preload-dispvm                       # expected: empty
qvm-features dom0 preload-dispvm-max "$old"              # fresh preloaded qubes follow, with the current rules
qubes-prefs -D default_dispvm                            # lab only: back to unset
```

For a template with its own value, the corrected form is: `old=$(qvm-features TEMPLATE preload-dispvm-max); qvm-features TEMPLATE preload-dispvm-max 0; sleep 10; qvm-features TEMPLATE preload-dispvm-max "$old"`.

Check after either form. It prints nothing when every preloaded qube matches its template:

```sh
for t in $(qvm-ls --raw-list); do for d in $(qvm-features "$t" preload-dispvm 2>/dev/null); do
  [ "$(qvm-firewall "$t" list --raw)" = "$(qvm-firewall "$d" list --raw)" ] || echo "STALE: $d differs from $t"
done; done
```

### Recipe 4: is a disposable's inherited firewall lost when qubesd restarts? (new issue 2 below)

```sh
# k2-dvm still has the drop rule from recipe 2
qvm-create --class DispVM --template k2-dvm --label red k2-named
qvm-firewall k2-named list --raw                     # action=drop, then action=accept (the copy lives in qubesd memory)
ls /var/lib/qubes/appvms/k2-named/firewall.xml       # expected: No such file or directory
systemctl restart qubesd; sleep 10                   # disruptive; agree it first
qvm-firewall k2-named list --raw                     # if this shows only action=accept, the inherited drop rule is gone
qvm-remove -f k2-named
```

## New issues noticed

1. The published XSW-06 workaround does nothing on a default install. PROVEN in scratch with the real classes on `v4.3.53` and HEAD (preload list unchanged, 0 cleanup calls); live UNVERIFIED. On a per-template setup it flushes but leaves preloading switched off. Details in XSW-06 note 13, commands in recipe 3.
2. A disposable's firewall copy is never written to disk. PROVEN at source and in scratch; the effect on a live system is UNVERIFIED. The only `firewall.save()` call in qubesd is in `admin.vm.firewall.Set` (`qubes/api/admin.py:2358@afb1946`, `:1819@16d5a73`, also `:1383` on release4.2), and `Firewall.clone` (`qubes/firewall.py:469-482@afb1946`) only sets `self.rules`. In scratch the disposable's directory exists but has no `firewall.xml`, and loading its firewall again gives `action=accept` while the template has `action=drop`. If this holds live, then after qubesd restarts (every qubes-core-dom0 update does that: `rpm_spec/core-dom0.spec.in:207@16d5a73`, `%systemd_postun_with_restart qubesd.service`) or after a reboot, a named disposable, a running disposable and a preloaded one are loaded with the default allow-all rule instead of what they inherited. The rule reaches the net qube when the qube next starts, when its net qube restarts, or when its network is attached. The code has been like this since 4.0 (2017). The published patch catches it for preloaded qubes only. This looks more important than XSW-06 and deserves its own live check (recipe 4).
3. Preloaded disposables also keep old features. UNVERIFIED, source only. Features are copied at `qubes/vm/dispvm.py:412-420@afb1946`; only `ephemeral-storage` triggers a refresh at HEAD and nothing does at `v4.3.53`. The published patch does not compare features, although the earlier internal review asked for it.
4. The published patch adds no refresh when the firewall or tags change. PROVEN in scratch (0 refresh calls on HEAD plus patch). It is safe, because the stale qube is discarded when requested, but the first request after a change is slow and the stale qube keeps its memory until then. A handler for `firewall-changed` and for tag add and delete on the disposable template would match how property changes are handled.
5. Errors in the advisory text. PROVEN by reading. The example ID does not exist; the "Live-verified" label covers only a precondition of XSW-05; `dispvm.py:574-612` are fix-branch line numbers (HEAD is `570-608`); "personal / work / vault" overstates who is affected; and one HIGH advisory mixes two unrelated LOW bugs.
6. The published self-checks are too weak. By reading. The XSW-05 check shows only that the code is present, not that the user has an affected rule. The XSW-06 check reads only the dom0 value, misses per-template values, and does not show whether a preloaded qube is stale. Better checks are in recipes 1 and 3.
7. Commit hygiene. PROVEN. Commit `8a21666` has the author `Ubuntu <ubuntu@the AWS lab host>`, so the exported public patch carries an internal host name. Commits `8a21666` and `a36974c` each bundle several unrelated fixes, which makes them hard to send upstream one by one.
8. Lab state. From the snapshot. The global `default_dispvm` and `default_netvm` are unset, so the lab does not behave like a default install for disposables. Any live claim about preloading has to set them first and say so.

VERDICT_FILE_COMPLETE
