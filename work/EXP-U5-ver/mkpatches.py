import subprocess, sys, os
L='/srv/qubes-lab/runs/completion-20261212/EXP-U5-ver'
def sh(c, cwd):
    print('$',c); subprocess.run(c, shell=True, cwd=cwd, check=True)
env='GIT_AUTHOR_NAME=faycalbaklouti GIT_AUTHOR_EMAIL=133955468+faycalbaklouti@users.noreply.github.com GIT_COMMITTER_NAME=faycalbaklouti GIT_COMMITTER_EMAIL=133955468+faycalbaklouti@users.noreply.github.com GIT_AUTHOR_DATE=2026-12-12T17:30:00Z GIT_COMMITTER_DATE=2026-12-12T17:30:00Z'
CA=f'{L}/src/qubes-core-admin'; CL=f'{L}/src/qubes-core-admin-client'
def edit(path, old, new):
    s=open(path).read(); assert s.count(old)==1, (path, old); open(path,'w').write(s.replace(old,new))
CA_TEST='''
    def test_276_events_skip_features_request(self):
        send_event = unittest.mock.Mock(spec=[])
        dispatcher = qubes.api.admin.QubesMgmtEventsDispatcher([], send_event)
        dispatcher.vm_handler(
            self.vm, "features-request", untrusted_features={"x": "1"}
        )
        dispatcher.vm_handler(self.vm, "test-event", arg1="abc")
        self.assertEqual(
            send_event.mock_calls,
            [unittest.mock.call(self.vm, "test-event", arg1="abc")],
        )
'''
CL_TEST='''
    def test_011_listen_for_events_oversized_field(self):
        loop = asyncio.new_event_loop()
        asyncio.set_event_loop(loop)
        stream = asyncio.StreamReader()
        cleanup_func = unittest.mock.Mock()
        self.dispatcher._get_events_reader = \\
            lambda vm=None: self.mock_get_events_reader(stream, cleanup_func,
                None, vm)
        stream.feed_data(
            b'1\\0some-vm\\0some-event\\0arg1\\0' + b'x' * 70000 + b'\\0\\0')
        stream.feed_eof()
        # must not raise asyncio.LimitOverrunError
        loop.run_until_complete(self.dispatcher.listen_for_events(
            reconnect=False))
        cleanup_func.assert_called_once_with()
'''
CA_MSG='''api/admin: do not send features-request on admin.Events

The features-request event carries untrusted_features, built from what
the qube wrote under /features-request/ in its QubesDB. Only extensions
inside qubesd use it. admin.Events forwarded it as one field, and 24
values of 3000 bytes are already more than the 64 KiB that qubesadmin's
EventsDispatcher accepts per field. The resulting LimitOverrunError
ends qvm-start-daemon and leaves the qui widgets on an error dialog,
so any qube can break the dom0 desktop tools with one qrexec call.

Treat it as an internal event, like domain-is-fully-usable.

Co-authored-by: sisyphus-dev-ai <sisyphus-dev-ai@users.noreply.github.com>
'''
CL_MSG='''events: reconnect when an event field is too long

StreamReader.readuntil() raises LimitOverrunError for a field longer
than the 64 KiB stream limit. listen_for_events() caught only OSError
and QubesDaemonCommunicationError, so this ended the listener for good:
qvm-start-daemon exited and the qui widgets stopped on an error dialog.

Handle it like a broken connection: drop the connection and reconnect.
The connection-established event lets handlers catch up.

Co-authored-by: sisyphus-dev-ai <sisyphus-dev-ai@users.noreply.github.com>
'''
open(f'{L}/ca.msg','w').write(CA_MSG); open(f'{L}/cl.msg','w').write(CL_MSG)
for repo, base, br in [(CA,'v4.3.53','u5v-r43'),(CA,'origin/main','u5v-main'),(CL,'v4.3.36','u5v-r43'),(CL,'origin/main','u5v-main')]:
    sh(f'git checkout -q -B {br} {base}', repo)
    if repo==CA:
        edit(f'{repo}/qubes/api/admin.py','        if event in ("domain-is-fully-usable",):\n','        if event in ("domain-is-fully-usable", "features-request"):\n')
        t=f'{repo}/qubes/tests/api_admin.py'; s=open(t).read()
        anchor='    def test_271_events_add_vm(self):'
        assert s.count(anchor)==1
        open(t,'w').write(s.replace(anchor, CA_TEST.lstrip('\n')+'\n'+anchor))
        sh(f'{env} git commit -q -a -F {L}/ca.msg', repo)
    else:
        edit(f'{repo}/qubesadmin/events/__init__.py','            except (OSError, qubesadmin.exc.QubesDaemonCommunicationError):\n','            except (OSError, asyncio.LimitOverrunError,\n                    qubesadmin.exc.QubesDaemonCommunicationError):\n')
        t=f'{repo}/qubesadmin/tests/events.py'; s=open(t).read()
        anchor='    def test_020_'
        assert s.count(anchor)==1, anchor
        # insert before test_020 or after test_011? insert before the anchor
        open(t,'w').write(s.replace(anchor, CL_TEST.lstrip('\n')+'\n'+anchor))
        sh(f'{env} git commit -q -a -F {L}/cl.msg', repo)
    os.makedirs(f'{L}/patches',exist_ok=True)
    name=('qubes-core-admin' if repo==CA else 'qubes-core-admin-client')+'-'+br+'.patch'
    sh(f'git format-patch -1 --stdout > {L}/patches/{name}', repo)
