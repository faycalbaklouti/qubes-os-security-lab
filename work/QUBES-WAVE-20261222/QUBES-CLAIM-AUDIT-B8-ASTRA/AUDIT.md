# Batch 8: what the local evidence establishes

Two local correctness problems hold up: an inherited setting can disagree with its tags just after a reset, and an r44 offline store can fail to open. Neither result is a live system test. Two other rows repeat previously recorded observations.

This is an evidence and ordinary correctness review, not a validation of new attack paths. I did not verify guest reachability, authorization effects, exploitation, or security priority. I checked source for the local property, XML-load and feature API behavior. The other assessments cover the supplied test records and prior reports, not an end-to-end source review. Do not use them as release vulnerability determinations.

| lead_id | verdict | tag | r44_verified | r43_verified | harness_valid | precondition | duplicate_of | downgrade_or_correction |
|---|---|---|---|---|---|---|---|---|
| Q44-G-0098-01 | needs-live-verification | [bug:low] | log only | log only | partial | Padded prefix in fixture | none located | Rule text and chain listing, not traffic |
| Q44-G-0044-01 | duplicate | ungraded | log only | prior record and log | partial | Filtered policy and invented inventory | history.tsv:236, name case | No desktop observation; variants not covered by prior proof |
| Q44-G-0045-01 | code-note | ungraded | log only | parser log only | partial | Constructed RemoteVM requests and custom config | partial: phase1/qrexec.md §5 | Separate parser, icon map and configuration checks |
| Q44-G-0108-06 + Q44-G-0110-01 | confirmed-source | [bug:low] | yes | yes | yes-local | Reset nonstandard global defaults on an inheriting VM | distinct from ADV 49 | Immediate metadata mismatch only |
| Q44-G-0109-02 | code-note | [bug:low] | fixture only | fixture only | no-integrated | In-memory block metadata | sibling 0109-01 only: phase1/core-admin.md M4 | Python exception supplied by fixture |
| Q44-G-0131-03 | confirmed-source | [bug:mid] | yes | absent | yes-offline | Pending change and later-loading halted disposable | distinct from EXP-U36 item 2 | Offline load fails; not every restart |
| Q44-G-0107-01 | duplicate | [bug:low] | yes, API | mismatch absent | partial | Prepopulated feature keys in offline AppVM | Q44-G-0112-01, same wave | One API inconsistency, not a suite of client failures |
| Q44-G-0111-01 | code-note | [bug:low] | fixture only | fixture only | no-integrated | Mock device, RPC and libvirt | partial: U18-01 and U18-07 | No real PV or HVM comparison, no memory measurement |
| Q44-G-0022-02 | code-note | [bug:low] | Xvfb log | Xvfb log | partial | Local X server and forced internal calls | distinct from phase1/gui-daemon.md F4 | Independent control never exercised second update |

`confirmed-source` covers only the local behavior named here. `duplicate` means reuse the existing record for the shared observation, not that every variant has been tested. Priority tags concern ordinary maintenance impact only. `ungraded` means no independent functional priority was assigned. `unknown` in the TSV means neither affected nor unaffected was established. A negative search is not proof of novelty.

## Evidence by entry

Paths beginning with `hNN` refer to the matching `.py` and `.log` in `QUBES-HARNESS-BATCH8/work/`. Source paths below are relative to `qubes-core-admin/qubes/` unless noted.

### Q44-G-0098-01 · Firewall prefix formatting

The two sections of h01.log agree, including the unpadded control. The script calls the rule parser, but constructs the worker without its initializer and supplies `MemQdb` (h01.py:27–48). It lists a test chain in a private network namespace. The forwarding chain does not jump to it. The final comparison calls a Python predicate directly (77–92). There is no packet observation, connection cleanup or CLI round trip. Both sections use the same host tools. ADV 11:68 concerns a port in ConnectTCP, not a network prefix.

### Q44-G-0044-01 · IntendedTarget

The name case is more than a passing mention. `advisories/04-community-projects/04-LOW-qubes-mcp-qube-name-probes.md:23,33–35` records it, explicitly distinguishes the project's promise from Qubes behavior, and says notifications weren't captured. The earlier `proofs/alex-schose__qubes-mcp__v1.2.0-review/name-probes.md:77–82` also describes the normalization. h02.py:11–33 extracts five lines for two services and constructs the domain inventory, including the internal flag. A decision's notify field isn't a displayed notification. The extra cases are fixture observations, not new live results or evidence of a stock privacy guarantee.

### Q44-G-0045-01 · UUID source

`audit/phase1/qrexec.md:69–79` already records the name/UUID loopback comparison in the opposite direction. It doesn't cover the entire batch claim. h03.py:71–73 builds its own icon dictionary and checks membership. It doesn't run a prompt. Lines 75–90 compare two direct configuration reads under a temporary, test-written configuration on **r44 only**. The r43 log stops at test 3. The script doesn't connect those observations through a running service or a file transfer. Don't report a prompt failure, changed destination directory or downstream authorization result from this log.

### Q44-G-0108-06 + Q44-G-0110-01 · Inherited audio and GUI defaults

Both settings default to dom0 (`app.py:1162–1176` on r44, `837–851` on r43). Deletion sends reset and legacy delete events, not a set (`__init__.py:283–340` / `312–369`). The global forwarding hooks listen for set (`ext/audio.py:147` on both, `ext/gui.py:132` / `181`). The separate per-VM reset hooks don't stand in for a global reset. h05.py:34–62 reads the cache before and immediately after deleting both defaults and closes the app in `finally`. It shows the old tags and cached GUI name on one VM. It neither deletes a provider VM nor measures how long the mismatch lasts. Other events invalidate the cache (`api/internal.py:40–121`); rebuilding a cache and repairing tags are different operations. Domain-load hooks can refresh missing expected tags. ADV 49:74–81 and `history.tsv:398` concern cloning properties, not resetting defaults.

