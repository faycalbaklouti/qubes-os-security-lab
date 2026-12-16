Title: Wait for GUI session on the server side

For VMs started before user logs in, notification server is not running
at the VM session startup time yet. Instead of failing to start, wait
for the session to become available.

Second attempt.
