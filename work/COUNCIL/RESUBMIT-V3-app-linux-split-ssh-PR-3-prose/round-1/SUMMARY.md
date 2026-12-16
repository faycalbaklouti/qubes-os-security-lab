# Council RESUBMIT-V3-app-linux-split-ssh-PR-3-prose, round 1 (prose, QubesOS/qubes-app-linux-split-ssh), author Claude Fable 5.1

| critic | state | blocking points | verdict | time |
|---|---|---|---|---|
| cut body.md: openai/gpt-6.3-astra | 12 cuts applied, 0 not found | - | - | 57 s |
| reader body.md: openai/gpt-6.3-astra | ok | 0 | lead restated | 58 s |
| cut title.txt: openai/gpt-6.3-astra | 0 cuts applied, 0 not found | - | - | 51 s |
| reader title.txt: openai/gpt-6.3-astra | ok | 0 | lead restated | 50 s |

RESULT: clean (0 open reader points)

Next step for the author: take each cut text as your text, restoring only a required fact a cut removed (the security grounds, a behaviour change, the one case a reviewer would assume was tested), and delete the sentences the reader quoted in answer 6 unless they hold such a fact; the AI disclosure sentence always stays. Done: the text is clean.

## body.md

Cut text: `/srv/lanes/council/RESUBMIT-V3-app-linux-split-ssh-PR-3-prose/round-1/cut-body.md` (12 cuts applied, 0 not found in the text).

### Cuts

- REPLACE "Security grounds: an attacker who controls a client qube that the qrexec policy lets use a vault's split-ssh agent can sign with a key the user limited to confirmation, one host or a lifetime, as if the key had no limits." WITH "An attacker controlling a client qube with qrexec access to the vault's split-ssh agent can sign without the key's confirmation, host or lifetime limits."
- REPLACE "These limits are what keeps a compromised client from using a key freely, since the private key never leaves the vault." WITH "The private key stays in the vault, but only these limits restrict its use by a compromised client."
- REPLACE "This needs qubes-split-ssh, an opt-in package, with option files in a Fedora vault, where SELinux enforcing is the default." WITH "This requires the opt-in qubes-split-ssh package and option files in a Fedora vault, where SELinux enforces by default."
- REPLACE "On Qubes OS 4.3.2 with the shipped 1.1.0 in a Fedora 44 vault, the repository's own test_080 showed a key with `-c` signing without confirmation after the agent service loaded it." WITH "On Qubes OS 4.3.2 with the shipped 1.1.0 in a Fedora 44 vault, a service-loaded `-c` key signed without confirmation."
- REPLACE "The service loads every key without the options in its option file. It does that at every start, so at every vault boot when the agent is started at boot." WITH "At every start, including vault boot when configured, the service loads every key without its options."
- REPLACE "So the `-r` test before `cat` is false and the options are skipped, while `cat` itself runs unconfined and can read them." WITH "The `-r` check therefore skips the options even though `cat` runs unconfined and can read them."
- REPLACE "On every template, `split-ssh add` and `split-ssh reload` have the same test, and they silently load a key without its options when the file exists but can't be read." WITH "On every template, the same check makes `split-ssh add` and `split-ssh reload` silently ignore existing but unreadable option files."
- REPLACE "Both places now test only that the file exists and let the existing `cat` read it under `set -e`." WITH "Both scripts now check for existence and let `cat` read the file under `set -e`."
- REPLACE "For the service this means the unit fails and restarts every 5 seconds, so that agent offers no keys until the file is fixed." WITH "The service fails and restarts every 5 seconds, offering no keys until the file is fixed."
- REPLACE "The SELinux labelling of the helper scripts is unchanged. Moving them or adding a file context changes paths that the Ansible collection's tests check, so I think that is a separate change. I asked about it in the reply." WITH "I asked separately about changing the helpers' SELinux labelling because moving them or adding a file context affects paths the Ansible collection's tests check."
- REPLACE "The second commit adds three tests. The service enforces `-c`, `split-ssh reload` fails on a mode-000 option file and on a dangling link, and the service fails on a dangling link and loads the key again once the link is removed." WITH "Three new tests cover service enforcement of `-c`, reload failure on mode-000 files and dangling links, and service failure on a dangling link followed by recovery when it is removed."
- REPLACE "With this branch all 11 tests pass on both templates, with one test per run skipped by setUp's own install check, and the fix commit alone passes the existing 8 on Debian 13." WITH "Both 11-test runs finished without failures, with one skip each from setUp's install check. The fix alone passed all 8 existing tests on Debian 13."

### Reader

1. Split SSH can load keys without the restrictions their owner configured. The patch fixes how the service and command-line tools read key options and stops them from loading a key when its options cannot be read.

2. Users with a Fedora vault, enforcing SELinux and per-key option files can have their keys loaded without confirmation, destination or lifetime restrictions. A compromised client already allowed to use the agent can then sign without those restrictions. On all templates, `add` and `reload` also silently ignore unreadable option files.

3. Both scripts check whether the options file exists and let `cat` read it. Missing files remain optional. Read failures and dangling links stop the script before it loads the affected key. The service retries every five seconds; a failed reload leaves only the preceding keys available.

4. SELinux gives the shell and `cat` different permissions. The shell's `-r` check can reject a file that `cat` can read. Letting the actual read determine success fixes that mismatch without changing SELinux labelling or paths that Ansible tests expect.

5. I'd check that an ordinary key without an options file still works, that `split-ssh add` handles read failures correctly, and that destination and lifetime restrictions survive service startup. I'd also check whether the five-second restart loop and partial reload are acceptable operationally.

6. I would have skimmed these sentences:

   > I asked separately about changing the helpers' SELinux labelling because moving them or adding a file context affects paths the Ansible collection's tests check.

   > Three new tests cover service enforcement of `-c`, reload failure on mode-000 files and dangling links, and service failure on a dangling link followed by recovery when it is removed.

   > Written with AI assistance: Claude Opus 5.5 wrote the patch and the tests and ran every build and test shown here on Qubes OS 4.3.2, Claude Fable 5.1 wrote this text, GPT 6.3 Astra reviewed the plan, the patch and the text, the model that first found the bug was not recorded, and no step was checked by hand.

7. Yes. I'd want to see the before-and-after confirmation behavior under enforcing SELinux, how the service recovers from a bad file, and whether the other key restrictions were tested or inferred from the shared loading path.

## title.txt

Cut text: `/srv/lanes/council/RESUBMIT-V3-app-linux-split-ssh-PR-3-prose/round-1/cut-title.txt` (0 cuts applied, 0 not found in the text).

### Cuts

- none

### Reader

1. Split SSH should read `.ssh-add-option` whenever the file exists. The title marks this as a medium-priority security fix.

2. Not stated. I can't tell when the file is currently ignored or who is affected.

3. It reads `.ssh-add-option` whenever the file exists.

4. Not stated.

5. Under what conditions does Split SSH currently ignore the file? Which security restriction does that bypass, and what happens if the file exists but cannot be read?

6. None.

7. Yes. I'd want to see the affected configuration, the behavior before and after the fix, and confirmation that setups without the file still work. No testing section is visible in the supplied text.
