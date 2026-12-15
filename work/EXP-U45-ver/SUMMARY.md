# EXP-U45-ver: verification of audit lane EXP-U45

All verdicts, lab checks after 20:39 UTC and this file are by anthropic/claude-opus-5-5 (thinking max), which ran this lane as its refusal fallback on 14 Dec 2026. From 15:39 to 20:27 UTC every turn (claude-opus-5-5, claude-fable-5-2, openai/gpt-6.3-astra) ended in a provider refusal or a transport error, and none of them reached a verdict. A forked reflection session of this lane booted the private lab u45v and ran its first scripts (runs A to C, 17:05 to 18:20 UTC). Runs B and C failed on lab problems and are not used as evidence.

| finding | verdict | evidence tier | kind:priority (proposed) | where it should go | proof folder |
|---|---|---|---|---|---|
| EXP-U45-01: qubes-ansible uses any existing qube named `disp-mgmt-<target>` as its management DispVM | confirmed (root in `<target>`). The finder's "stolen host_vars and Ansible Vault secrets" part is not shown and must be dropped or proven | B2_TIER_PLACEHOLDER | `sec:mid`, same as the Salt twin qubes-issues#11412 (qubes-ansible is opt-in, which the priority judge may weigh toward `low`) | PR on QubesOS/qubes-ansible that references qubes-issues#11412; no new issue | B2_PROOF_PLACEHOLDER |
| EXP-U45-02: `qubesos.setup` split_gpg allows `qubes.GpgImportKey` from every client with no prompt | confirmed, framing corrected: R4.3 ships no rule for imports (denied), so the collection turns "denied" into "allowed with no prompt". Upstream does not ship `ask` there | live qrexec policy evaluation in my lab (qrexec 4.3.15) + finder's live bare-metal import and verify run + source read | `sec:low` | PR on QubesOS/qubes-ansible-collections | `proof-for-publish/QubesOS__qubes-ansible-collections__gpg-import-key-policy/` |
| EXP-U45-03: collection policy and playbook bugs (an uppercase vault name breaks every qrexec call on the host, stale allow rules after moving a client, playbook failures) | confirmed as non-security | finder's live nested and bare-metal runs; not re-run | `bug:low` (finder: `bug:mid`) | tracker note only | - |
| EXP-U45-04: qubes_proxy hardening (`!unsafe` lost, whole-file vault values copied in plaintext, control-character filter, policy file left after SIGKILL) | non-security label holds | source read (nothing comes back from the management qube into dom0's variables) + finder's live runs for the effects | `bug:low` (finder: `bug:mid`) | tracker note only | - |

## EXP-U45-01 (qubes-ansible, `disp-mgmt-<target>` reuse)

Security grounds: the attacker is whoever prepared a backup that the user restores with `qvm-backup-restore --paranoid-mode`, the mode meant for untrusted backups. The attacker chooses each restored qube's name and private volume. If one is named `disp-mgmt-<target>`, the next qubes-ansible play for `<target>` run from dom0 starts that qube as its management DispVM. It then grants that qube `qubes.VMRootShell`, `qubes.VMShell` and `qubes.Filecopy` into `<target>` and runs `qubes.AnsibleVM` in it. So a qube from the backup gets root in an existing qube that was never in the backup. Precondition: qubes-ansible installed in dom0 (opt-in; it is in the R4.3 current dom0 repo), an untrusted backup restored in paranoid mode that contains `disp-mgmt-<target>`, and a later play for that `<target>`.

What each part rests on:

- Source, upstream main 81a852b and the shipped tag v1.4.3-1 (the tag's `qubes_proxy.py` has sha256 a6bb867a..., the same as the file installed in the lab; `_start_mgmt_disp_vm` is identical in both). `qubes_proxy.py:448-468` (`:439` in v1.4.3-1) calls `self.app.domains.get(self.dispvm_mgmt_name)` and creates a DispVM only when that returns `None`. An existing qube is used with no check of class, template, tags or `auto_cleanup`.
- Source, `qubes-rpc/qubes-ansible-manage-policies` (same sha256 b473c3bb... on main and installed): `check_tag()` returns at once when the caller is dom0 (`:35`). `create_policies()` (`:46`) then writes allow rules for `qubes.Filecopy`, `qubes.VMRootShell`, `qubes.VMShell` and `qubes.WaitForSession` from that qube into the target. dom0 is the caller in the normal setup.
- Source, `qubes_proxy.py:494-510`: the play archive (play, roles, the target's merged variables, inventory) goes into that qube with `qubes.Filecopy`. When vault secrets are in use, `_add_vault_secrets` (`:339`) adds the vault password files to it. No run has shown this part.
- Contrast: qubes-core-admin-client's own restore code refuses a same-named `disp-backup-restore` qube that is not a DispVM with `auto_cleanup` (`qubesadmin/backup/dispvm.py:288-301`). qubes-ansible lacks that guard.
- Live, finder (bare metal perf3bm, KSM off, boot_id 3b9fd373, qubes-ansible 1.4.3): the finder planted the qube with `qvm-create` in dom0, so the attacker step is lab-assisted there. The stock arm and the reverted arm both printed `uid=0(root)` from inside the target (`EXP-U45/logs/perf3bm/run_perf3bm.out:259` and `:323`). The patched arm left no proof file (`:294`).
- Live, EXP-U17-ver (nested lab, KSM on at L0, qubes-core-admin-client 4.3.36, the same version as my lab): a real `qvm-backup-restore --paranoid-mode` created the hidden AppVM `disp-mgmt-e2e-u17-victim` with the tags `created-by-disp-backup-restore` and `restored-from-backup-at-2026-12-13` (`EXP-U17-ver/logs/f01-before.txt:6-30`, `RESTORE_RC=0`). This shows the attacker step for this name pattern. The earlier `logs/f01-restore.txt` with `RESTORE_RC=124` was a failed first attempt.
- B2_LIVE_PLACEHOLDER
- Not shown: the finder's claim that `host_vars` and Ansible Vault secrets were taken. In the finder's log, all four evidence files print "No such file or directory" (`run_perf3bm.out:262-268`).

Duplicate check: our `tracker/docs/submissions.md` (17:48 UTC) has qubes-issues#11412 and QubesOS/qubes-mgmt-salt#50. Both cover qubesctl only, and no item of ours touches qubes-ansible. An anonymous GitHub search (`org:QubesOS disp-mgmt ansible`, 10 results) found nothing about this. qubes-issues#11412 carries the labels `C: core`, `P: default`, `needs diagnosis` and `pr submitted`, with no maintainer decision on a general fix visible at 20:37 UTC. A general fix in backup restore (for example, refusing `disp-mgmt-*` names) would cover both stacks. The 14 Dec commits in qubes-core-admin-client only change docs and a pylint test, so they don't fix this.

For the writer: the PR should reference qubes-issues#11412 rather than open a new issue. One short comment on #11412 linking the PR would keep both stacks in one place (a judge's call). The fix shape is the writer's and the council's decision. Two existing patterns: EXP-U17-ver's Salt fix uses a fresh unique name per run, and admin-client's restore guard refuses a same-named qube that isn't its own DispVM. `qubes-ansible-manage-policies` has no check for dom0 callers either. A policy file left behind after a SIGKILL (part of 04) would name `disp-mgmt-<target>` until reboot, which makes this finding worse. An end-to-end run on the patched package is still needed before posting.

## EXP-U45-02 (qubes-ansible-collections, `qubes.GpgImportKey` allowed)

Security grounds: the attacker controls a split-gpg client qube that is listed in the playbook's `clients`; split-gpg's own threat model treats clients as untrusted. The collection's rule lets that qube import public keys into the shared vault with no prompt, and the vault-side service (`qubes.GpgImportKey.service`, `/usr/bin/gpg2 --no-tty --import`) has no consent step of its own. Other clients that check signatures through the same vault then see the attacker's key: verification of attacker-signed data turns from `NO_PUBKEY` into `GOODSIG`. Precondition: `qubes-ansible-setup` used with two or more clients on one vault, and a sibling client that accepts `GOODSIG` without a trust check (git's default), or the trust path of qubes-issues#11398. gpg itself still warns that the key is not certified.

What each part rests on:

- Source: `playbooks/templates/split-gpg.policy.j2:3` in qubes-ansible-collections 71aa245 is `qubes.GpgImportKey * {{ client }} @default allow target={{ vault }}`.
- Upstream default: on R4.3 there is no rule. `qubes-gpg-split-dom0-2.0.87` installs no policy file, and `/etc/qubes-rpc/policy/` holds only `include/`. The old legacy file `qubes.GpgImportKey.policy` (`$anyvm $anyvm ask`) in the split-gpg repo is not what R4.3 ships. The split-gpg docs describe a default that asks, recommend `allow` only for `qubes.Gpg`, and list key import as an attack avenue (qubes-issues#474).
- Live, mine (lab u45v dom0, qrexec 4.3.15, `FilePolicy.evaluate`, `logs/h2.out`):

  | policy | `qubes.GpgImportKey` from `personal` to `@default` |
  |---|---|
  | installed defaults only | `AccessDenied: no matching rule found` |
  | collection rule rendered for clients `work`, `personal` and vault `vault` | `AllowResolution target=vault` (no prompt) |
  | H4_PLACEHOLDER | H4_RESULT_PLACEHOLDER |

- Live, finder (bare metal perf3bm, KSM off): dom0's qrexec log shows `qubes.GpgImportKey+: e2e-exp-u45-pers -> @default: allowed to e2e-exp-u45-gpg-a` (`run_perf3bm.out:79`). Verification through the vault went from `NO_PUBKEY` with rc 2 (`:65`, `:68`) to `GOODSIG ... [unknown]` with rc 0 (`:85`, `:92`). With #11398 the same key showed `TRUST_ULTIMATE` (`:99-102`). With `ask target=<vault>`, the import blocked at the prompt (rc 124, `:128`), verification stayed `NO_PUBKEY` (`:134-137`), and normal signing and verification still worked (`:143`).
- Not re-run by me: the import and `GOODSIG` flow. It needs three running qubes, and the lab's earlier attempt (run C) failed on memory.

Priority: `low`. `qubes-ansible-setup` is not in the R4.3 dom0 repo (in the lab, `dnf repoquery --available 'qubes-ansible*'` lists only `qubes-ansible-1.4.3`), so only users who install it from source are affected, and gpg prints its trust warning unless #11398 is used too.

Duplicate check: qubes-issues#11398 (ours, `sec:low`) is the split-gpg trust passthrough. It composes with this finding but doesn't cover the collection's policy. An anonymous GitHub search (`org:QubesOS GpgImportKey`, 21 results) found nothing about the collection, and we have no PR on qubes-ansible-collections. The collection's README (`:218-224`, `:296-303`) only covers generating or importing the key inside the vault and never mentions client imports.

For the writer: there are two fix candidates, `ask target=<vault>` (the finder's, closest to the documented default) and no import rule at all (the R4.3 installed default). The writer and the council choose.

## EXP-U45-03 and EXP-U45-04 (non-security, tracker only)

- 03: an uppercase vault name gives a policy file name that qrexec rejects, which breaks every qrexec call on the host. The finder showed `qubes.GetRandomizedTime` going from rc 0 to rc 126 (`invalid filename`) in its nested lab. The admin picks the vault name, so this is a reliability bug. Stale allow rules after moving a client to another vault come from the admin's own reconfiguration, and the old vault's `qubes.Gpg` consent prompt still applies; with 02 fixed, they no longer allow silent imports either. Not re-run by me.
- 04: dom0 reads back only the management qube's stdout and stderr, through `filter_control_chars` (`qubes_proxy.py:510-528`), and returns them for display. Nothing goes back into dom0's variables, so facts controlled by the target cannot reach dom0 hostvars on this path. `_add_host_vars` (`:181`) writes only the current host's merged variables, with `hostvars` and magic variables removed. The lost `!unsafe` tag and the whole-file vault plaintext therefore stay inside that host's own management qube, and their values come from the admin's inventory. `\r`, `\b` and `\a` passing the filter let a compromised management qube rewrite lines of the admin's terminal output, and the quadratic filter slows the admin's run. A policy file left behind after a SIGKILL matters through 01. The effects come from the finder's live runs; the label check is my source read.

## Judge queue

- No item added to `JUDGE-QUEUE/items/`. The held notes for both finder items (written by the orchestrator at 15:37 UTC) say that a Claude Fable 5.2 writer lane must rewrite the patch and the PR text through the council and replace the items. Submitted code and prose are Fable's, not the verifier's. `queue/` in this lane dir has one manifest draft per confirmed security finding, with the verified facts, the tag and the security grounds for that writer lane (`planned` is empty on purpose).
- Risk to fix now: both finder manifests are still live in `JUDGE-QUEUE/items/` (`EXP-U45-qubes-ansible-unique-mgmt-dispvm-pr.json`, `EXP-U45-qubes-ansible-collections-gpg-import-key-ask-pr.json`). Only the `.md` notes are in `held/`. The README's claim step (`mkdir claimed/<id>`) doesn't look at `held/`, so a judge could claim the finder's Gemini-written versions. I did not touch another lane's queue files; the orchestrator should move both manifests out of `items/`.

## Lab and raw logs

- Lab u45v: aws3 (L0 boot_id b09c74d7-8e85-44e6-8f77-eae7f8c6831a), nested Qubes OS 4.3.2 with KSM on at L0, lab dom0 boot_id 676b94f0-5bbd-44d0-a297-5e2ce9fd2fd5, Xen 4.19.6, qubes-core-dom0 4.3.53, qubes-core-admin-client 4.3.36, qubes-core-qrexec 4.3.15, qubes-ansible 1.4.3 installed from the R4.3 current repo (`logs/A.out`). LAB_CLEANUP_PLACEHOLDER
- `logs/`: my source and queue reads (`w2.out` to `w8.out`), the lab checks (`h2.out` to `h4.out`), the end-to-end run (`B2.out`), and the earlier failed runs `A.out`, `B.out` and `C.out` (kept for the record, not used as evidence).
- Lab u45v on aws3 stopped and removed at 03:33 UTC on 15 Dec by the final session of this lane.