### Q44-G-0109-02 · Block parent

The application-side exception is programmed into `MemQdb` (h06.py:20–31), not returned by a live binding. The separate `ctypes` call uses the same library path in both sections. Its measured length is 72, not the hard-coded 73 in the preceding label. The Python interpretations in parentheses are print literals (83–98). This doesn't establish failures of VM startup, device operations or event delivery. The recursion case is already `audit/phase1/core-admin.md:48–56` and is excluded. The batch's separate QubesDB record is not a run of this integrated operation.

### Q44-G-0131-03 · Deferred template change during XML load

The r44 failure is in a fresh offline load. h07.py:42–60 creates the disposable first, temporarily substitutes the parent's power-state getter to stage a pending change, restores it, saves and closes. It doesn't fake the failing storage object. Reversing the relative name order succeeds (log:4–15). The r43 test exits after checking for helper names; the stronger evidence is `vm/appvm.py:114–148`, which rejects a running change and has no deferred load hook.

On r44, `app.py:769–777,1484–1499` sorts VM objects and sends `domain-load` one at a time. Despite the qid docstring, these VMs compare by name (`vm/qubesvm.py:1326–1329`, `vm/__init__.py:316–319`). Storage starts as `None` and initializes on load (`vm/__init__.py:475`, `vm/qubesvm.py:1348–1355`). Recursive initialization goes toward the template (`storage/__init__.py:593–605`). Applying the pending change instead visits halted children and calls `init_volume` before a later child's own load (`vm/appvm.py:43,46–58,79–108,180–190`). This explains the traceback and control without a missing `close()`.

Offline mode treats VMs as halted (`vm/qubesvm.py:3026–3028`). Backup opens such a copy before disabling events (`backup.py:841–851`). Normal shutdown can apply the change before a restart, and a still-running parent skips it. Neither the daemon nor the backup command ran in h07. `history.tsv:261` and `proofs/QubesOS__qubes-core-admin__disposable-copies-active-template/README.md:1–7` describe **creating** a disposable during a pending change and copying the wrong template, not this existing child's storage order.

### Q44-G-0107-01 · Feature listing and removal

`ALL-LEADS.tsv:218,241` describe the same feature-name mismatch. Keep one record with Q44-G-0112-01, not two. The count limit at `history.tsv:309` is separate. h09.py:32–74 uses one AppVM, substitutes its running state and QubesDB, and calls APIs in process. The omitted stderr includes ignored-request messages and an unset default template (log:14–18,32–36). The r44 list emits stored keys (`api/admin.py:1395–1405`); the recorded error comes from argument validation **before** Get or Remove dispatch (`api/__init__.py:206–218`), not from Remove's own validator. The r43 constructor decodes ASCII (`:168–169`), and all removals succeeded before reload. An empty r43 reload therefore says nothing about persistence without removal. No DispVM, reboot, clone, Salt or command-line client was tested.

### Q44-G-0111-01 · PCI detach

h10.py:35–89 substitutes the running state, device lookup, `xl` output, libvirt and RPC. It calls the handler directly. The HVM label denotes empty fixture output, not a virtualization-mode test. A 60-second fake sleep cancelled after 0.25 seconds doesn't measure an indefinite wait. Searching source text for `PIPE` and `timeout` doesn't measure memory. The r43 traceback says `ext/pci.py:506,521`, not the hard-coded r44 `:516` in both summaries. Both logs include a logging `TypeError`. `work/EXP-U18/findings.json:3–4,95–128` already distinguishes the HVM no-op, an RPC failure and the formatting error. Those are not new findings here.

### Q44-G-0022-02 · Icon receiver

h11 uses Xvfb and sockets but substitutes `qubesadmin` (lines 36–49). Test A invokes the receiver's method directly 60 times and observes EOF on the other socket. The final drain counts are one on r44 and zero on r43, not a persistent queue measured on both. Test B records zero hits in 30 attempts on each tree. Its second client only sends an update and checks EOF **inside** `if loop_exc` (185–198). Thus `vic2_disconnected=False` is an untouched initial value, not a successful post-race update. Neither outcome establishes a live desktop incident. `audit/phase1/gui-daemon.md:56–67` concerns request size, not this test.

## Scope and provenance

I compared `RESULTS.md` with the nine saved script/log pairs, not new executions. All nine wrappers print subprocess output without checking the worker exit status. Both tree headings are present in every log. A successful wrapper exit alone would not certify either run. The log excerpts in the batch omit some diagnostics.

The ten local HEADs matched the listed pins, r44 then r43: core-admin `f4313e5` / `d092db8`, core-agent-linux `8966e19` / `e1cf558`, core-qrexec `b36b251` / `205db68`, core-qubesdb `ec6e829` / `ec6e829`, gui-daemon `cd07ead` / `89e98a4`. This checks checkout identity, not historical import paths, binary provenance or package versions. The offline fixtures also use local entry-point metadata under `work/meta/`.

Duplicate checks used local `qubeswave/history.tsv`, `ALL-LEADS.tsv`, and text searches in `ref/tracker/`, including `advisories/`, `proofs/`, all seven `audit/phase1/*.md` files, `docs/`, `verification/` and `work/`. I compared candidate records by the operation and outcome, not just the component. This was not a live upstream search. Rows 4, 8 and 12 and the cycle portion of row 6 are excluded from the count.
