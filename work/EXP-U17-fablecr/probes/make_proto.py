
import pathlib, sys
src = pathlib.Path(sys.argv[1])
text = src.read_text()

old_init = '''        self.overrides = overrides
        super().__init__(policy_path=policy_path)
'''
new_init = '''        self.overrides = overrides
        #: >0 while loading an override or anything included from one
        self._override_depth = 0
        super().__init__(policy_path=policy_path)
'''
assert text.count(old_init) == 1
text = text.replace(old_init, new_init)

old_check = '''        if filepath not in self.overrides:
            return
        assert self.policy_path is not None
'''
new_check = '''        if not self._override_depth:
            return
        assert self.policy_path is not None
'''
assert text.count(old_check) == 1
text = text.replace(old_check, new_check)

old_rule = '''    def handle_rule(self, rule, *, filepath, lineno):
        pass


class ToposortMixIn:'''
new_rule = '''    def _load(self, loader, *args):
        filepath = args[-1]
        nested = bool(self._override_depth) or filepath in self.overrides
        self._override_depth += nested
        try:
            return loader(*args)
        finally:
            self._override_depth -= nested

    def load_policy_file(self, file, filepath):
        return self._load(super().load_policy_file, file, filepath)

    def load_policy_file_service(self, service, argument, file, filepath):
        return self._load(
            super().load_policy_file_service, service, argument, file, filepath
        )

    def handle_rule(self, rule, *, filepath, lineno):
        pass


class ToposortMixIn:'''
assert text.count(old_rule) == 1
text = text.replace(old_rule, new_rule)
src.write_text(text)
print("prototype written:", src)
