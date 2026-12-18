# REV-1046-BEN-20261218 notes

Writer: Claude Opus 5.5 (anthropic/claude-opus-5-5, lane.conf; Fable unavailable at start, family.note).
Task: answer ben-grande's review of QubesOS/qubes-core-admin#1046 (issuecomment 7837353740, 18 Dec 10:14 UTC):
tables rendered as code, R4.3 and R4.4 numbers side by side, reply. Maintainer priority. No code change.

skills loaded: qubes-code-quality, qubes-description-quality, clear-human-communication, qubes-submission-council 2026-12-18T10:25Z
guide read: qubes-core-admin 2026-12-18T10:25Z (references/repos/qubes-core-admin.md)

## Inputs (10:25-10:35 UTC)
- Live body of #1046 (REST, 10:3x UTC) equals the lane body.final.md of PERF-QUBESD-STARTUP-20261217 with PROOF_URL
  filled (diff: only the proof link line). Head f191e17f304bcb18e9dd80d31a338938b06d11e4. No review objects; one
  codecov comment and ben's comment.
- git ls-remote 10:3x UTC: main fb2b66d8, release4.3 d092db8b (both unchanged since the earlier lane).
- GitHub POST /markdown (gfm, context QubesOS/qubes-core-admin) on the live body: 1 <table> (the Testing table);
  3 <pre> blocks. Two of them hold Markdown tables: the folds "Restart and load in qubesd, nested Qubes OS 4.4"
  and "Load of qubes.xml, bare metal Qubes OS 4.3.2" paste the output of summarize.py (which prints Markdown
  tables and ## headings) inside a ``` fence, so GitHub shows three tables as code. The blank line after each
  </summary> is present; the fence is the only cause.
## Runs (Claude Opus 5.5)
- R4.4 load A/B, 10:41-10:44 UTC: lab r44 = qcow2 overlay on /srv/e2e/p855/vm/p855.qcow2 (own in-use note
  IN-USE-AS-BACKING-FILE.REV-1046-BEN-20261218.txt next to the other lane's; overlay and note removed 10:47 UTC, p855.qcow2
  mtime unchanged Dec 17 18:28). dom0 boot_id b62b7ba8-d16c-466d-a859-0de1f79a10e7, ksm_run 0 in dom0 and on the host,
  qubes-core-dom0 4.4.1-1.99 installed, arms main fb2b66d8 and pull/1046 head f191e17f on PYTHONPATH, bm-ab.sh of the
  earlier lane unchanged, SIZES 16 116 316, 5 rounds x 10 loads. Results: results/lab-r44-load/ (31 files + stores.sha256 +
  hostload-aws.log). Host load 12-15 (pqm of PERF-QUBESD-START-MORE and the r43 install ran at the same time).
- R4.3 lab r43 (own install, /srv/e2e/REV-1046-BEN-20261218/r43): stock Qubes-R4.3.2-x86_64.iso (GOODSIG/VALIDSIG
  F3FA3F99D6281F7B3A3E5E871C3D9B627F3FADA4, Release 4.3 key signed by the master key), kickstart of PERF-855-BEN with
  this lane's paths; initial setup by hand over QMP (fedora-44-xfce only, no Whonix). openssh-server installed in dom0
  (the kickstart's --ignoremissing skipped it), dom0 updated from current + security-testing (qubes-core-dom0 4.3.53-1,
  xen 4.19.6-9, kernel 6.18.66-2), 316 qubes (11 default + e2e-pqs-000..304, all defined in libvirt), rebooted:
  boot_id 9b659e42-b424-400b-aa95-b5a347348bb5.
- sys-firewall can't start with 316 qubes on R4.3 (also at boot): reload_connected_ips() writes 309 IPs (3849 bytes) to
  /connected-ips; QubesDB refuses values over QDB_MAX_DATA 3072 (qubes-core-qubesdb include/qubesdb.h:93) ->
  qubesdb.Error (0, 'Error'). Same function on release4.3 and main. Preloading turned off (dom0 and default-dvm
  preload-dispvm-max 0), the preloaded disposable removed, start/stop check moved to vault (no net qube). Tracker note:
  notes/netvm-connected-ips-qubesdb-limit.md (non-security, no submission).
- R4.3 restart A/B from 11:29 UTC (unit rev1046-ab: ab-run.sh, then to116.sh), packages built here from release4.3
  d092db8b (r43main) and d092db8b + cherry-pick of 29c0ab4b (r43pr, app.py = bare-metal fix arm 3ed5fa9e).
  stock-a: restart 25923 ms median (25600-26741), start 25573; in-process load 22465 ms. Profile (stock-a): 20.9 of 30.6 s
  in ext/block.py on_domain_init_load -> get_device_attachments: 100,489 is_running() -> virDomainIsActive (18.8 s);
  main caches is_running since bec21370 "Cache libvirt domain state" (ben-grande, 1 Jun 2026), not in release4.3.
  Sorting 3.5 s of the profile.

## Tables (fixed in the text, no code)
summarize.py now prints plain title lines (no ##) and the __lt__ header in backticks; build_parts.py writes the body's
table (TABLE.md), its four folds (FOLDS.md) and the proof page's R4.3 table from results/.
The unchanged unit fold quotes results/unit/suite-*.raw, which publish_proof.py skips (SKIP_EXT has .raw): the proof
folder now also has them as suite-main.log and suite-head.log (byte-identical to the earlier lane's .raw files).

## Reply
prose_writer.py (WRITER-OUT model=claude-opus-5-5) -> council REV-1046-BEN-reply round 1 (reply, gpt-6.3-astra cut +
reader, clean) -> reply/reply.final.md = cut text minus "I used the same methods as before." (RESPONSES.md).
## Results and texts (13:45 UTC)
- R4.3 restart A/B done 11:29-13:24 UTC (8 sessions, 0 tracebacks, restores clean, behaviour checks identical):
  316 qubes 26003 vs 25988 ms, 116 qubes 4742 vs 4659 ms: within the spread (session medians 25355-26386 ms at 316,
  host load 5.1-8.0 on average per session). Lab shut down and /srv/e2e/REV-1046-BEN-20261218 removed 13:27 UTC.
- Body: prose_writer.py twice (the second after the R4.3 result), "nested lab" -> "nested" (style-check FAIL), council
  REV-1046-BEN-body round 1 clean (6 cuts: 4 taken, 1 with "there" restored, 1 not taken), pr/body.final.md bd31f0b5.
- Reply: council REV-1046-BEN-reply rounds 1 and 2 clean (round 2 after the disclosure lost its semicolon), cut 2 of
  round 2 not taken ("nested labs" fails style-check), reply/reply.final.md e00f8a48.
- Queued: JUDGE-QUEUE/items/REV-1046-BEN-20261218-body.json (pr-body-edit) and -reply.json (comment, depends on the
  body edit), both priority maintainer. Proof folder proof-for-publish/QubesOS__qubes-core-admin__qubesd-startup (343 files).
- 14:0x UTC hold fix 1 of the reply: paragraph 2 points to #1049, #1050, #1051 (plan round clean, prose round 3 clean, style-check 0/0), item updated in place. skills loaded: qubes-description-quality 14:01 UTC
