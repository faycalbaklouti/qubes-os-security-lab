Both shell scripts now check only that the option file exists and let `cat` read it. If `cat` can't read an existing file, it prints the file name and reason. The script stops before loading that key. The service fails and restarts every 5 seconds until the file is fixed. `split-ssh add` and `reload` exit with an error.

I left SELinux labelling unchanged. The start script in `/usr/lib/split-ssh/` gets `lib_t`. Systemd runs it as `init_t`, which can't read files in `~/.ssh`. That's why the old `-r` test failed on Fedora. Should the script move to `/usr/libexec/split-ssh/`, where Fedora's policy lets systemd start it in a domain that can read `~/.ssh`? Or should the policy get a file context for the current path? I'd make either change in a follow-up PR.

Written with AI assistance (code change and facts by Claude Opus 5.5, the change reviewed by GPT 6.3 Astra, reply drafted by Claude Fable 5.1, shortened by GPT 6.3 Astra).
