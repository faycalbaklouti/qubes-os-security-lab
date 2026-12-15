EXP-U28-qubes-doc-connecttcp-single-port: VERDICT: confirmed [sec:low]
EXP-U28-qubes-doc-emergency-restore-verify-first: VERDICT: confirmed [sec:low]
EXP-U28-qubes-doc-verify-iso-validity: VERDICT: downgraded [bug:low]

---

# Second-model-family adversarial review: EXP-U28 qubes-doc security items

Reviewed independently on 14 Dec 2026 against live `QubesOS/qubes-doc` `main` (`43dfee9c459220c6460312505deecd9e7cc1e681`), live `https://doc.qubes-os.org/`, all 52 open `QubesOS/qubes-doc` PRs, `QubesOS/qubes-issues`, `/srv/qubes-lab/tracker/docs/submissions.md`, `JUDGE-QUEUE/{items,claimed,done,held}`, upstream Qubes code (`qubes-core-admin/qubes-rpc-policy/90-default.policy`, `qubes-core-agent-linux/network/qvm-connect-tcp`, `qubes-core-admin-client/qubesadmin/backup/restore.py`), and the published proof artifacts at tracker commit `f2f893d38cbd2b561af612a7868c52667d34a5ff`.

## 1. EXP-U28-qubes-doc-connecttcp-single-port — confirmed [sec:low]

### Duplicate check
Not a duplicate. Live `QubesOS/qubes-doc` `main` (`43dfee9c`) and `https://doc.qubes-os.org/en/latest/user/security-in-qubes/firewall.html` still carry `qubes.ConnectTCP *` in examples 1 and 2 (lines 217 and 251). None of the 52 open `qubes-doc` PRs touches those lines (`#1733`, `#1741`, `#1780` touch other lines or indentation only), no `qubes-issues` ticket reports this, and `faycalbaklouti` has no prior `qubes-doc` PR.

### Security grounds
Confirmed as `[sec:low]` under the Qubes OS threat model.
- **Attacker and control:** The client qube of the recipe, which the page itself names `untrusted`, controlling only its own qrexec calls.
- **Boundary:** Dom0's qrexec policy between two network-isolated qubes. `qubes-core-admin/qubes-rpc-policy/90-default.policy` (lines 17–22) explicitly warns that `qubes.ConnectTCP` "is dangerous and allows any qube to access any other qube TCP port", defaults it to `deny`, and pins a port (`+22`) in its own example.
- **Precondition:** Opt-in (the user followed `user/security-in-qubes/firewall.rst`, "Opening a single TCP port to other network-isolated qube", which `user/advanced-topics/gui-domain.rst:142` also directs `sys-gui-vnc` users to), and the target qube runs at least one other TCP listener reachable on `127.0.0.1` (`127.0.0.1` or `0.0.0.0`). A stock Fedora 44 app qube has none (`systemd-resolved` listens on `127.0.0.53`/`.54`), which keeps the priority at `low`.
- **Why this crosses the security bar:** Following the official security-section recipe verbatim produces an over-permissive dom0 policy silently, with zero warnings or prompts, granting `untrusted` access to every port reachable on `127.0.0.1` in `mytcp-service` instead of only port `444`. It also shadows example 3's `+445` rule when added below example 1, routing port 445 to `mytcp-service` instead of `mytcp-service-bis`.

### Correctness and text changes
Patch `EXP-U28/patches/0001-firewall-limit-the-qubes.ConnectTCP-examples-to-the-.patch` (4 insertions, 2 deletions) is minimal, matches the page's style, does not break examples 1–4, and fixes example 3's shadowing bug.

