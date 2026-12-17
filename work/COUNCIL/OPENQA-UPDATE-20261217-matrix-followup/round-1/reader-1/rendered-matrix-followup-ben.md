On 4.3.2 (bare metal), a preload dropped while its net qube was starting kept running on 4.3.55 after qubesd removed it, and its volumes stayed. The cleanup() fix killed and removed it after startup in both runs. TC_21, TC_10 and TC_04 showed no new failures.

Written with AI assistance (tests and text by Claude Opus 5.5).
