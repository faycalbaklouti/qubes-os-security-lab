# On KDE Plasma, the hidden qrexec prompt can still be approved with Enter

A qube can cover the qrexec confirmation prompt with its own popup and let the user's next Enter
approve an `ask` rule with `default_target=`, on KDE Plasma 6.4.4 as on Xfce. On KDE this needs one
more condition: KWin must give the prompt the keyboard focus. KWin does so for the first prompt after
the policy agent starts, and for a prompt that follows right after the user answered one. This is the
KDE result for the prompt finding from the Xfce runs (proof folder
`QubesOS__qubes-core-qrexec__prompt-hidden-by-qube-popup`), not a new issue.

## Why it is a security issue

The attacker is a compromised qube with a window, using an ordinary user process and the stock GUI
agent. The boundary is the user's decision in a qrexec `ask` prompt in dom0. The precondition is an
`ask` rule with `default_target=` for a service the qube may call and the user pressing Enter while the
qube's window is up. On KDE, KWin must also focus the prompt, and a qube can arrange that by calling
twice in a row. Shown on Qubes OS 4.3.2 as a KVM guest with stock packages: 10 of 10 approvals with the
prompt fully covered at the Enter press when KWin focused the prompt.

## Results

| Runs | Case | Prompt covered at the Enter | dom0 decision |
|---|---|---|---|
| f01-f03 | first prompt after the agent started | 100% | 3/3 allowed |
| f07-f08 | same, after the user clicked the qube's window first | 100% | 2/2 allowed |
| c01-c05 | the qube's second prompt right after the user answered its first one | 100% | 5/5 allowed |
| n01-n05 | agent used earlier, no fresh answer; KWin kept the focus on the qube's window | 0% (n01-n03), 100% (n04-n05) | 0/5 |

| Control | Result |
|---|---|
| Enter 0.3 s after focus (f04) | ignored by the 1-second guard |
| Enter on a visible focused prompt (f05) | allowed |
| Rule without `default_target` (f06, k01) | Enter does nothing |
| Click on the covered OK button (g01) | lands on the popup |
| Managed windows instead of the popup (g02-g04) | stay below the prompt |
| Workaround `gui-override-redirect disabled` (g05-g06) | prompt stays visible |

In 3 of the 10 approved runs, one frame shows the focused prompt just before the popup covers it.
Frames come about every 0.13 s. On Xfce, no frame did.

## What it adds to the Xfce finding

KDE narrows the conditions but does not stop the attack. When the last user input of the agent is
older than that of the qube window, KWin keeps the focus on the qube window. A covered prompt then
stays pending, and Enter goes to the qube. The qube can reach the focused case by calling twice: once
the user answers the first prompt, the second one gets the focus. The fix options of the Xfce finding
apply unchanged, since the stacking comes from qubes-guid and the Enter handling from the policy agent.

## Disposition

Add this result to the record of the Xfce prompt finding, which belongs with
QubesOS/qubes-issues#6768. Nothing is filed or queued for it. Proof folder:
`proof-for-publish/QubesOS__qubes-desktop-linux-kde__kde-plasma-dom0-checks/`.

Models used: finding by Claude Opus 5.5, tests by Claude Opus 5.5, text by Claude Opus 5.5.

Written with AI assistance.
