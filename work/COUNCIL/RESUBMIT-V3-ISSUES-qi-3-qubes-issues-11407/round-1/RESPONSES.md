# Responses: RESUBMIT-V3-ISSUES-qi-3-qubes-issues-11407, round 1 (prose)

Author: anthropic/claude-opus-5-5. Critic: openai/gpt-6.3-astra (cut pass and reader test). Result: clean, 0 open reader points.
Written 16 Dec 2026 after the pre-judge hold, from the round's cut list and a diff of this round's cut text against the queued body.

## Cuts (9 applied by the tool)

1. REPLACE "I showed this under KVM with an emulated PCI SD card reader, and again with a second disk." - accepted.
2. REPLACE "I wrote to an attached card from a qube in a separate run, but I didn't boot a card written that way." WITH "Separately, I wrote to an attached card from a qube but didn't boot from it." - accepted with one change: the opener "Separately," became "In another run,". Reason: description skill D0 W6 lists "Separately" among the connectives to avoid, `style-check` flagged it, and the sentence before already ends "and separately with a second disk", so "Separately," would also read as a repeat. "In another run," keeps the cut's meaning (a different run from the one that booted the card) and its length. No fact changed.
3. REPLACE "A default install attaches neither device to a qube. ..." - accepted.
4. REPLACE "With a second disk instead of the card, step 3 isn't needed." - accepted.
5. REPLACE the LVM devices-file sentence - accepted.
6. REPLACE "Workaround for hostonly images. ..." - accepted.
7. REPLACE "After these commands, every image had the devices file. ..." - accepted.
8. REPLACE the Anti Evil Maid sentences - accepted; the inference keeps its marker ("Its source suggests"), per D0 W4.
9. REPLACE "The marker program printed the `U32-...` lines." - accepted.

## Reader

The reader restated the lead (a compromised qube can make dom0 boot from an SD card or second disk it was given, with the device's code running as PID 1 after the user unlocks the system disk) with no open point. Nothing to answer.

## Changes after this round, not from the council

- The two links to the SD card proof page moved from tracker commit ad32ccce to 91922fe7. The pipeline's models step did this when it added the per-step model list to the proof page; path and content are otherwise the same. No prose changed.

## Outcome

The queued body is this round's cut text with the one opener change in point 2 and the permalink update. It is queued unchanged from the held item.
