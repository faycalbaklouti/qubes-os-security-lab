# qubes-manager: the crash dialog cuts error messages at the first `<`

Not a security issue and not reported by a user, so this is a tracker note only (no issue, no PR).

## What breaks

When a Qube Manager tool hits an unhandled exception, `utils.handle_exception()` shows a "Houston, we have a
problem..." box. It puts the exception text into HTML as it is, so Qt takes anything after a `<` for a tag
and the rest of the message is lost. Python messages often contain `<`, for example
`'<' not supported between instances of 'NoneType' and 'int'` or `<class 'dict'>`.

No text from another qube was found to reach this box (see `DIFF-FROM-VERIFIER-PATCH.md`, point 2 of the places left alone), which
is why it is not part of the security fix.

## How to see it

On `main` at `55a87fe7`, Fedora 41 container with Qt 6.8.3, calling the hook with a `TypeError` whose
message is `'<' not supported between instances of 'NoneType' and 'int'; got <class 'dict'>`:

```
Whoops. A critical error has occurred. This is most likely a bug in Qubes Manager.

TypeError: '
at line 16
of file /exp/exc_hook.py.
```

The message stops after `TypeError: '`.

## Fix

One line, once the security fix has added the helper: pass `error` and `filename` through
`utils.escape_for_rich_text()` in the `.format(...)` call of `handle_exception()`. Not written as a patch and
not tested beyond the reproduction above.
