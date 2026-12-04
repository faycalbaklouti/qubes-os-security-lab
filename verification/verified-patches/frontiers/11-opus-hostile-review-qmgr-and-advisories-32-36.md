# Hostile review: final qubes-manager patch and frontier advisories 32–36

- **Reviewer:** `anthropic/claude-opus-5-5`. This is opposite-family to the `gemini-4-carbon` reviews (03–07), and the same family as the Opus verdicts 01/02. It is **not** the `claude-fable-5-2` review that `AGENTS.md` requires. That review is still missing for all five advisories.
- **Date:** 2026-12-03, about 22:15 UTC.
- **Host:** `ssh aws` is `<aws-ec2-id>` (m8i.4xlarge, 16 vCPU, 61 GiB, <aws-lab-ip>). That is not the `<aws-ec2-id>` named in `AGENTS.md`. `<aws-ec2-id>` was not touched.
- **What I changed:** nothing outside this folder. No dom0 access. `/srv/qubes-lab/tracker/`, `/srv/qubes-lab/repos/`, `virtgpu.9xi0drYu` and `final-qmgr/` were only read.

## 1. Verdict

| Item | Verdict | Reason |
|---|---|---|
| qubes-manager patches (`main`, `r43`): regressions | **PASS** | The full upstream test suite gives the same result with and without the patch on both branches. PyQt6 6.8.1 / Qt 6.8.2 work. The patch adds no pylint messages. |
| qubes-manager: rich-text escaping | **PASS** | Every qube-controlled text that reaches Qt rich text is now shown literally. One hardening note only (§2.4). |
| qubes-manager: Apply + OK with temporary full access | **FAIL, fix needed** | Apply then OK (or Apply twice) can still grant temporary full network access again after it has run out. A tested fix is included (§2.2). |
| Advisory 32 | **FIX** | Trace 37's "post-fix" step is not the published patch. No Debian 14 template ships with Qubes 4.3. The edge count is 304, not 305. Evidence tiers are mixed. |
| Advisory 33 | **FIX** | It does not say that the split-ssh fix breaks PKCS#11 smartcards inside the vault. "Unhandled" was not tested. The review status is overstated. |
| Advisory 34 | **FIX** | The "Packages tested" versions are wrong. The "Am I affected?" check can never show an enabled profile. The "live" SDW-02 refutation was never published. |
| Advisory 35 | **FIX** | `im.received` does not crash anything, and `x-gnome.music` is not a standard category. The live post-fix notification binaries came from a build made before the review fixes. QNP-02 was only shown with a mock daemon. |
| Advisory 36 | **FIX** | It says Apply+OK is fixed, which is not fully true. It lists a draft-patch regression as an upstream bug. "321/321" and "PlainText" are wrong. Two fixed bugs are missing. The CLI workaround needs a caveat. |
| `patches/verified/frontiers/README.md` | **FIX** | The table rows repeat the issues above. |

**Claim bar:** none of 32–36 is presented as a QSB, and none claims more than robustness or hardening impact. That part is fine. But several evidence statements are stronger than the evidence behind them (§3). Nothing here meets the bar for contacting the Qubes security team, and nothing should be sent.

All relative links in 32–36 and the README resolve.

## 2. qubes-manager patch

### 2.1 What I ran (all on aws, in this folder)

**Trees and inputs**
- The exact final commits: `3afaf97` (`main`, base `d7d1016`, which is GitHub `main`) and `b28c6f1` (`r43`, base `15f8d8e`, which is GitHub `release4.3` = `v4.3.25-1`).
- The exported patches are byte-identical to `git format-patch` and to the tracker copies (sha256 `de3e9e62…`, `75ad4563…`).
- The final patch is lane-4 round 1 plus Gemini's proposed follow-up, line for line. Only `firewall.py` differs, by 21 lines.
- Unpatched baseline: `HEAD~1`.
- qubesadmin: stock upstream `qubes-core-admin-client` `main` `5b0fa85` and `release4.3` `57a4b6c`, exported with `git archive`. I did not use the lane-4 "main" snapshot, because it contains non-upstream changes in `backup/restore.py` and `tools/qvm_template.py`.

