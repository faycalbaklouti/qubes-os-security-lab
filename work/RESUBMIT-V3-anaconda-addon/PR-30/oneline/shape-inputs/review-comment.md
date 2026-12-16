Review thread on QubesOS/qubes-anaconda-addon#30, org_qubes_os_initial_setup/gui/spokes/qubes_os.py line 759 (the wrapped assignment):

ryrona2 (12 Dec, 4900692425): "Unnecessary extra level of parentheses. Remove?"
faycalbaklouti (12 Dec, 4901337759): kept them, citing black's 88-column limit.
ryrona2 (13 Dec): "Okay."
fepitre (16 Dec 12:58 UTC, 4946199391), maintainer: "We don't enforce it here where as others we do 80 limit chars. Please amend or add black lint job like other repos but definitively as different PR when it comes to reformatting."

Revision: the statement is put back on one line like its neighbours in apply() (lines 755-756 are 84 columns, this one 90). Nothing else changes. ast.dump of the file is identical before and after (logs/ast-check.txt). A black lint job would be a separate non-security PR, not part of this one.
