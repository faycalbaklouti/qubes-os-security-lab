# PLAN: linuxboot/heads#2280 body rework (author: Claude Opus 5.5)

Problem: the live body is 12,900 characters with a long table, two patch sections and three trace folds. The maintainer, tlaurion, opened draft PR #2295 on 15 Dec ("Fixes the vulnerabilities reported in #2280", "Draft until ... the disclosure walkthrough on #2280"), so our RFC-patch section is out of date.

Options:
A. Leave the body, add a line pointing to #2295. The issue stays hard to scan while he uses it for his walkthrough.
B. Rewrite: grounds first, the three problems numbered as before (his PR refers to them), paste-able USB repro with expected/actual, one fold with the decisive serial lines, the screenshot pair, #2295 as the fix, our patches only as reference on the proof page. New symptom title.

Maintainers' preference: tlaurion writes his own fix and plans a walkthrough on the issue, so he needs the problems and the reproduction, not our patches. Choice: B. The judge should check that tlaurion hasn't started the walkthrough in the thread in a way that quotes the old body.