| Test set | Unpatched | Final patch | Logs |
|---|---|---|---|
| Lane-4 (15) + Gemini hostile (52) | 40 fail, 27 pass (both branches) | **67/67 pass** (both) | `logs/10-*` |
| My 6 new tests (real `VMSettingsWindow`, upstream `MockQubesComplete`) | 3 fail (R1, R2, C1) | **2 fail (R1, R2)**, 4 pass | `logs/20-*` |
| Full upstream suite `pytest qubesmanager/tests` (what CI runs) | `main` 406 pass / 6 fail / 1 skip; `r43` 389 pass / 6 fail | identical, same 6 failures | `logs/30-*` |
| pylint (repo `.pylintrc`) on the 6 changed modules | 9.98/10 | 9.98/10, same messages | `logs/40-*` |

The 6 upstream failures (`test_01_tint` and 5 Qube Manager menu tests) come from the test stubs for images and resources. They fail the same way without the patch. The 9.98 score comes from the stub as well (E1101 `qubesimgconverter has no Image`), before and after.

### 2.2 QM-1 (must fix): expired temporary full access is granted again after Apply + OK

**In plain English:** suppose temporary full network access runs out while Qube Settings is open. If the user then changes any firewall rule and clicks **Apply** and then **OK**, the qube gets full network access again for the number of minutes shown.

**Steps** (`test_r1` in `tests/test_verify_final_opus.py`). This runs the real `settings.py` window code with the real check box and spin box, against the upstream mock Admin API. Only the clock is faked.
1. The qube has active temporary full access (`expire=T0+300`). Qube Settings opens with the box ticked and "5 min" shown.
2. The clock moves to `T0+3600`, past the deadline.
3. Delete one rule, click Apply, then click OK. The temporary-access controls are not touched.

**Recorded `admin.vm.firewall.Set` payloads** (`main` and `r43` are identical; `T0 = 2000000000`):

| Code | Apply | OK |
|---|---|---|
| Unpatched | `action=accept expire=2000003900` (granted again) | `action=accept expire=2000003910` (granted again) |
| **Final patch** | no `expire=` rule (correct) | **`action=accept expire=2000003910`** (full access again, 55 minutes after it ended) |
| Final patch, Apply twice (`test_r2`) | no `expire=` rule | second Apply: `expire=2000003920` |

**Why it happens:** after a save in which the old deadline had already passed, `apply_rules()` stores `temp_full_access_expire_time = 0` and `temp_full_access_minutes = None`. The window still shows the box ticked, because `apply()` only reloads the Basic and Advanced tabs. The next save sees "box ticked, but no access" and starts a new grant from now.

This is the bug that the commit message and advisory 36 say is fixed ("…or granting it again after it expired…" and "re-granting expired temporary access"). It is not a regression, since the unpatched code is worse. But the claim is not yet true.

**Evidence tier:** GUI test on the real qubes-manager code, with a mocked Admin API and a fake clock. Not run in dom0.

**Follow-up (tested, not committed anywhere outside this folder):** `proposed-followup-apply-ok-expired.diff` (`main`) and `proposed-followup-apply-ok-expired-r43.diff` (same hunks). It remembers the requested deadline even when it has already passed:

```diff
-        active_expire = 0
+        requested_expire = 0
         if temp_full_access and not allow:
 ...
                 expire = now + temp_full_access_time * 60
+            requested_expire = expire
             if expire > now:
-                active_expire = expire
                 conf["rules"].append(qubesadmin.firewall.Rule(
 ...
             self.allow = allow
-            self.temp_full_access_expire_time = active_expire
+            # remember the requested deadline even if it has already
+            # passed, so that saving again (Apply, then OK) does not
+            # grant temporary full access again from now
+            self.temp_full_access_expire_time = requested_expire
             self.temp_full_access_minutes = (
-                temp_full_access_time if active_expire else None
+                temp_full_access_time if requested_expire else None
             )
```

