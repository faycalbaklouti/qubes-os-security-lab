import inspect, pathlib
import qrexec, qrexec.policy.parser as p, qrexec.policy.utils as u
print('qrexec module', qrexec.__file__)
print('POLICYPATH', getattr(p, 'POLICYPATH', None), 'RUNTIME', getattr(p, 'RUNTIME_POLICY_PATH', None))
print('FilePolicy.__init__', inspect.signature(p.FilePolicy.__init__))
print('Request.__init__', inspect.signature(p.Request.__init__))
print('PolicyCache.__init__', inspect.signature(u.PolicyCache.__init__))
src = inspect.getsource(u.PolicyCache.__init__); print(src[:700])
import qrexec.tools.qrexec_policy_daemon as d
s = inspect.getsource(d)
i = s.find('PolicyCache('); print('daemon:', s[max(0,i-300):i+200])
print([n for n in dir(p) if 'Resolution' in n])
print(inspect.getsource(p.AskResolution.__init__)[:900])
