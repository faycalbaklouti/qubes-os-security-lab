# Council RESUBMIT-V3-core-agent-linux-3-PR-709, round 3 (prose, QubesOS/qubes-core-agent-linux), author Claude Fable 5.1

| critic | state | blocking points | verdict | time |
|---|---|---|---|---|
| cut body.md: openai/gpt-6.3-astra | 9 cuts applied, 0 not found | - | - | 50 s |
| reader body.md: openai/gpt-6.3-astra | ok | 0 | lead restated | 32 s |

RESULT: clean (0 open reader points)

Next step for the author: take each cut text as your text, restoring only a required fact a cut removed (the security grounds, a behaviour change, the one case a reviewer would assume was tested), and delete the sentences the reader quoted in answer 6 unless they hold such a fact; the AI disclosure sentence always stays. Done: the text is clean.

## body.md

Cut text: `/srv/lanes/council/RESUBMIT-V3-core-agent-linux-3-PR-709/round-3/cut-body.md` (9 cuts applied, 0 not found in the text).

### Cuts

- REPLACE "At every boot of a qube running systemd, `mount-dirs.sh` ends with `systemctl daemon-reload`." WITH "On every boot under systemd, `mount-dirs.sh` ends with `systemctl daemon-reload`."
- REPLACE "The reload came with custom-persist (91d312a), when `disable_persistent_home()` and `disable_persistent_usrlocal()` wrote runtime drop-ins for `home.mount` and `usr-local.mount`." WITH "custom-persist (91d312a) added the reload for runtime drop-ins for `home.mount` and `usr-local.mount`."
- REPLACE "Since 0a8274b they only create flag files, and `ConditionPathExists=` in those units checks them when they start, which is after `qubes-mount-dirs.service`." WITH "Since 0a8274b, custom-persist writes only flag files. The units check them with `ConditionPathExists=` at startup, after `qubes-mount-dirs.service`."
- REPLACE "So the reload is no longer needed, and this removes it." WITH "So the reload is no longer needed."
- REPLACE "One side effect: the reload ran after `/rw` was mounted, so it also loaded unit files that a template links into `/rw`." WITH "The reload ran after `/rw` was mounted, so it also loaded unit files that a template links there."
- REPLACE "Nothing in this repository creates such links, and I didn't test that case." WITH "Nothing in this repository creates such links."
- REPLACE "The second commit adds a unit test that runs the real `mount-dirs.sh` with stub commands and custom-persist enabled. Under systemd it checks that no `systemctl` runs and both flag files are created; without systemd it checks the exit status." WITH "The new test runs `mount-dirs.sh` with stub commands and custom-persist enabled. It checks for both flags and no `systemctl` calls under systemd, and exit status 0 otherwise."
- REPLACE "Stock 4.3.48 logs one reload request from `qubes-mount-dirs.service` on every boot; with the change there is none, both in a normal boot and with custom-persist enabled and only `/usr/local` persistent." WITH "Stock 4.3.48 logged one reload request from `qubes-mount-dirs.service` per boot, the patched version none. This held for normal boots and custom-persist with only `/usr/local` persistent."
- REPLACE "I didn't test Debian templates or a unit linked into `/rw`, and I didn't measure boot time, so I don't claim a speed-up." WITH "I didn't test Debian templates or a unit linked into `/rw`. Boot time was unmeasured, so I claim no speed-up."

### Reader

1. This removes an unnecessary systemd reload from the qube boot path. It also adds a regression test for custom-persist and preserves the script’s exit status on systems without systemd.

2. Every qube using systemd waits for PID 1 to rerun all generators and reload all unit files during boot. The description doesn’t say how much time this costs.

3. It removes `systemctl daemon-reload` from `mount-dirs.sh` and keeps `exit 0`. Unit files linked into `/rw` by a template will no longer be loaded at boot.

4. The reload was needed when custom-persist generated systemd drop-ins. It now writes flag files that the mount units check when they start, after the flags are in place.

5. I’d check whether any supported templates or documented configurations rely on the reload to pick up units from `/rw`. I’d also want to see the boot-time difference and confirm that `/home` and `/usr/local` mount correctly with and without custom-persist.

6. I skimmed these sentences:
   - “So the reload is no longer needed.”
   - “The new test runs `mount-dirs.sh` with stub commands and custom-persist enabled.”
   - “Written with AI assistance: AI models found the reload, wrote the change, the unit test and this description, and ran the live boot test on bare-metal Qubes OS 4.3.2 and the repository's tests in a container, with nothing checked by hand.”

7. Yes. I’d want to see whether the live boot test measured the improvement and checked the actual mounts. The stub test alone can’t establish either.
