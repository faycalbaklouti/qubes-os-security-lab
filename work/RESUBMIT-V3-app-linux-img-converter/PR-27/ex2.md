Title: qvm_convert_img_nautilus.py: Execute external commands asynchronously

Using GLib.spawn_async instead of subprocess.call or subprocess.Popen

This prevents Nautilus from getting stuck while executing external commands. And no zombies.

Related: https://github.com/QubesOS/qubes-core-agent-linux/pull/398