Results with the follow-up (`logs/50-*`):
- 73/73 pass on both branches (15 lane-4 + 52 Gemini + 6 mine).
- The full upstream suite is unchanged (same 6 environment failures).
- pylint `firewall.py` 10.00/10.
- Gemini's break-2c case still works: untick, Apply, re-tick, OK grants a fresh 5 minutes. My test C3 checks this through the real window.

### 2.3 Firewall and PyQt6: no regressions, but behaviour to document

- **Confirmed fixed:** empty address, `/0` destinations, host-scoped ICMP rules and temporary `drop` rules. The lane-4 and Gemini tests fail before and pass after on both branches. `DstHost.prefixlen` is an integer in qubesadmin, so the `== 0` checks really fire.
- **Empty address, checked in the source:** `getaddrinfo('')` fails with `EAI_NONAME`. qubes-core-agent-linux 4.3.48 (`e1cf558`, the `release4.3` head) turns that into `RuleParseError` and "blocking traffic", so all traffic of that qube is dropped. This was not tested in a live firewall qube.
- **Behaviour change:** the Firewall tab now becomes read-only ("modified outside") whenever the rules contain any of these: a host-scoped ICMP rule, an empty or `/0` destination, or a temporary `drop` rule. Before, the tab stayed editable. This is safe, but the README describes it wrongly as "preserves icmp and temporary drop rules on GUI edits". In fact the GUI refuses to edit them.
- **Not fixed by this patch (the root cause is elsewhere):** `qubesadmin.firewall.DstHost.rule` drops a `/0` destination, and the `qvm-firewall` CLI uses the same code. `qvm-firewall add accept dst4=0.0.0.0/0` is saved as plain `action=accept`, which allows every IPv4 and IPv6 address (`logs/60-qvm-firewall-cli-slash0.log`).
  - **Safe workaround for both GUI and CLI:** split the range into two halves. Use `0.0.0.0/1` + `128.0.0.0/1` for "all IPv4 only", or `::/1` + `8000::/1` for "all IPv6 only". These are saved unchanged.

### 2.4 Rich-text sweep: PASS

I checked every `QMessageBox`, `setText`, `setHtml`, `append` and `setToolTip` in `qubesmanager/*.py` for text that a qube controls.

- **Patched places:** the backup error, the restore result and thread message, the restore header error, the restore log, the template description, and the failed-template-operation log. All are escaped, and rich text is forced (with `<p>`, `<span>` or a leading tag), so `&lt;` and similar show as plain characters.
- **Template details:** the only unvalidated repository field shown is the description, which is now escaped. Name, version, release, repository and licence are restricted by `qvm-template`'s regular expressions. Summary and URL are not shown.
- **Not reachable from a qube:**
  - the log viewer (`setPlainText`)
  - paths from a qube (`get_path_from_vm` whitelist)
  - `CalledProcessError` messages (they contain no qube output)
  - the restore summary (built from the passphrase-authenticated backup header)
- **Hardening only, not a bypass today:** "Failed to fetch template list" shows up to 1 KiB of UpdateVM stderr after `'…: \n'`. Qt treats it as plain text only because of that `\n`. Neither shipped translation (`en`, `es`) contains this string, so it is safe as shipped. Wrapping it in `utils.plain_text_as_rich_text()` would remove that dependency.
- **Commit-message claim "QMessageBox opens such links with the dom0 URL handler when clicked":** supported. QMessageBox's text label has `openExternalLinks() == True` and `LinksAccessibleByMouse` (`test_q1`). Not shown in dom0.
- **Small upstream quirk, not caused by the patch:** restore picks the info or warning icon with `"successful" in msg`. A qube error text containing "successful" therefore gets the info icon. The red "Finished with errors!" text is still shown.

## 3. Advisories 32–36: exact issues to fix

