# push: QubesOS/qubes-core-admin#1000, revision for ben-grande's review (thread 4946685083)

Branch fix/dispvm-persist-firewall on faycalbaklouti/qubes-core-admin, base main 54618967 (unchanged).
Current remote head: 04f9be8b0c1f7d0fbd56b4de1dfc47d020bde8b0 (pushed 16 Dec 08:15Z). Push with lease on it.

Bundle: /srv/qubes-lab/runs/completion-20261212/RESUBMIT-V3-core-admin/PR-1000/rules/qubes-core-admin-1000.bundle (54618967..v4/1000), head 9c1a42fd3ae82484abfbf1d0cc2a80378a5c4a46, tree 4a031e1883fe1fc82abddb701e2534179a0dd2a3.
Commits (author faycalbaklouti <133955468+faycalbaklouti@users.noreply.github.com>, unsigned, no trailers; sign when rebuilding, keep the messages):
1. 99466c34 Save firewall rules cloned from the disposable template (the fix; message unchanged from 22ff0cad)
2. 9c1a42fd tests: firewall rules cloned for a disposable are saved (unchanged from 04f9be8b)

Only change against 04f9be8b: qubes/vm/dispvm.py:655
-        if self.firewall != qubes.firewall.Firewall(self):
+        if self.firewall.rules != qubes.firewall.Firewall(self).rules:

Title and body stay as posted (no sentence describes how the comparison is written).
After the push, post the reply item RESUBMIT-V3-core-admin-PR-1000-rules-reply in the same thread (in_reply_to 4946685083).
