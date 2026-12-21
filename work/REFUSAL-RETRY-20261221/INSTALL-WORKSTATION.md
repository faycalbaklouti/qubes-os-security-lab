# Installing refusal-fallback 2026-12-21.1 on the workstation

The orchestrator runs these steps on the workstation. They run as `user`, and this lane didn't touch that copy. The
owner approved option A on 21 December ("few retries ok", with "a few" meaning 3). aws2 has run it since 02:18:20Z
with `"primaryRetries": 3` (SUMMARY.md).

The new file adds same-model retries (`primaryRetries`). It also stops counting a correction run, which senpi starts
after two identical replies, as the re-run of an episode. With `primaryRetries` 0 it sends and switches what
2026-12-17.4 does on every path the default unit test exercises. The one intended difference is a senpi correction run
during an episode.

The reviewed file is `refusal-fallback.ts` in this lane folder on the lab host: tree `d2376362`, sha256
`fffa64f076d94a4e3417b2f790284fd781a331c3c54e5302046eecbdd462ceac`.

1. Check that the workstation still has 2026-12-17.4, the copy that aws2 and the tracker had on 21 December. If the
   hash differs, stop. The copy was changed since then, and that change must be merged by hand.

   ```sh
   sha256sum ~/.omo/agent/extensions/refusal-fallback.ts
   # expected: 2b255bb5a8d17eb75e051283188453e1cc09f33d019836c10349d5a83ae52576
   ```

2. Fetch the reviewed file next to the extensions folder (same file system, so the `mv` in step 5 is atomic), and
   check its hash.

   ```sh
   scp aws:/srv/qubes-lab/runs/completion-20261212/REFUSAL-RETRY-20261221/refusal-fallback.ts ~/.omo/agent/refusal-fallback.ts.new-20261221
   sha256sum ~/.omo/agent/refusal-fallback.ts.new-20261221
   # expected: fffa64f076d94a4e3417b2f790284fd781a331c3c54e5302046eecbdd462ceac
   ```

3. Back up the current file and config outside the extensions folder. senpi loads every TypeScript and JavaScript
   file in that folder and reports other files there, so the backups stay outside it.

   ```sh
   cp -p ~/.omo/agent/extensions/refusal-fallback.ts ~/.omo/agent/refusal-fallback.ts.bak-20261221
   cp -p ~/.omo/agent/refusal-fallback.json ~/.omo/agent/refusal-fallback.json.bak-20261221
   ```

4. Set `primaryRetries` to 3 before the new file goes in. The running 2026-12-17.4 ignores the key, because it reads
   only the keys it knows. But senpi reloads a changed extension into each live session soon after the file
   lands, at that session's next idle edge. On aws2, two lanes reloaded in the 11 seconds between the file and the
   config, and they came up with `primaryRetries` 0. The config on the workstation differs from the one on aws2 (its own
   scope, home model and return time), so the script changes only this key.

   ```sh
   python3 - <<'PY'
   import json, os
   path = os.path.expanduser("~/.omo/agent/refusal-fallback.json")
   config = json.load(open(path))
   config["primaryRetries"] = 3
   tmp = path + ".new"
   open(tmp, "w").write(json.dumps(config, indent=2) + "\n")
   os.replace(tmp, path)
   print(config)
   PY
   ```

5. Install the file.

   ```sh
   chmod 644 ~/.omo/agent/refusal-fallback.ts.new-20261221
   mv ~/.omo/agent/refusal-fallback.ts.new-20261221 ~/.omo/agent/extensions/refusal-fallback.ts
   ```

6. Let it load. senpi watches `~/.omo/agent/extensions` and reloads a changed extension into each live session at its
   next idle edge. On aws2 the new file reached four running lanes within 70 seconds. An extension can veto the reload
   through `session_before_reload`, and omo does so while subagents or DAG runs it owns are in flight. senpi then shows
   `Hot-reload deferred: <reason>` and tries again at later idle edges. So finish a turn with no children running, or
   start a new session. Then check the newest `refusal-fallback.loaded` entry in the session file of the orchestrator.
   It must show `"version":"2026-12-21.1"` and `"primaryRetries":3`. In a bash tool call of that session,
   `PI_SESSION_FILE` names the file.

   ```sh
   grep '"refusal-fallback.loaded"' "$PI_SESSION_FILE" | tail -n 1
   ```

7. To roll back, restore both backups. The session reloads them the same way.

   ```sh
   mv ~/.omo/agent/refusal-fallback.ts.bak-20261221 ~/.omo/agent/extensions/refusal-fallback.ts
   mv ~/.omo/agent/refusal-fallback.json.bak-20261221 ~/.omo/agent/refusal-fallback.json
   ```

`ops_sync.py` publishes the installed file and config to the tracker (`ops/omo/extensions/refusal-fallback.ts`,
`ops/omo/refusal-fallback.json`) at its next run. To keep the new test with the other refusal-fallback QA files, copy
`test/refusal-fallback.test.ts` and `refusal-fallback.before.ts` from this lane folder into
`~/sec/ledger/refusal-fallback-qa/`. Add both to `ops_sync.py`, `FILES.md` and `RESUME.md` in the same step, as the
resume rule asks. Run the test with explicit paths. `BEFORE` must end in `.ts`: bun imports a file with another
ending, such as the `.bak-20261221` backup, as an asset, and the default test then fails.


```sh
cd ~/sec/ledger/refusal-fallback-qa
EXT=$HOME/.omo/agent/extensions/refusal-fallback.ts BEFORE=$PWD/refusal-fallback.before.ts bun test --timeout 20000 ./refusal-fallback.test.ts
```
