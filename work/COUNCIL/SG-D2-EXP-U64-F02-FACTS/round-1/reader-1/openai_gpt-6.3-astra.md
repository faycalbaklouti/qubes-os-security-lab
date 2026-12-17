1. SeaBIOS can boot a payload from coreboot's CBFS without measuring it into the TPM. The report shows that the payload ran before the OS in QEMU without changing any of the 24 SHA-256 PCRs.

2. Someone who can modify firmware outside a protected bootblock can run code that escapes measured boot. This affects systems using coreboot with SeaBIOS, TPM measured boot enabled and CBFS verification disabled. Users relying on PCRs for remote attestation or sealed secrets may not detect the change.

3. There's no patch. The author proposes that `cbfs_run_payload()` measure the payload and log an event before transferring control to it.

4. SeaBIOS already measures other boot paths before executing their code. The proposed change would give CBFS payloads the same treatment.

5. Which PCR and event type should SeaBIOS use? I'd also ask whether the stated flash protection assumptions hold on a real board. The report explicitly says those weren't tested. The phrase “both images” after the table is ambiguous because the table introduces a third image as a control.

6. I'd have skimmed these sentences:

   > I can't send a patch: the report comes from an audit that AI models run, and I contribute under a pseudonym, so I can't give a real-name Signed-off-by.

   > I built coreboot main b141b70b for the QEMU q35 board with TPM 2.0 measured boot and SeaBIOS master 28aa4634 (still the head today) as the payload, and booted it in QEMU 8.2.2 with KVM and swtpm 0.7.3, with fresh TPM state per boot.

   > Written with AI assistance: Gemini 4 Neon found the problem, Claude Opus 5.5 reproduced it in QEMU, Claude Fable 5.1 wrote this report, GPT 6.3 Astra reviewed the text, and no person re-ran the steps by hand.

7. There's no collapsed “Testing and verification” section in this rendering. The inline table and control are enough to understand the reported result. I'd open the linked proof before reviewing a fix.