### Advisory 32 (fwupd, pciback, input proxy)

1. **Trace 37 is not live proof of the pciback fix.** The advisory says "verified live in dom0" and "`00:14.0` USB left bound to dom0 pre-fix → unbound post-fix". The README says "+ live dom0 Trace 37". The facts:
   - The shipped script ran in dom0 against a fake `/proc/cmdline` and a fake sysfs. `lspci` and `modprobe` were stubbed and the Xen "stop the boot" path was turned off. No real device was bound or unbound.
   - The "POST-FIX" step is a string-replace prototype (`run_trace37.sh` lines 67–82, run at 17:52Z), not the published patch (dated 19:45). The prototype has none of the published fixes: skipping options without a value, strict 4–8 digit segments, checking every write, and the "device not found" check. It also adds the 5-digit VMD parsing that the advisory itself retracts.
   - **Fix:** say "the shipped script, run in dom0 against a fake sysfs, writes no unbind for 00:14.0 when the option is given twice; the published patch was tested only in containers (53/53, dracut 103 and 108)". Mark Trace 37 parts [2] and [3] as superseded.
2. **"Qubes 4.3's shipped Debian 14 (forky…)" is wrong.** No Debian 14 template exists in any r4.3 template repository (`templates-itl`, `-itl-testing`, `-community` and `-community-testing`, checked 2026-12-03). Qubes only publishes a `forky` apt suite.
   - **Fix:** say it only affects an UpdateVM whose template the user upgraded to Debian 14 "forky" (testing).
   - Also say that every Debian build (bookworm, trixie, forky) misses 0002–0011, but only forky crashes, because of its jcat 0.2.5.
3. **The FWUPD-02 sentence mixes evidence tiers** ("Live testing proved Debian 12, 13, Whonix 18 … whereas … Debian 14 crashes").
   - The Debian 12, 13 and 14 results come from Debian containers against live LVFS (log 60).
   - Only Debian 13 and sys-whonix ran in the lab (Trace 36). The forky crash was never seen in a Qubes VM.
   - sys-whonix ran an old build, `2.0.16-2+deb13u1` (the trixie repository has `2.0.16-3+deb13u1`). Its jcat version is not shown in the trace.
4. **FWUPD-01 "reproduced live" is accurate as a lab-assisted test, but the advisory should say what the lab did:**
   - the metadata download was stubbed (`_download_metadata` replaced)
   - Heads hardware was faked (`_get_hwids`) and `_copy_heads_firmware` was stubbed
   - the firmware URL was HTTP to a lab server
   - the post-fix run used a `sed` one-liner equal to patches 0012+0013 on a copy, not the 9-patch series

   The firmware download itself ran the real code, and the 10 → 0 packet result stands. "Zero `heads.*` entries in production LVFS" is confirmed independently: 4,526 stable and 938 testing components, none matching `heads.` (fetched 2026-12-03 21:18 UTC, sha256 `43d72fc9…`).
5. **"110 -> 305 edges" (also in the README):** the log says 110 → 304 (Fedora 41) and 276 (Fedora 44). There is no 305.
6. **"45/45 fwupd, 53/53 pciback, and 35/35 input-proxy GCC/Clang ASan/UBSan/LSan tests":** only the 12 input-proxy C tests are sanitizer tests. The fwupd tests are Python, the pciback tests are shell, and the other 23 input-proxy tests are script tests.
7. **`input-proxy-receiver.c:545,617`:** on current `main` (`6a517c4`), `free(opt.name)` is at line 618.
8. **Review status:** "all 7 round-1 patch issues resolved in round 2" — the build summary says the revision was not reviewed again and no Fable review was done. Say so.
9. **Missing user checks.** Add the FWUPD-01 and FWUPD-02 "Am I affected?" checks and the after-workaround checks from the build summary:
   - grep for `_download_firmware_updates(self.heads_update_url` without `whonix=whonix`
   - `dpkg-query -W fwupd-qubes-vm jcat` plus `grep -c paths_already_done`

