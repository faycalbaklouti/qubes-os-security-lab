
import subprocess, inspect
print(open('/proc/sys/kernel/random/boot_id').read().strip())
import qrexec.policy.parser as p
print('parser file', p.__file__)
print('FilePolicy', inspect.signature(p.FilePolicy.__init__))
print('Request', inspect.signature(p.Request.__init__))
print('evaluate', inspect.signature(p.AbstractPolicy.evaluate))
import qrexec.utils as u
print('utils has', [n for n in dir(u) if 'system' in n.lower()])
src = inspect.getsource(p.AbstractPolicy.evaluate)
print(src[:1500])
print(subprocess.run("grep -n -E 'StartApp|VMShell|Filecopy' /etc/qubes/policy.d/90-default.policy; qvm-pool; ls /tmp/.X11-unix; who; xdotool version 2>&1 | head -1", shell=True, capture_output=True, text=True).stdout)
