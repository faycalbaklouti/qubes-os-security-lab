GPU module initializes asynchronously and may not be available yet at
the usual qubes-gui-agent startup time. If Xorg starts before
/dev/dri/renderD128 is created, it will fail to open it, and (depending
on the driver) may even crash Xorg (for example both modesetting and
nvidia drivers do expect render node to exist if actual GPU is
detected).
Avoid the issue by waiting for the render node to appear before starting
the qubes-gui-agent service. Do it only if software-rendering is
disabled and some GPU is present. And also set a (short) timeout to not
hang GUI startup in case of driver issues.
