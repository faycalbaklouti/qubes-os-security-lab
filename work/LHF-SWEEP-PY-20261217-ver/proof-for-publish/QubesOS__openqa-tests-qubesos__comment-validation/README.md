# openQA trigger API: comment validation never rejects anything [bug:low]

The character check on `openQArun` comments passes for every comment. On the `PR_LABEL` path, the pipeline variables therefore reach the GitLab trigger exactly as written. The tracker's patch 03 fixes it.

No security impact was demonstrated. Who can reach this code depends on the server's `USER_ALLOWLIST` setting. It defaults to unset, and its production value isn't public.

| | |
|---|---|
| Code | QubesOS/openqa-tests-qubesos b80457c (16 Dec 2026), QubesOS/qubes-continuous-integration 47b178b8 |
| Fix | tracker `patches/verified/final-completion-20261212/03-openqa-tests-qubesos-comment-validation.diff` |
| Where it ran | Ubuntu lab host, Python 3.12.3, Flask 3.1.3, requests 2.34.2; all network calls stubbed, nothing sent anywhere |
| Not tested | the production server and its settings, the test machines, and what the forwarded values do after the trigger |

## Results

The real module ran in a Flask test client. A user that isn't on any list sent signed GitHub comment webhooks. A stub replaced the GitLab trigger and recorded what it would have received.

| comment | upstream, `USER_ALLOWLIST` unset | upstream + patch 03 | upstream, `USER_ALLOWLIST` set |
|---|---|---|---|
| `PR_LABEL=lab-test TEST_TEMPLATES=fedora-42` | forwarded | forwarded | ignored |
| `PR_LABEL=lab-test KERNEL_VERSION=6.12.40` | forwarded | forwarded | ignored |
| `PR_LABEL=lab-test WHONIX_REPO=a;b` | forwarded as `a;b` | `400 invalid parameters format` | ignored |
| `PR_LABEL=lab-test DEFAULT_TEMPLATE=x"y` | forwarded as `x"y` | `400 invalid parameters format` | ignored |

Decisive lines from `openqa-comment-validation.log`:

```
config user_allowlist: None
200 'done'  user=lab-outside-user comment='openQArun PR_LABEL=lab-test WHONIX_REPO=a;b'
    forwarded to GitLab trigger: {'variables[WHONIX_REPO]': 'a;b', 'variables[PR_LABEL]': 'lab-test'}
400 'invalid parameters format'  user=lab-outside-user comment='openQArun PR_LABEL=lab-test WHONIX_REPO=a;b'
    forwarded to GitLab trigger: nothing
```

The CI script that runs next on the same path writes its JSON parameter file with `echo`. A variable that contains a double quote gives invalid JSON (`start-openqa-repo-params-json.log`):

```
, "TEST_TEMPLATES": "fedora-42"x"
json.decoder.JSONDecodeError: Expecting ',' delimiter: line 2 column 32 (char 198)
```

## Rerun it

```
python3 -m venv venv
venv/bin/pip install flask requests PyJWT python-dateutil
venv/bin/python check_comment_validation.py openqa-tests-qubesos/api
venv/bin/python check_comment_validation.py patched-tree/api
venv/bin/python check_comment_validation.py openqa-tests-qubesos/api some-member
bash check_params_json.sh qubes-continuous-integration/scripts/start-openqa-repo
```

`patched-tree` is a copy of openqa-tests-qubesos with patch 03 applied by `git apply`. The shell check puts stub versions of `curl` and `jq` first in the search path, so the script never contacts GitLab or openQA.

## Files

- `openqa-comment-validation.log`: the regex check and the three webhook runs.
- `start-openqa-repo-params-json.log`: the JSON parameter file check.
- `check_comment_validation.py` and `check_params_json.sh`: the harnesses.

Models used: finding by Gemini 4 Neon, verification and harnesses by Claude Fable 5.1, text by Claude Fable 5.1, earlier input reading by Claude Opus 5.5 and GPT 6.3 Astra.
Written with AI assistance.