Optional precision refinement in `user/security-in-qubes/firewall.rst` (not a blocker, but technically tighter): `/etc/qubes-rpc/qubes.ConnectTCP` symlinks to `/dev/tcp/127.0.0.1`, so it reaches services listening on `127.0.0.1` (including `0.0.0.0`), not services bound exclusively to another IP (like `eth0` or `127.0.0.53`). Consider changing the added sentence from:
```rst
  The ``+444`` argument limits the rule to port ``444``. With ``*`` instead, ``untrusted`` could connect to every TCP port of ``mytcp-service``, including services that only listen on ``localhost`` there.
```
to:
```rst
  The ``+444`` argument limits the rule to port ``444``. With ``*`` instead, ``untrusted`` could connect to every TCP port listening on ``localhost`` in ``mytcp-service``.
```
No required changes to `01-pr.md` beyond the pending prose/clarity pass noted in the manifest (the grounds, table, traces, proof link, and `Written with AI assistance.` footer are all present).

### Evidence audit
Verified `01-connecttcp-single-port/logs/f01-connecttcp.txt` (bare-metal Qubes OS 4.3.2, KSM off, `qubes-core-qrexec-dom0-4.3.15-1.fc41`, `qubes-core-agent-4.3.48-1.fc44`, three arms plus examples 1–4 and `pol.py`). All 3 `<details>` trace blocks in `01-pr.md` (240 non-empty lines) match the raw log verbatim with 0 discrepancies.

---

## 2. EXP-U28-qubes-doc-emergency-restore-verify-first — confirmed [sec:low]

### Duplicate check
Not a duplicate. Live `QubesOS/qubes-doc` `main` (`43dfee9c`) and `https://doc.qubes-os.org/en/latest/user/how-to-guides/backup-emergency-restore-v4.html` still pipe `scrypt dec -P ... | gzip -d | tar -xv` directly in steps 6 and 8 (lines 144–145 and 195–198). None of the 52 open `qubes-doc` PRs changes this (`#1780` only re-indents code blocks; rebase if `#1780` merges first), and no `qubes-issues` ticket reports verification order.

### Security grounds
Confirmed as `[sec:low]` under the Qubes OS threat model.
- **Attacker and control:** Anyone who can alter the stored backup file in storage or transit (backup qube, USB drive, NAS, remote/cloud server); no passphrase is needed. Qubes backups are designed to be stored on untrusted media because v4 backups are encrypted and integrity-protected with `scrypt`.
- **Boundary:** Backup cryptographic integrity (verify-then-extract). Both the shipped `qvm-backup-restore` (`qubesadmin/backup/restore.py:_verify_and_decrypt`, lines 1212–1256) and the older v2/v3 emergency restore pages verify integrity before passing plaintext to decompression/extraction. Step 3 of this same v4 page already verifies `backup-header.hmac` to a file before comparing it.
- **Precondition:** The owner restores using this manual emergency procedure without Qubes tools.
- **Why this crosses the security bar (even though `scrypt` prints an error line):** Unlike a read-only verifier, `scrypt dec` streams AES-256-CTR plaintext and verifies its trailing HMAC-SHA256 only at EOF, so steps 6 and 8 actively feed up to 100 MiB per part of unauthenticated, attacker-malleable bytes into `gzip -d` and `tar -xv` and write modified `qubes.xml` / `private.img` data to disk *before* `scrypt` reports any error. Worse, whenever the modified part is the last or only part (always true for `qubes.xml.000.enc`, and true for any single-part qube such as a <=100 MiB vault), the pipeline exits `0`, contradicting the page's `"If this pipeline fails"` warning; with `--no-compress`, `gzip` is absent so not even a CRC error prints. Priority stays `low` because manual recovery without Qubes tools is rare and `scrypt` still prints an error line to stderr.

### Correctness and required text changes
Patch `EXP-U28-ver/patches-v2/v2-emergency-restore-verify-first.patch` is right in approach (preserves streaming extraction from `#1052` and avoids interactive-shell exit via a subshell), but has **two defects in Step 8** that should be fixed before posting:

