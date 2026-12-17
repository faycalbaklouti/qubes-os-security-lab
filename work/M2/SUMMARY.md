# Lane M2: correction mails for the Devuan and Alpine series (12 Dec 2026, ~12:13 UTC)

Proofs (tracker):
- Devuan: https://github.com/faycalbaklouti/qubes-os-security-lab/blob/e64f3f0e6c29fca3885c1d1a1568a4f98d478114/proofs/waterfish__allinone__mail-series/README.md
- Alpine: https://github.com/faycalbaklouti/qubes-os-security-lab/blob/6cc675df5f28264c829184c2385d64a8cc78043d/proofs/ayakael__qports__mail-series/README.md
  (adds raw/abuild-verify-2of4-main.log: rerun of abuild verify for 2/4 on qports main b4549947 in alpine:3.25; the
  FAILED line was not in any earlier log.) Each folder carries its own scripts/ (README links fixed from ../scripts/).

Sent (refused={} and present in Proton Sent):
- Devuan follow-up <email> (In-Reply-To the cover <179706232691...>)
- Devuan [PATCH allinone R4.3-0.0.7 v2 1/2] <email> (reply to follow-up)
- Alpine follow-up <email> (In-Reply-To the cover <179706235706...>)
- Alpine [PATCH qports main v2 3/4] <email> (reply to follow-up)
No list archive (direct mail). Proton's Sent view doesn't show In-Reply-To, so threading on the recipient side is
not independently confirmed. v2 1/2 checked with git apply --check on the R4.3-0.0.7 import; 3/4 v2 on qports main.
Judgements: judgements/*.md. Final bodies: mail/*-followup.txt, sent .eml copies in mail/sent-*/.
