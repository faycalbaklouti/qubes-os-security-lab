# qubes-manager: a failed restore can end in an information box

Not a security issue and not reported by a user, so this is a tracker note only (no issue, no PR).

## What breaks

When a restore ends, `RestoreVMsWindow.thread_finished()` picks the kind of the result box by looking for
the word "successful" in the whole message. A failed restore whose error text happens to contain that word
gets the information box (blue "i" icon) instead of the warning box. The text in the box is still right:
it starts with the bold red "Finished with errors!". The error text can quote the stderr of the qube that
holds the backup, so that qube can choose the icon, and nothing else.

## How to see it

On `main` at `55a87fe7` and on the rich-text fix, Fedora 41 container with Qt 6.8.3. A throwaway test lets
`restore_do()` fail with each of two error texts and counts the box calls:

```
RESULT error text 'tar: read error': warning box calls 1, information box calls 0
RESULT error text 'tar: read was not successful': warning box calls 0, information box calls 1
```

The second line is the bug. The rich-text fix doesn't change it.

## Fix

Not written and not tested. The thread already knows which case it is in (`err_msg` is empty or not), so
`thread_finished()` can use that instead of searching the message.