### Advisory 33 (split-ssh, PDF, image converter, video companion)

1. **Missing behaviour change:** the split-ssh fix passes `-P ""` to `ssh-agent`, so PKCS#11 smartcards inside the vault stop working. The build summary says this in bold, but the advisory and README do not mention it. Add it, and note that the message filter alone already blocks message 20 from client qubes.
2. **"can raise unhandled RecursionError/ValueError/UnicodeDecodeError":** the build summary says the effect on a live qubesd or `qvm-device` was not tested. Drop "unhandled", or say "not tested against a live qubesd".
3. **"All 7 patch series passed … hostile review and round-2 verification":**
   - "7 series" is the whole lane, including the two PipeWire series that belong to advisory 35.
   - The revised commits were not reviewed again, and no Fable review was done. Say so.
4. **Image converter item 3** reads as if the fix were the current behaviour ("checks `os.path.exists()` before splitting"). Write "now checks". The claim that `qvm-convert-img` is affected is correct: it runs `qimg-convert-client`, which calls `Image.get_through_dvm()`.
5. **"GStreamer 1.28.9 odd-dimension check"** was done by the Gemini reviewer (05-…md), not by the lane's own tests. Say who did it.
6. **No workaround is given**, though `AGENTS.md` asks for one. For example: until patched, use an `ask` policy for `qubes.SshAgent` and one vault per client qube.

### Advisory 34 (Whonix)

1. **"Packages tested: onion-grater 3:14.1-1 (upstream 83b5829), sdwdate 3:28.5-1 (upstream 3587cf4), qubes-whonix 1:25.0-1 (upstream a5f1775)" is wrong.**
   - By their `debian/changelog`, those commits are 3:14.4-1, 3:29.6-1 and 1:25.8-1.
   - 14.1 / 28.5 / 25.0 are the old packages in the lab's Whonix template. The build summary says these were **not** tested: "No live test on the Qubes lab sys-whonix … freshness is unverified".
   - **Fix:** "tested: the upstream source at 83b5829 (3:14.4-1), 3587cf4 (3:29.6-1) and a5f1775 (1:25.8-1), in Debian trixie containers with real tor 0.4.9.15".
2. **The "Am I affected?" check is wrong.** `ls -la /etc/onion-grater.d/` only ever shows `30_autogenerated.yml`. Profiles such as `40_bisq.yml` are enabled in `/etc/onion-grater-merger.d/` or `/usr/local/etc/onion-grater-merger.d/` (see `onion-grater-merger` lines 10–13 and 65–76). A user who enabled Bisq would be told "not active". Use the build summary's checks instead:
   - `grep -nE 'DisableNetwork(=\[01\]|\.\*)' /etc/onion-grater.d/30_autogenerated.yml && echo AFFECTED || echo "not affected"`
   - `ls /etc/onion-grater-merger.d/ /usr/local/etc/onion-grater-merger.d/`
   - For OG-06, `systemctl status onion-grater`. OG-06 is also triggered by an empty `.yml` file, not only by `40_wahay`.
3. **SDW-02 "REFUTED both live in an isolated whonix-gateway-18 VM and in a privleapd 7.1 container":** only two pieces of evidence exist: the container log (`build-whonix-frontier/logs/live-sdw02-privleap-baseline.log`) and the Opus source reading.
   - A live script exists (`run_trace38.sh`, 17:57Z, throwaway qube `sdw-test-gw`), but its output is not kept anywhere in the run or tracker folders.
   - Publish that output, or drop "live in an isolated whonix-gateway-18 VM".
4. **OG-01:** say that upstream kept `DisableNetwork=1` allowed on purpose in security fix `a0bc80d` (Opus verdict 02). The patch reverses that, based on the finding that Bisq 2 only sends `=0` (build summary). A maintainer will ask about this.

### Advisory 35 (notification proxy, PipeWire, rpm-oxide)

