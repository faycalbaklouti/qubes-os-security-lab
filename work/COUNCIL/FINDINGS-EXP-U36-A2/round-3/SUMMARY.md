# Council FINDINGS-EXP-U36-A2, round 3 (prose, faycalbaklouti/qubes-os-security-lab), author anthropic/claude-opus-5-5

| critic | state | blocking points | verdict | time |
|---|---|---|---|---|
| cut docs-prose.patch: openai/gpt-6.3-astra | 59 cuts applied, 0 not found | - | - | 70 s |
| reader docs-prose.patch: openai/gpt-6.3-astra | ok | 0 | lead restated | 42 s |

RESULT: clean (0 open reader points)

Next step for the author: take each cut text as your text, restoring only a required fact a cut removed (the security grounds, a behaviour change, the one case a reviewer would assume was tested), and delete the sentences the reader quoted in answer 6 unless they hold such a fact; the AI disclosure sentence always stays. Done: the text is clean.

## docs-prose.patch

Cut text: `/srv/lanes/council/FINDINGS-EXP-U36-A2/round-3/cut-docs-prose.patch` (59 cuts applied, 0 not found in the text).

### Cuts

- REPLACE "On Qubes OS 4.4, a disposable started at the wrong moment can stop qubesd from starting. A disposable template may run with a pending template change. A new disposable from it, or the automatic refill of a preloaded one, then fails and leaves `qubes.xml` in a state qubesd can't load." WITH "On Qubes OS 4.4, starting a disposable or refilling a preload while its disposable template runs with a pending template change fails and leaves `qubes.xml` unreadable by qubesd."
- REPLACE "The audit ran the new features of Qubes OS 4.4.1 (development) live. It found this bug, four smaller ones, and the early change of Whonix and Kicksecure tags, which went upstream." WITH "Live tests of new Qubes OS 4.4.1 (development) features found this bug, four smaller ones and the early Whonix and Kicksecure tag change reported upstream."
- REPLACE "A second run in a fresh lab repeated each finding with controls. It refuted one claim of the first run and didn't confirm two others, and this page follows it where the runs disagree." WITH "A second run in a fresh lab retested each finding with controls. It refuted one claim and left two unconfirmed. Its results take precedence here."
- REPLACE "confirmed once without forcing, and again by forced timing; in a control with early power-offs, the qube ended Halted in 7 of 7 attempts" WITH "confirmed once naturally and once with forced timing; all 7 early power-offs ended Halted"
- REPLACE "Only dom0, or a management qube with that right, makes the template change." WITH "Only dom0 or an authorized management qube can change the template."
- REPLACE "In the second run, a later start of the same qube with a 1-second qrexec timeout also left a paused domain. That start came after a clean-up that ignored return codes, so a fresh qube was the control, and its failed start left no domain." WITH "In the second run, a 1-second qrexec timeout also left the same qube paused. Cleanup had ignored return codes, so the control used a fresh qube. Its failed start left no domain."
- REPLACE "The first run also saw a flooding sender cost another sender 39 of its 150 journal lines. It also saw an emergency-priority line appear on a terminal of the log qube." WITH "In the first run, one sender's flood cost another 39 of 150 journal lines. An emergency-priority line appeared on a log-qube terminal."
- DELETE "Both stay first-run observations."
- REPLACE "In a probe that the log labels as using a narrow policy, `+deferred` was refused." WITH "The probe logged as using a narrow policy refused `+deferred`."
- REPLACE "The creation step reused a qube that already existed, so it didn't test creation" WITH "The creation check reused an existing qube, so it didn't test creation"
- REPLACE "These aren't counted as findings." WITH "These aren't findings."
- REPLACE "The error for a `vm-config` name that is too long gives 46 bytes as the limit, while the check allows 52" WITH "The `vm-config` name error gives a 46-byte limit, but the check allows 52"
- REPLACE "Findings 2 to 6 stayed in this tracker. Testing found them, no user report of them was found, and marmarek asked for problems that users reported to come first" WITH "Findings 2 to 6 stayed in this tracker because the audit found no user reports and marmarek asked to prioritize user-reported problems"
- REPLACE "This tracker already has a fix for one more `vm-config` problem: the name is checked only after the feature is stored" WITH "This tracker also has a fix for checking the `vm-config` name only after storing the feature"
- REPLACE "On Qubes OS 4.4 (development), a disposable requested from a running disposable template fails to start if that disposable template's own template was changed while it runs." WITH "On Qubes OS 4.4 (development), a disposable fails to start if its running disposable template has a pending template change."
- REPLACE "qubesd can't load that file anymore, so the next restart of qubesd, or of the computer, fails until someone removes the entry by hand." WITH "qubesd can't load the file, so restarting qubesd or the computer fails until someone repairs the entry by hand."
- REPLACE "It takes an administrator who changes the template of a running disposable template. Qubes OS 4.4 keeps such a change pending until the disposable template shuts down. Every disposable request before that shutdown hits the bug." WITH "When an administrator changes a running disposable template's template, Qubes OS 4.4 defers the change until shutdown. Every disposable request before then hits the bug."
- REPLACE "Before the change, the first run had two controls that worked: a disposable from the halted disposable template, and one from the running disposable template with no change pending." WITH "Both first-run controls worked before the change: a disposable from the halted disposable template and one from it running with no change pending."
- REPLACE "These lines are from [the second run](logs/verification/f02.log)." WITH "From [the second run](logs/verification/f02.log):"
- REPLACE "This is a reading of the source on `main` [fb2b66d8][main]. The traces above show where it fails, but not the copy itself." WITH "The copy is inferred from `main` [fb2b66d8][main]. The traces show the failure, not the copy."
- REPLACE "The rest of that log holds the preloaded-disposable checks that passed, which the [audit notes][audit] list." WITH "The [audit notes][audit] list the passing preload checks in that log."
- REPLACE "This folder is the shared record of the audit's two runs on Qubes OS 4.4.1 (development). Each finding has its own proof folder, listed in the [audit notes][audit]." WITH "Both runs used Qubes OS 4.4.1 (development). The [audit notes][audit] link each finding's proof folder."
- REPLACE "The packages were those of the image. Whether newer ones were in the `current-testing` or `security-testing` repositories wasn't checked." WITH "Both runs used the image's packages without checking `current-testing` or `security-testing` for newer ones."
- REPLACE "The templates were Fedora 44 Xfce, Debian 13 Xfce, and the Whonix 18 Gateway and Workstation templates." WITH "The templates were Fedora 44 Xfce, Debian 13 Xfce and Whonix 18 Gateway and Workstation."
- REPLACE "These checks ran in the first run. The second run re-read the clone log and didn't run it again." WITH "Only the first run performed these checks. The second re-read the clone log."
- REPLACE "Neither is a bug that this audit claims." WITH "Neither is classified as a bug."
- REPLACE "On Qubes OS 4.4 (development), qubesd can keep showing a qube as Running after the qube has halted. This happens when the qube halts just as a waiting shutdown reaches its timeout." WITH "On Qubes OS 4.4 (development), qubesd can keep showing a qube as Running if it halts just as the shutdown wait times out."
- REPLACE "`qvm-shutdown` and `qvm-kill` leave the state as it is, so it lasts until qubesd restarts." WITH "Neither `qvm-shutdown` nor `qvm-kill` clears the state. It lasts until qubesd restarts."
- REPLACE "In both runs, `systemctl restart qubesd` brought back the right state, Halted." WITH "In both runs, `systemctl restart qubesd` restored Halted."
- DELETE "The first run's case is in the qubes.Log logs."
- REPLACE "This is a reading of the source on `main` [fb2b66d8][main], and it matches the order of events in the logs." WITH "The source on `main` [fb2b66d8][main] matches the logged sequence."
- REPLACE "This page makes no claim about how long anything takes or how often it happens." WITH "The runs establish neither duration nor frequency."
- REPLACE "This sequence is a sketch and wasn't run as written." WITH "This sequence wasn't run as written."
- REPLACE "The timing is a race, so one attempt may not be enough." WITH "The race may take several attempts."
- REPLACE "When the template of a halted named disposable changes, its default disposable template changes with it. But the system information that qrexec policy evaluation reads, `internal.GetSystemInfo`, kept the old one until the qube started." WITH "Changing a halted named disposable's template also changes its default disposable template. The qrexec policy call `internal.GetSystemInfo` kept the old value until the qube started."
- REPLACE "Any qube may call `qubes.NotifyUpdates`, which the default policy allows from every qube to dom0." WITH "The default policy lets any qube call `qubes.NotifyUpdates` in dom0."
- REPLACE "The log doesn't show the call that read `internal.GetSystemInfo`. Only its results are printed, on the lines that start with `BEFORE` and `AFTER`." WITH "The log shows only the `internal.GetSystemInfo` results, not the call. See the `BEFORE` and `AFTER` lines."
- REPLACE "The system-info cache is refreshed on a list of events. That list has `domain-start` and `property-set:default_dispvm`, but no template change of a disposable" WITH "The system-info cache refreshes on `domain-start` and `property-set:default_dispvm`, but not on a disposable's template change"
- REPLACE "The payload is bytes, and `isdigit()` on bytes accepts only ASCII digits, which is why U+0662 was refused." WITH "The byte payload's `isdigit()` accepts only ASCII digits, so it rejected U+0662."
- REPLACE "Those checks passed, and the [audit notes][audit] list them." WITH "The [audit notes][audit] list those passing checks."
- REPLACE "On Qubes OS 4.4 (development), qubesd accepts qube configuration values that QubesDB can't store. These are the `vm-config.*` features." WITH "On Qubes OS 4.4 (development), qubesd accepts `vm-config.*` values that QubesDB can't store."
- REPLACE "On a running qube, a 3,072-byte value returned an error, but the value stayed in the qube's features." WITH "On a running qube, setting 3,072 bytes returned an error but left the feature set."
- REPLACE "The same log also holds part B, the second run's qubes.Log checks, which the [qubes.Log proof][log] describes." WITH "Part B contains the second run's checks described in the [qubes.Log proof][log]."
- REPLACE "That start came after a clean-up whose return codes were ignored, so it doesn't show a cause. This is why the fresh qube is the control." WITH "Cleanup ignored return codes, so that start can't establish the cause. The control used a fresh qube."
- REPLACE "This is a reading of the source on `main` [fb2b66d8][main], and it matches the tracebacks above." WITH "The source on `main` [fb2b66d8][main] matches the tracebacks."
- REPLACE "`cancel_start()` catches only two kinds of error, `QubesVMError` and cancellation" WITH "`cancel_start()` catches only `QubesVMError` and cancellation"
- REPLACE "Both logs also hold the `vm-config` checks that passed, which the [audit notes][audit] list." WITH "The [audit notes][audit] list the passing `vm-config` checks in both logs."
- REPLACE "Qubes OS 4.4 adds a service that lets qubes send log lines to a log qube. With its file back end and two senders at once, a line from one sender can end up inside a line from the other." WITH "Qubes OS 4.4 adds `qubes.Log` for sending lines to a log qube. With the file back end, concurrent senders' lines can overlap."
- REPLACE "The service is `qubes.Log`, and nothing uses it by default: no shipped policy allows it, and no sender or log-qube setup is shipped yet." WITH "Nothing uses it by default: no shipped policy allows it, and no sender or log-qube setup ships yet."
- REPLACE "The second run reproduced the first two rows, so this page counts them as the finding. The other two rows rest on the first run only." WITH "Only the two file-back-end results were reproduced and count as findings. The journal observations come from the first run alone."
- REPLACE "The check printed only the start and the end of the mixed line, joined by ` ... `." WITH "The check joined the mixed line's start and end with ` ... `."
- DELETE "Two checks in that log didn't run as meant."
- REPLACE "The write calls weren't traced, because `strace` wasn't installed in the log qube, so the logs don't show how a line got split." WITH "The log qube lacked `strace`, so the writes weren't traced and the split remains unexplained."
- REPLACE "This folder has the output of that run, not the harness." WITH "Only the output is included, not the harness."
- REPLACE "The second run allowed `qubes.Log` for its test qubes with dom0 policy files that its logs don't print. The follow-up log shows one of them being removed (line 72). The first run prints its policy files." WITH "The second run's logs omit the dom0 policies allowing `qubes.Log` for the test qubes. The follow-up log shows one removed (line 72). The first run prints its policies."
- REPLACE "The logs use short names for the test qubes, features and files, and leave out private host names and paths. Nothing else in them was changed." WITH "The logs shorten test qube, feature and file names and omit private host names and paths. No other edits were made."
- REPLACE "The scripts that drove the runs are not included. The logs show the commands with their return codes and output, but the scripts did some steps directly, and those show only as a result line or not at all." WITH "The scripts aren't included. The logs show commands, return codes and output. Steps performed directly by the scripts show only a result or nothing."
- DELETE "This page says where that matters."
- REPLACE "Lines starting with `$` ran in dom0, and `IN <qube> $` lines ran inside that qube." WITH "`$` marks dom0 commands; `IN <qube> $` marks commands inside that qube."

