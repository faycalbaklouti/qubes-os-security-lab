# Council DOCS-ADV-02-2-A2-25, round 3 (prose, faycalbaklouti/qubes-os-security-lab), author anthropic/claude-opus-5-5

| critic | state | blocking points | verdict | time |
|---|---|---|---|---|
| cut 25-LOW-qvm-template-u2f-and-defense-in-depth.md: openai/gpt-6.3-astra | 33 cuts applied, 0 not found | - | - | 56 s |
| reader 25-LOW-qvm-template-u2f-and-defense-in-depth.md: openai/gpt-6.3-astra | ok | 0 | lead restated | 31 s |

RESULT: clean (0 open reader points)

Next step for the author: take each cut text as your text, restoring only a required fact a cut removed (the security grounds, a behaviour change, the one case a reviewer would assume was tested), and delete the sentences the reader quoted in answer 6 unless they hold such a fact; the AI disclosure sentence always stays. Done: the text is clean.

## 25-LOW-qvm-template-u2f-and-defense-in-depth.md

Cut text: `/srv/lanes/council/DOCS-ADV-02-2-A2-25/round-3/cut-25-LOW-qvm-template-u2f-and-defense-in-depth.md` (33 cuts applied, 0 not found in the text).

### Cuts

- REPLACE "The dom0 tool that installs templates checks each package against the key of whatever repository the update qube names, including repositories you turned off." WITH "In dom0, `qvm-template` checks each package against the key of the repository the update qube names, even if you disabled it."
- REPLACE "The `qvm-template` check still requires a valid Qubes signature on every package, and Qubes OS trusts those keys by default, so the bug only overrides your choice of channel." WITH "`qvm-template` still requires a valid Qubes signature on every package. Qubes trusts those keys by default, so only your channel choice is overridden."
- REPLACE "The Whonix template item needs a dom0 administrator to switch an existing qube to a Whonix template." WITH "The Whonix issue requires a dom0 administrator to switch an existing qube to a Whonix template."
- DELETE "These bugs are worth fixing because several silently override user choices."
- REPLACE "Sent for the qrexec, Whonix firewall, Salt and Xfce items. The rest were not sent, see [Upstream](#upstream)." WITH "Only qrexec, Whonix firewall, Salt and Xfce items were sent. See [Upstream](#upstream)."
- REPLACE "`qvm-template` reads the keys of **all** these repositories. It ignores `enabled = 0` and the options `--disablerepo`, `--enablerepo` and `--repoid`." WITH "`qvm-template` reads all repository keys regardless of `enabled = 0`, `--disablerepo`, `--enablerepo` or `--repoid`."
- REPLACE "An independent review downgraded this to LOW, as defence in depth." WITH "An independent review rated this LOW (defence in depth)."
- REPLACE "It rejects disabled or unknown repositories without falling back to `args.keyring` for unknown ones." WITH "It rejects disabled and unknown repositories, with no `args.keyring` fallback for unknown ones."
- REPLACE "The same service maps the fields `permissions` and `permissions_rpid` to the CBOR keys `7` and `8`, instead of the CTAP 2.1 keys `9` and `10`." WITH "The service maps `permissions` and `permissions_rpid` to CBOR keys `7` and `8` instead of CTAP 2.1's `9` and `10`."
- REPLACE "Qubes 4.3 denies `ctap.ClientPin` by default, so an administrator must explicitly allow it." WITH "Qubes 4.3 denies `ctap.ClientPin` unless an administrator explicitly allows it."
- REPLACE "Its tests and logs are in the [patch index](../../patches/verified/core-python/README.md). It supersedes the earlier" WITH "The [patch index](../../patches/verified/core-python/README.md) lists tests and logs. It supersedes"
- REPLACE "The storage qube sends a duplicate `<chunk>.enc` while an earlier large chunk is still being imported." WITH "The storage qube sends a duplicate `<chunk>.enc` while dom0 imports an earlier large chunk."
- REPLACE "The extractor processes queued entries before the error marker at the tail." WITH "The extractor drains the queue up to the error marker."
- REPLACE "The narrow race was not exploited live, and the final restore outcome is unknown." WITH "The narrow race wasn't exploited live. The restore outcome is unknown."
- REPLACE "The duplicate arrives while `ExtractWorker3` is still importing the earlier chunk." WITH "`ExtractWorker3` is still importing the earlier chunk when the duplicate arrives."
- REPLACE "When `scrypt` authentication fails, `restore.py:1251` runs `os.unlink(fulloutput)`, which deletes the previously verified chunk already sitting in the `to_extract` FIFO." WITH "When `scrypt` authentication fails, `restore.py:1251` calls `os.unlink(fulloutput)`, deleting the verified chunk queued in `to_extract`."
- REPLACE "It needs a deliberate template switch by a dom0 administrator." WITH "A dom0 administrator must deliberately switch templates."
- REPLACE "So that re-templated qube can start a clearnet disposable without a prompt." WITH "The qube can therefore start a clearnet disposable without a prompt."
- REPLACE "So IPv6 packets that aren't TCP skip the reject rule and hit `counter accept` at line `424`." WITH "Non-TCP IPv6 packets therefore skip rejection and reach `counter accept` at line `424`."
- REPLACE "A qrexec call whose service name and argument exceed about 4 KiB is refused, and the qrexec-daemon of the calling qube exits in dom0." WITH "If the service name and argument exceed about 4 KiB, qrexec refuses the call and the caller's qrexec-daemon exits in dom0."
- REPLACE "The message layouts rule out one qube disabling another's qrexec this way, but this was not tested." WITH "The message layouts rule out disabling another qube's qrexec this way, but this wasn't tested."
- REPLACE "After the reconnect, a stale handler can match a reused `SOCKET<fd>` ident. This was reproduced on `libvchan-socket`." WITH "After reconnecting, a stale handler can match a reused `SOCKET<fd>` ident, as reproduced on `libvchan-socket`."
- REPLACE "Only dom0's `/var/log/qubes/qrexec.<vm>.log` receives the data. No qube sees it." WITH "The data goes only to dom0's `/var/log/qubes/qrexec.<vm>.log`, never to a qube."
- REPLACE "A policy handler killed by a signal leaks its pending slot, because the daemon reaps only children that exited normally." WITH "A signalled policy handler leaks its pending slot because the daemon reaps only normally exited children."
- REPLACE "This availability and hardening issue affects only local users in the same qube." WITH "This affects availability and hardening only within the same qube."
- REPLACE "Of 4008 property injections, 0 got through." WITH "All 4008 property injections failed."
- REPLACE "This affects only Salt states that a dom0 administrator runs, and the shipped Qubes formulas write it as `pci_strictreset`." WITH "Only dom0 administrators' Salt states are affected. Shipped Qubes formulas use `pci_strictreset`."
- REPLACE "In dom0, Ctrl+Alt+L opens the logout dialog instead of locking the screen." WITH "Ctrl+Alt+L opens the logout dialog instead of locking the screen."
- REPLACE "The proof index files this result as Class A1 / Class A2." WITH "The proof index assigns Class A1 / Class A2."
- REPLACE "To re-run it from a clone of this repository:" WITH "Rerun from a repository clone:"
- REPLACE "On 18 December 2026 the qrexec item was corrected." WITH "18 December 2026: qrexec correction."
- REPLACE "The findings come from the third review pass, which ran 12 parallel reviews and first identified the PIN-command and denied-PIN items." WITH "The third pass ran 12 parallel reviews and first identified both PIN issues."
- REPLACE "The five searches `h01`, `h04`, `h06`, `h09` and `h11` found `0` vulnerabilities at the QSB bar after source audits and fuzzing or harness runs." WITH "Source audits and fuzzing or harness runs in `h01`, `h04`, `h06`, `h09` and `h11` found no QSB-level vulnerabilities."

