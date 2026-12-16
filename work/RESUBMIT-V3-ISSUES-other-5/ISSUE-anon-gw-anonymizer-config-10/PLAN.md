# PLAN (author: Claude Opus 5.5)

## Problem
The body names no symptom, links an internal patch path, and says "not booted in a live Whonix VM", which PR #11's proof has since overtaken; the title claims "cross-VM isolation" that nothing shows. A maintainer needs: which key is wrong, what onion-grater reads instead, who is affected (local clients only, not workstations, not Qubes-Whonix), and the PR.

## Options for the text
A. Short pointer: two to four sentences on the unused exe-paths key and its effect (from the code, marked as such), the limit (workstations and Qubes-Whonix unaffected), "#11 fixes this", proof link; retitle to the symptom.
B. Full report with steps to show the generated file lacks apparmor-profiles; longer, and duplicates PR #11.
C. Keep the title; replace only the patch link with the PR link.

## What the maintainers prefer
The only issue by others here (#1) is two lines; Whonix kloak reports are short. PR #11 already explains the matcher; the issue should not repeat it.

## Choice
A, with the title change (tag kept: bug:low).

## Decision after round 1
Option A with evidence qualification; Whonix bug-report guidance (steps, expected, actual, context) kept short because #11 holds the rest.
