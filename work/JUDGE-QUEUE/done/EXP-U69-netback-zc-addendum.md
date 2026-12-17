# EXP-U69-netback-zc-addendum: sent

- time: 2026-12-17T22:41:31Z
- tool: hsend.py through the local hydroxide SMTP bridge, run by the orchestrator after the Claude-only mail judge's send verdict
- verdict: /srv/qubes-lab/runs/completion-20261212/JUDGE-QUEUE/verdicts/EXP-U69-netback-zc-addendum.json (judge anthropic/claude-opus-5-5, lane JQ-MAIL-XEN-U69-ADD-20261217, 31 of 31 assistant messages Claude)
- to: security@xenproject.org, no Cc
- subject: Re: [BUG] xen-netback: backend crash on guest disconnect with a delayed zerocopy completion [sec:low]
- Message-ID: <email>
- In-Reply-To and References as transmitted: <email> (the EXP-U69-01 report of 19:42 UTC)
- body sha256: 47245838fb99475ecdb87060a56fadd506c059539caedc3fb58df64c5ed25e27
- Sent folder: present (IMAP header search by Message-ID); stored copy's In-Reply-To contains the first id: False
- duplicate checks before sending: ACTIONS.md, JUDGE-QUEUE done/claimed/held, and the Sent folder (7 xen-netback mails: 6 different earlier reports and RFCs, and the first report; no earlier reply in this thread)
- threading: hsend.py set In-Reply-To and References to the first report's Message-ID. Proton's Sent copy, as hydroxide shows it over IMAP, has neither header, but the delivered copies of our 12 Dec xen-netback list replies on lore keep both (checked 17 Dec), so the Sent view drops them, not the delivery.
