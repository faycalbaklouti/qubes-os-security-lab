1. This reports which earlier Qubes OS 4.3.2 audit findings held up on physical hardware running Xen 4.19.6. The main finding was that a qube could keep recording after the user detached its microphone. The report also distinguishes findings confirmed on hardware from those supported only by source tests.

2. On the tested stock audio daemon, a qube previously granted microphone access could continue receiving audio after Qubes showed the microphone as detached. Users of the community Devuan firewall template could also lose firewall protection if the daemon stopped. The suspected boot-time race did not reproduce.

3. The report documents 15 checks and links their supporting evidence. Both microphone patches stopped post-detach audio delivery in the tests. The Devuan fixes also restored firewall protection with the daemon stopped and added the missing `nodev` mount option.

4. Earlier tests ran in environments that could not establish how the software behaved with physical devices, a real display or Xen networking. Repeating them on hardware exposed gaps in the earlier conclusions and ruled out some suspected failures.

5. I'd ask whether the opening claim that all three caveats were closed is justified. Trace 65 used a resolvable hostname, so it doesn't establish whether allowed traffic still passes when resolution fails. I'd also check what supports attributing the original unprinted IPv6 frame to the upstream qube, and whether “0 security defects” should read “no security defects found.”

6. I would have skimmed these sentences:

   - “Two bare-metal checks refined the earlier Devuan 6 community template container results.”
   - “That day's final run (Traces 63 to 65) closed the three caveats left by Traces 60 to 62.”
   - “The traces list installed versions only.”
   - “Each run removed its temporary qubes, leaving `dom0`, `fedora-44-xfce` and `default-dvm`.”
   - “Trace 64 had two internal directory labels shortened and Trace 65 had boot-loader spinner backspaces removed; the original and published SHA-256 sums are in the trace index.”
   - “The classifications stand: `qubes-core-wg` and the Devuan template are third-party community projects, and the Mirage firewall is an opt-in unikernel.”

7. There is no “Testing and verification” fold in the rendered page. I'd open Trace 57 to check the microphone result and Traces 61 and 65 to understand the remaining Mirage limitation. The results table already gives me enough information to choose which evidence to inspect.