### Reader

1. This documents two rounds of testing on the Qubes OS 4.4.1 development image. The most serious finding is that a failed disposable start can leave qubesd unable to reload its configuration. The audit also records five other findings, the checks that passed and which earlier claims the second run overturned.

2. Administrators who change a running disposable template's template can lose management of their system after the next qubesd restart. Other users can encounter premature Whonix or Kicksecure policy changes, halted qubes that appear to be running, failed starts that leave paused domains, stale disposable settings and failed update notifications. Administrators who enable `qubes.Log` can get mixed or missing log lines despite successful acknowledgements. The tests demonstrated no security impact.

3. It adds an audit overview, a shared lab record and five detailed proof pages with traces, reproduction instructions and limitations. It doesn't change Qubes OS or fix the reported bugs.

4. The second run used a fresh copy of the same image and controls to distinguish reproducible bugs from misleading observations. The overview links to the evidence so readers can check individual findings. Five findings stayed in the tracker because maintainers asked for priority on problems users had already reported.

5. I'd check three things before merging:
   - Does the evidence establish that a computer restart fails, or only that qubesd fails to start? The disposable proof shows the latter.
   - Was a halted qube actually started with a 3,072-byte value? The reported live failures used 4,096 and 5,000 bytes. The exact threshold appears to come from the source and the running-qube test.
   - Can another maintainer reproduce the shutdown race and mixed log lines without the original scripts? Both pages say the suggested commands weren't run as written.

6. I skimmed these sentences on subsequent proof pages, where they repeated information I'd already read:

   > Qubes OS 4.4.1 (development) ran in a KVM virtual machine with `qubes-core-dom0` 4.4.1-1.96, from the 14 December 2026 image.

   > KSM was on in the host and off in dom0, and no result depends on timing or memory.

   > The lab record has the versions and hashes.

   > The logs use short names for the test qubes, features and files, and leave out private host names and paths.

   > Nothing else in them was changed.

   > The scripts that drove the runs are not included.

   > The logs show the commands with their return codes and output, but the scripts did some steps directly, and those show only as a result line or not at all.

   > This page says where that matters.

   > Lines starting with `$` ran in dom0, and `IN <qube> $` lines ran inside that qube.

   > Nothing on this page was checked by hand.

   > Written with AI assistance.

7. There's no collapsed “Testing and verification” section in the supplied text. I'd open the disposable proof first because the distinction between a failed disposable start and losing management of the whole system matters most here. The result table and decisive trace lines are already visible.
