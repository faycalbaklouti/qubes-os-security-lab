# Installing refusal-fallback 2026-12-21.1 on the workstation

These steps are for the orchestrator, who runs them as `user` on the workstation; this lane didn't touch that
copy. Run them only if the owner approves option A in SUMMARY.md: the shape review (GPT 6.3 Astra, three rounds)
blocks commit 1, so this lane installed nothing, on aws2 either.

The new file adds same-model retries (`primaryRetries`), and it no longer counts a run that senpi's repetitive-turns
correction starts as the episode's re-run. With `primaryRetries` 0 it sends and switches what 2026-12-17.4 does on every
path the default unit test exercises; the one intended difference is a senpi correction run during an episode.

The reviewed file is `refusal-fallback.ts` in this lane folder on the lab host: tree `d2376362`, sha256
`fffa64f076d94a4e3417b2f790284fd781a331c3c54e5302046eecbdd462ceac`.

1. Check that the workstation still has 2026-12-17.4, the copy that aws2 and the tracker had on 21 Dec. If the hash
   differs, stop: the copy was changed since, and the change must be merged by hand.

   ```sh
   sha256sum ~/.omo/agent/extensions/refusal-fallback.ts
   # expected: 2b255bb5a8d17eb75e051283188453e1cc09f33d019836c10349d5a83ae52576
   ```

2. Fetch the reviewed file next to the extensions folder (same file system, so the `mv` in step 3 is atomic), and
   check its hash.

   ```sh
   scp aws:/srv/qubes-lab/runs/completion-20261212/REFUSAL-RETRY-20261221/refusal-fallback.ts ~/.omo/agent/refusal-fallback.ts.new-20261221
   sha256sum ~/.omo/agent/refusal-fallback.ts.new-20261221
   # expected: fffa64f076d94a4e3417b2f790284fd781a331c3c54e5302046eecbdd462ceac
   ```

3. Back up the current file and config outside the extensions folder, then install. senpi auto-loads every `.ts`,
   `.js`, `.mts` and `.mjs` file in `extensions/` and reports other files there, so the backup stays outside it.

   ```sh
   cp -p ~/.omo/agent/extensions/refusal-fallback.ts ~/.omo/agent/refusal-fallback.ts.bak-20261221
   cp -p ~/.omo/agent/refusal-fallback.json ~/.omo/agent/refusal-fallback.json.bak-20261221
   chmod 644 ~/.omo/agent/refusal-fallback.ts.new-20261221
   mv ~/.omo/agent/refusal-fallback.ts.new-20261221 ~/.omo/agent/extensions/refusal-fallback.ts
   ```

4. Set `primaryRetries` to 3, the value the brief gives for aws2. The workstation's config differs from aws2's (scope `/home/user/sec`,
   `homeModel`, `returnAfterMinutes`), so only this key changes.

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

5. Let it load. senpi's config-reload watches `~/.omo/agent/extensions` and reloads a session at its next idle edge,
   and omo vetoes that while subagents or DAG runs are in flight. So finish a turn with no children running, or start a
   new session. Then check the newest `refusal-fallback.loaded` entry of the orchestrator's session: it must show
   `"version":"2026-12-21.1"` and `"primaryRetries":3`. Replace `<session dir>` with the folder of that session under
   `~/.omo/agent/sessions/`.

   ```sh
   f=$(ls -t ~/.omo/agent/sessions/<session dir>/*.jsonl | head -n 1)
   grep '"refusal-fallback.loaded"' "$f" | tail -n 1
   ```

6. To roll back, restore both backups. The session reloads them the same way.

   ```sh
   mv ~/.omo/agent/refusal-fallback.ts.bak-20261221 ~/.omo/agent/extensions/refusal-fallback.ts
   mv ~/.omo/agent/refusal-fallback.json.bak-20261221 ~/.omo/agent/refusal-fallback.json
   ```

`ops_sync.py` publishes the installed file and config to the tracker (`ops/omo/extensions/refusal-fallback.ts`,
`ops/omo/refusal-fallback.json`) at its next run. To keep the new test with the other refusal-fallback QA files, copy
`test/refusal-fallback.test.ts` and `refusal-fallback.before.ts` from this lane folder into
`~/sec/ledger/refusal-fallback-qa/`. Add both to `ops_sync.py`, `FILES.md` and `RESUME.md` in the same step, as the
resume rule asks. Run the test with explicit paths:

```sh
cd ~/sec/ledger/refusal-fallback-qa
EXT=$HOME/.omo/agent/extensions/refusal-fallback.ts BEFORE=$PWD/refusal-fallback.before.ts bun test --timeout 20000 ./refusal-fallback.test.ts
```
