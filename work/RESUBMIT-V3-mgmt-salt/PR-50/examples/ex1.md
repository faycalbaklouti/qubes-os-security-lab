Adjust for Salt 3008.0

Salt 3008 doesn't print string values in pillar.items output, but
masks them with stars. Add unmask=True argument to get the actual
values. Do that only on new salt, because old doesn't have this
parameter yet and the command would fail.

See https://github.com/saltstack/salt/pull/68907
