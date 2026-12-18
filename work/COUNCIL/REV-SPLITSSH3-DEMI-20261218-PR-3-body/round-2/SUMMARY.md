# Council REV-SPLITSSH3-DEMI-20261218-PR-3-body, round 2 (prose, QubesOS/qubes-app-linux-split-ssh), author Claude Fable 5.1 (refusal fallback for Claude Opus 5.5)

| critic | state | blocking points | verdict | time |
|---|---|---|---|---|
| cut body.md: openai/gpt-6.3-astra | 12 cuts applied, 0 not found | - | - | 36 s |
| reader body.md: openai/gpt-6.3-astra | ok | 0 | lead restated | 38 s |

RESULT: clean (0 open reader points)

Next step for the author: take each cut text as your text, restoring only a required fact a cut removed (the security grounds, a behaviour change, the one case a reviewer would assume was tested), and delete the sentences the reader quoted in answer 6 unless they hold such a fact; the AI disclosure sentence always stays. Done: the text is clean.

## body.md

Cut text: `/srv/lanes/council/REV-SPLITSSH3-DEMI-20261218-PR-3-body/round-2/cut-body.md` (12 cuts applied, 0 not found in the text).

### Cuts

- REPLACE "The per-key limits the vault's agent enforces (confirmation at each use, one destination host, a lifetime) are what keep it from using the key freely." WITH "The vault's agent restricts each key by confirmation at each use, destination host or lifetime."
- REPLACE "In a Fedora-based vault the agent service loads every key without these limits whenever it starts, for example at each vault boot." WITH "In a Fedora-based vault the agent service loads every key without these limits at each start."
- REPLACE "Shown on Qubes OS 4.3.2 with the shipped 1.1.0 in a Fedora 44 vault: after a vault boot a client qube signed with every restricted key, with no confirmation, host or lifetime limit applied." WITH "After a Fedora 44 vault boot, a client qube signed with every restricted key without any of these limits."
- REPLACE "On every template, `split-ssh add` and `split-ssh reload` also load a key without its options when the option file exists but can't be read, and say nothing." WITH "On every template, `split-ssh add` and `split-ssh reload` also silently ignore existing but unreadable option files."
- REPLACE "DemiMarie asked that this be an error, and then that the loading move to Python." WITH "DemiMarie requested an error here and a Python loader."
- REPLACE "Both scripts checked the option file with the shell's `-r` test before reading it." WITH "Both scripts used `-r` to check the option file."
- REPLACE "The key loading is now one Python program, `load-keys`, which the service and the add and reload commands both use." WITH "The service and both commands now share one Python loader, `load-keys`."
- REPLACE "If an existing option file can't be read, is a dangling link or a directory, or holds a NUL byte, the program prints the file and the reason and does not load that key." WITH "For an unreadable option file, dangling link, directory or NUL byte, the loader names the file, reports the reason and skips the key."
- REPLACE "The service now logs ssh-add's messages to its journal instead of dropping them." WITH "The service now logs ssh-add's messages to its journal."
- REPLACE "The labelling of the helper scripts is unchanged, so the labelling half of the issue stays open." WITH "The helper scripts' SELinux labelling remains an open issue."
- REPLACE "With the option files readable, `split-ssh add`, `split-ssh reload` and a service restart load all five keys as before, and the three new tests fail on the shipped package and pass on the branch." WITH "With readable option files, both commands and a service restart load all five keys. The three new tests fail on the shipped package and pass on the branch."
- REPLACE "A `-c` key loaded by the service is refused, never confirmed, unless the service's agent has an askpass program" WITH "Without an askpass program, the service's agent refuses `-c` keys"

### Reader

1. Split SSH can load restricted keys without their restrictions when a Fedora vault starts. A compromised client qube that already has access to the agent can then use those keys without the safeguards the vault user chose.

2. Fedora vault users lose confirmation, destination and lifetime restrictions at service startup. On any template, users of `split-ssh add` and `split-ssh reload` can also lose restrictions if an existing option file is unreadable.

3. The service and both commands share a Python loader that reports invalid or unreadable option files and skips the affected keys. The commands stop at the first failure; the service logs it and continues. The service runs the loader as the vault user.

4. SELinux lets the service check that an option file exists but prevents it from reading the file. Running the loader in the domain that already reads the keys addresses that problem. Sharing the loader keeps the three entry points consistent. DemiMarie requested Python.

5. I’d check that a genuinely absent option file still permits an unrestricted key, that each restriction works after reboot, and that a failed reload cannot leave an earlier unrestricted copy of the key available. I’d also ask what consequences the unresolved SELinux labelling issue still has.

6. I would have skimmed these sentences:
   - “It controls only its own qube and sends sign requests through the forwarded socket.”
   - “DemiMarie requested an error here and a Python loader.”
   - “Both did the same when ssh-add failed.”
   - “The packages depend on python3.”
   - “Written with AI assistance: Claude Fable 5.1 wrote the code, the tests and this text (from a fact sheet) and ran every build and test shown here on Qubes OS 4.3.2, Claude Opus 5.5 did the reading and the SELinux analysis, GPT 6.3 Astra reviewed the plan, the code and the final tree in four rounds, Gemini 4 Neon cut and reviewed this text, and no step was checked by hand.”

7. Yes. I’d want to see whether the tests exercised all three restrictions through the forwarded socket after a real vault boot, and whether ordinary unrestricted keys still worked.
