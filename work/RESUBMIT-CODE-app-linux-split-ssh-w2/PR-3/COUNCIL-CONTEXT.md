# Context for the council: QubesOS/qubes-app-linux-split-ssh#3

Read at 21:52 UTC on 14 Dec 2026. The PR is open with one commit `b17a6d9a2db2` on `main` `b7082e9c22cf`, no review, one comment.

## Maintainer comments

DemiMarie on the PR, 14 Dec 17:23 UTC (https://github.com/QubesOS/qubes-app-linux-split-ssh/pull/3#issuecomment-7707738891):

> Can you treat “file exists but cannot be read” as an error?  That’s extremely easy in Python.

DemiMarie on the issue, 14 Dec 17:24 UTC (https://github.com/QubesOS/qubes-issues/issues/11396#issuecomment-7707753660):

> I think this is both an SELinux labeling but and an error-handling bug.

## The diff now on the PR (to be replaced)

```diff
diff --git a/src/start-agent b/src/start-agent
index c96dbc9..baac254 100755
--- a/src/start-agent
+++ b/src/start-agent
@@ -40,10 +40,9 @@ for key in "$KEYDIR"/*; do
         *.pub|*.ssh-add-option) continue ;;
     esac
     grep -q -- "PRIVATE KEY-----" "$key" || continue
-    opts=""
-    if [ -r "${key}.ssh-add-option" ]; then
-        opts=$(cat -- "${key}.ssh-add-option")
-    fi
+    # No "[ -r ]" test here: under SELinux this script runs as init_t, which
+    # is denied access to files in ~/.ssh, while the commands it runs are not.
+    opts=$(cat -- "${key}.ssh-add-option" 2>/dev/null || true)
     # shellcheck disable=SC2086
     runuser -u "$USER" -- env SSH_AUTH_SOCK="$SOCK" ssh-add $opts "$key" \
         2>/dev/null || true
```

## `src/start-agent` on `main`, lines 37 to 52 (runs as root from `split-ssh-agent@.service`, under `set -eu`)

```
    37	for key in "$KEYDIR"/*; do
    38	    [ -f "$key" ] || continue
    39	    case "$key" in
    40	        *.pub|*.ssh-add-option) continue ;;
    41	    esac
    42	    grep -q -- "PRIVATE KEY-----" "$key" || continue
    43	    opts=""
    44	    if [ -r "${key}.ssh-add-option" ]; then
    45	        opts=$(cat -- "${key}.ssh-add-option")
    46	    fi
    47	    # shellcheck disable=SC2086
    48	    runuser -u "$USER" -- env SSH_AUTH_SOCK="$SOCK" ssh-add $opts "$key" \
    49	        2>/dev/null || true
    50	done
    51	
    52	wait "$AGENT_PID"
```

## `src/split-ssh` on `main`, lines 73 to 97 (`add` and `reload`, run by the user, under `set -eu`)

```
    73	load_from_dir() {
    74	    [ -d "$keydir" ] || {
    75	        echo "no key directory: $keydir" >&2
    76	        exit 1
    77	    }
    78	    found=0
    79	    for key in "$keydir"/*; do
    80	        [ -f "$key" ] || continue
    81	        case "$key" in
    82	            *.pub|*.ssh-add-option) continue ;;
    83	        esac
    84	        grep -q -- "PRIVATE KEY-----" "$key" 2>/dev/null || continue
    85	        found=1
    86	        opts=""
    87	        if [ -r "${key}.ssh-add-option" ]; then
    88	            opts=$(cat -- "${key}.ssh-add-option")
    89	        fi
    90	        # shellcheck disable=SC2086
    91	        SSH_AUTH_SOCK="$sock" ssh-add $opts -- "$key"
    92	    done
    93	    [ "$found" = 1 ] || {
    94	        echo "no keys found in $keydir" >&2
    95	        exit 1
    96	    }
    97	}
```

## Other facts

- The unit: `ExecStart=/usr/lib/split-ssh/start-agent %i`, `Restart=on-failure`, `RestartSec=5`.
- `src/start-forwarder` reads its config with `VAULT=$(cat "$VAULT_FILE")` after a `[ ! -s ]` test, under `set -eu`.
- Tests: `tests/splitssh/tests.py`, class `TC_00_Direct` on `SplitSSHBase` (8 tests). `setUp()` creates a vault and a client qube, generates `~/.ssh/identities.d/work/id_test` in the vault and starts `split-ssh-agent@work.service`.
- The issue QubesOS/qubes-issues#11396 carries `needs diagnosis`, `pr submitted`, `P: default`, `affects-4.3`.
- `sem.txt` and `sepol-f44.txt` beside PLAN.md hold the shell and policy checks the plan cites.