1. **"whenever an app sent a standard FreeDesktop category containing '-' or digits (such as 'x-gnome.music' or 'im.received')" is wrong twice.**
   - `im.received` passes dom0's check, so it crashes nothing. The check (`src/lib.rs` 683–700 on `main`, about 610–630 on `release4.3`) requires a first character `[a-z]`, then `[a-z.]`, no trailing dot, and at most 64 bytes.
   - `x-gnome.music` is a vendor category, not a standard one. All standard categories use only `[a-z.]`.
   - The real cause is wider: the agent crashes on **any** notification that dom0 rejects (`ReplyMessage::UnknownError` → `todo!()`). Trace 38 only shows `x-gnome.music`, and its header has the same "standard" wording.
2. **"verified pre-fix and post-fix live":**
   - The post-fix notification binaries (`live-bins/postfix-bundle.tar.gz`, 18:56Z, sha256 `08e763f8…` and `10350706…`) were built before the final notification-proxy commits (19:48Z).
   - Those commits changed QNP-01 (the client lock split that fixes the deadlock) and QNP-02. The published patch was tested only in containers. Say so.
   - The PipeWire module (`c21690db…`) matches the PipeWire series, which did not change.
3. **PW-01 live check:** root inside the qube wrote the bad values into the qube's own QubesDB, and `get_domid_from_qdb()` was called through ctypes. On a real system, dom0 writes that key. Say "lab-assisted".
4. **QNP-02 "panics if a replaced notification gets a reused ID":** this was shown only with a mock daemon, not with xfce4-notifyd (Rust summary, correction 4). Say so.
5. **QRO-03** is listed both as "refuted & excluded" and as a fixed finding.
   - Write: "QRO-03: the rpm-sequoia panic claim was refuted; the three parser-hardening checks are kept".
   - "QRO-07 refuted": the Rust summary only says "not changed".
6. **"never deadlock"** (and "zero deadlock" in the README): one full-stack test cannot show "never". Write "no deadlock in the full-stack test (12 notifications of 512 KiB plus a 256 KiB signal)".

### Advisory 36 (qubes-manager)

1. **Apply + OK is not fully fixed (QM-1, §2.2).** Either merge the follow-up and re-test, or say: "a save made after the deadline passed while the window was open can still re-grant access on the next Apply or OK".
2. **"dropping a newly re-checked grant" is listed as an upstream defect, but upstream does not have it.** It was a regression in the first draft of this patch: Gemini's break-2c test passes on unpatched 4.3.25-1 and `main`, and so does my C3. Remove it, or label it "draft regression, fixed before publication".
3. **"321/321 upstream tests":** that count is a 5-file subset, and that subset had 1 failure (from a stub). The full suite that CI runs gives `main` 406 pass / 6 fail / 1 skip and `r43` 389 pass / 6 fail, the same with and without the patch. Write that.
4. **"Fixed by enforcing PlainText / html.escape()":** the patch does not use `Qt.TextFormat.PlainText`. It escapes the text and forces rich text. Reword.
5. **The two most practical fixed bugs are missing from the list:**
   - Saving any other firewall change restarted temporary full access, or granted it again after it had expired (lane-4 F3, the main point of the commit).
   - An empty address was saved as a host name that cannot be resolved, which makes the firewall qube drop all traffic of that qube (F5, checked in the source).
6. **"Package tested: qubes-manager-4.3.25-1.fc41.noarch (dom0)":** the tests ran the `v4.3.25-1` source offscreen on the build host. dom0 does have 4.3.25-1, according to the lab's dom0 package list, and that is the latest in r4.3 current, current-testing and security-testing (checked 22:04 UTC). Write "source of the dom0 version".
7. **Severity:** the classification row says "LOW-MEDIUM" but the file name says LOW. Pick one.
8. **Workaround additions:**
   - Warn that the `qvm-firewall` CLI widens `/0` too (§2.3), so the CLI is not a safe place for `/0` rules. Recommend the two-halves rule instead.
   - Add: do not click links in backup, restore or template error dialogs.
   - Add an after-check: `qvm-firewall <vm> list` should show `expire=` only when you asked for temporary access.

