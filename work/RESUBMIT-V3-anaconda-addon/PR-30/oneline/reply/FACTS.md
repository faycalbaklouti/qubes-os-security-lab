# Reply facts: QubesOS/qubes-anaconda-addon#30, review thread on qubes_os.py line 759

Who asked: fepitre (Frédéric Pierret, Qubes OS maintainer), 16 Dec 2026, inline reply 4946199391 in the thread ryrona2 opened about the parentheses:
"We don't enforce it here where as others we do 80 limit chars. Please amend or add black lint job like other repos but definitively as different PR when it comes to reformatting."

Background: on 12 Dec we answered ryrona2 that we kept the wrap because black's default limit is 88 and the joined line is 90 characters. fepitre says this repository doesn't enforce a line limit.

What changed: the commit is amended (same single commit, same message). The added statement in `QubesOsSpoke.apply()` is now one line, `self.qubes_data.allow_usb_keyboard = self.choice_allow_usb_keyboard.get_selected()`, like the neighbouring lines for the USB mouse and sys-usb options. The PR still adds exactly this one line and reformats nothing else.

Behaviour: unchanged. The Python AST of the file is identical before and after the amend.

Not done, and why: no black lint job. fepitre said a reformatting change belongs in a different PR; this PR doesn't add one.

Audience: fepitre, who asked for the amend. The reply should be one or two short sentences: what changed and that nothing else is reformatted. No thanks-for formula, no account of the AST check unless one clause, no recap of the earlier argument, no offer to send the lint PR.
