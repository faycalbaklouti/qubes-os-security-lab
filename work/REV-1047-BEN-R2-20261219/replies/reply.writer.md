Done. The first successful read is now kept on the AdminVM object like `start_time` is, so the file is read once per qubesd; dom0's mode only changes with a reboot, which restarts qubesd. A failed read isn't kept and the next access tries again.

Written with AI assistance (cache and tests written by Claude Opus 5.5 and reviewed by GPT 6.3 Astra; reply written by Claude Opus 5.5 and cut by GPT 6.3 Astra).