### `patches/verified/frontiers/README.md`

- **pciback row:** drop "+ live dom0 Trace 37" (see 32.1).
- **input-proxy row:** 304 edges, not 305.
- **split-ssh row:** add "turns off PKCS#11 smartcards inside the vault".
- **notification row:**
  - Change "zero deadlock" to "no deadlock in the full-stack test".
  - The live post-fix binaries were a pre-review build.
- **qubes-manager row:**
  - "syncs Apply+OK temporary-access state" is not fully true (QM-1).
  - "preserves icmp and temporary drop rules on GUI edits" should be "makes the Firewall tab read-only instead of rewriting them".
  - "pylint 10/10" should be "no new pylint messages".
- **"15 previously unaudited … repositories":** qubes-gui-agent-linux (advisories 09, 29), qubes-core-admin-linux (11, 25) and qubes-manager were covered before. Write "15 repositories, including components not covered before".
- **"second-round repair after opposite-model-family … hostile review":** add that the round-2 changes were not reviewed again and that no Fable review was done.

## 4. Package freshness (lab)

**dom0 and Fedora 44 VM packages** are the latest in Qubes r4.3 current, current-testing and security-testing (repository indexes in `repo-idx/`, 22:04 UTC):
- dom0: `qubes-manager` 4.3.25-1, `fwupd-qubes-dom0` 2.0.16-3, `qubes-notification-daemon` 1.1.2-1, `qubes-rpm-oxide` 0.2.9-1, `qubes-core-dom0-linux` 4.3.26-1, `qubes-input-proxy` 1.0.47-1
- Fedora 44: `fwupd-qubes-vm` 2.0.16-3, `pipewire-qubes` 4.3.21-1, `qubes-notification-agent` 1.1.2-1, `qubes-pdf-converter` 2.2.1-1, `python3-qubesimgconverter` 4.3.19-1

**Stale in the lab:**
- sys-whonix's `fwupd-qubes-vm` 2.0.16-2+deb13u1; the trixie repository has 2.0.16-3+deb13u1. This was used for Trace 36.
- The Whonix template's onion-grater, sdwdate and qubes-whonix are older than upstream (per the Whonix build summary).

**Upstream heads:** `qubes-manager`, `qubes-core-admin-client`, `qubes-core-agent-linux` (`release4.3`), `qubes-notification-proxy`, `onion-grater`, `sdwdate` and `qubes-whonix` all match the commits that were reviewed and tested.

## 5. What this review did not do

- No dom0 or live VM test. This task did not allow touching dom0.
- No re-run of the fwupd, pciback, input-proxy, converter, Rust or Whonix test suites. Their claims were checked against their logs, scripts, summaries and the upstream source.
- This is not a Fable review.

## 6. Files (all in this folder)

- `report.md`: this file.
- `tests/test_verify_final_opus.py` (sha256 `a240baa3…`), plus the copied lane-4 and Gemini tests.
- `proposed-followup-apply-ok-expired.diff` (`d5eb6435…`) and `proposed-followup-apply-ok-expired-r43.diff` (`fb784b5b…`).
- Logs:
  - `logs/10-*`: lane-4 + Gemini
  - `logs/20-*`: my tests
  - `logs/30-*`: full upstream suite
  - `logs/40-*`: pylint
  - `logs/50-*`: follow-up prototype
  - `logs/60-*`: `qvm-firewall` and `/0`
- `lvfs/` (LVFS stable and testing metadata) and `repo-idx/` (Qubes r4.3 repository indexes).
- `src-*`, `proto-*` and `qa-*`: scratch clones, safe to delete. `run.sh`: the test runner.

To reproduce, from this folder:

```
./run.sh $PWD/src-main $PWD/qa-main $PWD/tests test_verify_final_opus.py -s
```

Replace `src-main` with `src-main-pre`, `proto-main`, `src-r43` and so on to test the other trees.