1. **Must-fix — copy-paste hazard (both Step 8 commands in one `.. code:: console` block):** The patch puts the verification command and the extraction command in the same `.. code:: console` block, with the instruction *"run the second command ... only if the first one printed `All parts verified`"* placed after both commands. If a reader copies the whole code block and pastes it into a terminal, the extraction command runs unconditionally even if verification failed, defeating the fix. Split Step 8 into two separate `.. code:: console` blocks with the warning prose between them.
2. **Recommended fix — empty-match false positive when `vm123/` is wrong or has no `private.img.*.enc` files:** Tested directly in `bash` and `dash`: running `(find /nonexistent/ -name 'private.img.*.enc' | sort -V | while read f_enc; do ... || exit 1; done) && echo "All parts verified"` prints `find: ...: No such file or directory`, executes 0 loop iterations, exits `0`, and prints `All parts verified`. Counting verified files inside the loop (`{ n=0; while read f_enc; do ... || exit 1; n=$((n+1)); done; [ "$n" -gt 0 ]; }`) or printing each verified part (`echo "Verified $f_enc"`) removes that false positive (and gives progress output on multi-GB restores).

Exact suggested replacement for the Step 8 hunk in `user/how-to-guides/backup-emergency-restore-v4.rst`:
```rst
8. First verify the integrity of every part of the backed up data without extracting it (``scrypt`` checks a part only after reading all of it):

   .. code:: console

         [user@restore ~]$ (find vm123/ -name 'private.img.*.enc' | sort -V | { n=0; while read f_enc; do              f_dec=${f_enc%.enc};              echo "$backup_id!$f_dec!$backup_pass" | scrypt dec -P $f_enc > /dev/null || exit 1;              n=$((n+1));              done; [ "$n" -gt 0 ]; }) && echo "All parts verified"
         All parts verified


   Run the next command to decrypt, decompress, and extract the data **only** if the command above printed ``All parts verified``. Otherwise, the backup is corrupted or has been tampered with.

   .. code:: console

         [user@restore ~]$ find vm123/ -name 'private.img.*.enc' | sort -V | while read f_enc; do              f_dec=${f_enc%.enc};              echo "$backup_id!$f_dec!$backup_pass" | scrypt dec -P $f_enc || break;              done | gzip -d | tar -xv
         vm123/private.img


   If this pipeline fails, it is likely that the backup is corrupted or has been tampered with.
   Also see the note in step 6 about substituting a different compression program for ``gzip``.
```
(Re-run the Step 8 shell check and Sphinx `-W` build after applying that edit.)

Also carry one caveat from the proof README into `02-pr.md` during the prose/clarity pass: the compressed backup's 110 MiB payload was incompressible random data (stored DEFLATE blocks), so flipping a bit inside highly compressible last-part data may cause `gzip` to abort mid-stream with exit `2` after a partial write.

### Evidence audit
Verified `f02a-backup.txt`, `32-f02b-restore.txt`, `33-f02c-lastpart.txt`, all 40 `logs/trials/*.txt` files, `page-steps.sh`, and `flip.py`. Every count and claim matches the logs (16/16 compressed first-part exit 2 after partial write; 8/8 uncompressed first-part exit 2 after partial write; 8/8 compressed last-part exit 0 with full image and 1 byte changed; 8/8 uncompressed last-part exit 0; step 6 `qubes.xml` exit 0 before / exit 1 after; untouched two-part restore identical sha256 `10ea9719...`). All 6 `<details>` trace blocks in `02-pr.md` (157 non-empty lines) match the raw logs verbatim with 0 discrepancies.

---

## 3. EXP-U28-qubes-doc-verify-iso-validity — downgraded [bug:low]

### Duplicate check
Not a duplicate. Live `QubesOS/qubes-doc` `main` (`43dfee9c`) and `https://doc.qubes-os.org/en/latest/project-security/verifying-signatures.html` still show the GnuPG v1 sample without `[full]` and the sentence at line 344. Open PR `#1761` adds a separate `.DIGESTS.asc` paragraph after line 345.

### Security grounds (why downgraded from `[sec:low]` to `[bug:low]`)
This is a genuine, worthwhile **documentation hardening/clarity improvement** (as the original audit lane `EXP-U28` initially classified it: *"doc hardening; tracker-only unless rated security"*), not a demonstrated security vulnerability under the Qubes OS threat model.

