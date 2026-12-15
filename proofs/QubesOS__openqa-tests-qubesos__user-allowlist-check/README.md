# openqa-tests-qubesos: the allow-list check of advisory 75 on a stand-in unit

[Advisory 75][adv] reads the allow-list from the environment of the running trigger API in its first check under
"Am I affected?". I ran that command in seven cases on a stand-in: a transient systemd unit that loads an
environment file the way the unit of the trigger API does. No openQA server took part.

[adv]: ../../advisories/02-outside-threat-model-worth-fixing/75-LOW-openqa-trigger-api-repo-artifact-symlinks.md

## What the log shows

`allowlist-standin.log` is the output of `allowlist-standin.sh`. The unit under test runs a `sleep` command and
loads an optional environment file, as the unit of the API loads `/etc/default/gitlab-api`. The command is the
one in the advisory, with the unit name changed.

These are the seven cases and what the command printed. The number at the end is the exit status of `grep`.

1. The file holds `USER_ALLOWLIST=login-one login-two`: that line, 0.
2. The file holds `USER_ALLOWLIST=`: that line, 0.
3. The line is commented out: nothing, 1.
4. There is no environment file: nothing, 1.
5. A file with a value appears while the unit runs, and the unit is not restarted: nothing, 1.
6. The unit is restarted: that value, 0.
7. The unit is stopped: the shell error `cannot open /proc/0/environ`, 1.

So a line in the file is not enough. The value shows only after the unit starts with the line in place, and
an empty value shows as empty. The advisory says, from the code, that the API enforces the list only when
the value is not empty. This run shows only what the command prints.

## Setup

Ubuntu 24.04 with systemd 255, run as root on 15 December 2026. The log starts with the date, the boot ID and
the systemd version. Kernel samepage merging was on, and the result does not depend on timing or memory.

## Run it again

As root, on a machine with systemd:

```sh
sh allowlist-standin.sh
```

The script starts and stops a transient unit named `allowlist-standin`, writes `/run/allowlist-standin.env` and
removes that file at the end.

## Not tested

- No openQA server and no uwsgi took part. The real unit starts uwsgi as its main process, and the command
  reads the environment of that process.
- Nothing here shows whether an `openQArun` comment is accepted or refused.

## Files

- `allowlist-standin.sh`: the script.
- `allowlist-standin.log`: its output. No name was replaced.

Models used: the need for this check was raised in review by Claude Opus 5.5, Gemini 4 Carbon and Gemini 4 Neon, script by Claude Fable 5.2, changed and run by Claude Fable 5.1, text by Claude Fable 5.1, corrections by Claude Opus 5.5, review of the text by GPT 6.3 Astra, Gemini 4 Neon, Gemini 4 Carbon and Claude Opus 5.5.

Written with AI assistance.