### Reader

1. This advisory collects mostly low-severity Qubes OS hardening and reliability bugs. The main finding is that a compromised update qube can override the user's choice of template repository without bypassing RPM signature checks. None of the findings demonstrates a security breach under the Qubes threat model.

2. Users who select stable templates can receive signed testing or community templates instead. Users who explicitly allow `ctap.ClientPin` risk losing access to a shared security key. A compromised backup storage qube can cause deletion of a verified chunk, though the effect on the restore is unknown. Other problems include loss of qrexec connectivity, unexpected clearnet disposables after switching templates, and a screen-lock shortcut that opens the logout dialog.

3. The linked `qvm-template` patches make dom0 enforce repository selection and reject disabled or unknown repositories. Other patches address U2F filtering, split-gpg2 parsing and several configuration and reliability bugs. The advisory also retracts an incorrect backup fix claim and corrects which qube loses qrexec after a long argument. The backup race remains unfixed.

4. Dom0 knows which repositories the user enabled and can enforce that choice independently of the untrusted update qube. Signature verification alone establishes that a package is authentic, not that the user selected its distribution channel.

5. I'd check whether the template fixes preserve legitimate repository overrides and whether a live installation confirms the mocked tests. I'd also ask how the U2F patch handles `SET_PIN` and `CHANGE_PIN` specifically. The description mentions permission checks and CBOR sanitization but doesn't say whether it prevents the lockout. Finally, I'd reconcile the claim that only four groups were sent upstream with the previously filed stubdomain issue.

6. I skimmed or would have skipped these sentences:

   - “An independent review rated this LOW (defence in depth).”
   - “This weakens schema filtering and breaks functionality.”
   - “The review rated it MEDIUM race hardening (`qsb_worthy: false`).”
   - “Rated LOW and outside the Qubes threat model.”
   - “These are functional and hygiene bugs only, with no memory corruption or security impact.”
   - “12 December 2026: added upstream status by patch.”
   - “Models used: findings and most reviews by models the records don't name, review of the Whonix items by Kimi K3, patch repair and verification by Claude Opus 5.5, patch review by Gemini 4 Neon and Gemini 4 Carbon, text by Claude Opus 5.5.”

7. There is no collapsed section titled “Testing and verification.” I'd open the linked qrexec proof and the backup test section because the advisory corrects earlier claims about both. I'd also look for the template tests to see exactly what the mocked verification establishes.
