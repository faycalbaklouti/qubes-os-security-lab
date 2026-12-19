AdminVM now caches the first successful read per qubesd process and retries failed reads on the next access. dom0's mode can change only on reboot, which restarts qubesd.

Written with AI assistance (cache and tests written by Claude Opus 5.5 and reviewed by GPT 6.3 Astra; reply drafted by Claude Fable 5.1 and edited by GPT 6.3 Astra).