- **No tool or protocol bypass was shown:** Unlike item 01 (silent wildcard dom0 policy, zero warnings) and item 02 (unauthenticated bytes fed to `gzip`/`tar` and written to disk before MAC verification, exit 0), `gpg2 -v --verify` is read-only, evaluates the web-of-trust properly, and prints both `[unknown]` and an explicit two-line warning:
  ```
  gpg: Good signature from "Qubes OS Release 4.3 Signing Key" [unknown]
  gpg: WARNING: This key is not certified with a trusted signature!
  gpg:          There is no indication that the signature belongs to the owner.
  ```
- **What the user must ignore even in Scenario S1:** The page already devotes lines 24 and 107–326 to explaining that anyone can forge a key with the Qubes name and requiring out-of-band QMSK fingerprint verification, `ultimate` trust, and RSK verification (`sig!` + `[ full ]`). Even in `EXP-U28-ver`'s strengthened Scenario S1 (compromised download page serving a concatenated 2-key RSK file `[real RSK + attacker key]`), the user only gets misled if they ignore **four separate GnuPG outputs**: `imported: 2` (two keys from one RSK file), a second `[ unknown]` key with no QMSK signature in `--check-signatures`, a second `[ unknown]` key in `gpg2 -k`, and `[unknown]` plus GnuPG's explicit `WARNING: This key is not certified with a trusted signature! There is no indication that the signature belongs to the owner.` in `--verify`. As `EXP-U28-ver`'s own README concedes: *"A reader who heeds gpg's warning, or who notices the second key in the release key check, is not misled."*
- **Policy fit:** Under rule 7b (`bug` covers hardening without a demonstrated security impact), marmarek's `qubes-devel` steer (no user has reported this), and the 14 Dec stop on non-security submissions, labeling a stale GnuPG 1 sample and imprecise wording as `[sec:low]` over-claims security impact and should not be sent as a security PR into `qubes-doc`'s 52-PR queue. Keep it in the tracker as `[bug:low]` (held / not queued for submission).

### Correctness and text changes (for the tracker note, or if ever submitted later)
`EXP-U28-ver/patches-v2/v2-verify-iso-validity.patch` cleanly updates the GnuPG v1 sample (keeping `:emphasize-lines: 5` on the `Good signature` line) and fixes v1's inaccuracy about hand-verified fingerprints, but leaves three gaps — two of which `06-pr.md` itself cited as reasons the page misleads readers:

1. **Troubleshooting FAQ omitted (`project-security/verifying-signatures.rst`, lines 510–521):** `06-pr.md` argues that the FAQ entry for `WARNING: This key is not certified with a trusted signature!` lists only harmless causes, yet the patch does not update that FAQ entry. Add a fourth bullet there:
   ```rst
   - The signature was made by an untrusted or forged key that is not signed by the Qubes Master Signing Key (even if its user ID looks genuine). Do not trust the verified file until you resolve this warning.
   ```
2. **Non-`[full]` validity states at line 346:** Change `"If that line ends with ``[unknown]`` instead, or gpg also prints ..."` to `"If that line does not end with ``[full]`` or ``[ultimate]`` (for example, ``[unknown]``), or gpg also prints ..."` so other non-full states (`[marginal]`, `[ undef ]`) are covered too.
3. **Consistency with Scenario S1 and the re-verify section:** If aiming to close S1 completely, also note at lines 293/306 (`gpg2 --check-signatures` / `gpg2 -k`) that only one key should appear (or that any extra `[ unknown]` key with the same name must not be used), and align line 403 in "How to re-verify installation media after writing" to mention `[full]` (or `[ultimate]`) as its sample output on line 395 already shows.

### Evidence audit
Verified `06-verify-iso-validity/logs/f06-signatures.txt`, `21-f06-signatures.sh`, and all 3 `<details>` trace blocks in `06-pr.md` (115 non-empty lines, 0 mismatches). The factual GnuPG outputs in rows G, S0, S1, and S2 match the logs verbatim; the downgrade is solely on security-vs-hardening classification and patch completeness, not on any discrepancy in the logs.
