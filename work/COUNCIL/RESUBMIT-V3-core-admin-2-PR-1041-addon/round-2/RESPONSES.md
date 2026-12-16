# RESPONSES, round 2 (plan), author Claude Opus 5.5

Critic: GPT 6.3 Astra, RESULT clean, 0 blocking, 7 non-blocking. Choice A confirmed.

1. Guard placement and scope: accepted; the diff is exactly that (4 lines per add-on, comment says the shutdown reset applies the change), nothing else touched.
2. Live test expectations: accepted; the harness is labelled supporting evidence only, and lint plus `black --check` were run on base and head.
3. Pass conditions for cases 7 and 8: accepted. scripts/arm.sh now shows the named disposable's tags right after start, after the switch and after shutdown; case 8 shows the tags after the switch (before the restart), after `systemctl restart qubesd`, and after shutdown.
4. Cancellation default-state check: accepted; case 5 prints `qvm-prefs` listing of `active_template`, whose `D` marker shows the default, and `gui-events-max-delay`.
5. Maintainer evidence: accepted; the reply links nothing new, it answers in ben's thread, and opening the PRs is asked, not assumed.
6. Reply wording: accepted, conditional on the live result.
7. Reply decision: accepted; the reply asks "Should I open the two add-on PRs and close this one?" and ends with the parenthesized disclosure.

Diff size unchanged (4 insertions per add-on).
