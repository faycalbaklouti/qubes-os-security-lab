#!/usr/bin/python3
"""Apply the EXP-U14-ver fix commits (one commit per problem) on a checkout.

usage: mkfix.py <repo-dir> <dlm|qm>
Each edit must match exactly once; otherwise the script stops.
"""
import subprocess
import sys

repo, which = sys.argv[1], sys.argv[2]
AUTHOR = "faycalbaklouti <133955468+faycalbaklouti@users.noreply.github.com>"


def edit(path, old, new, count=1):
    full = f"{repo}/{path}"
    with open(full, encoding="utf-8") as fh:
        text = fh.read()
    if text.count(old) != count:
        raise SystemExit(f"{path}: expected {count} match(es), found {text.count(old)} for:\n{old}")
    with open(full, "w", encoding="utf-8") as fh:
        fh.write(text.replace(old, new))


def commit(subject, body):
    env = {
        "GIT_AUTHOR_NAME": "faycalbaklouti",
        "GIT_AUTHOR_EMAIL": "133955468+faycalbaklouti@users.noreply.github.com",
        "GIT_COMMITTER_NAME": "faycalbaklouti",
        "GIT_COMMITTER_EMAIL": "133955468+faycalbaklouti@users.noreply.github.com",
        "PATH": "/usr/bin:/bin",
        "HOME": "/tmp",
    }
    subprocess.run(["git", "-C", repo, "commit", "-q", "--no-gpg-sign", "-a", "-m", subject + "\n\n" + body],
                   check=True, env=env)
    print("committed:", subject)


DA = "qubes_config/global_config/device_attachments.py"
DW = "qubes_config/global_config/device_widgets.py"
QW = "qui/devices/device_widget.py"
BH = "qubes_config/global_config/basics_handler.py"
UH = "qubes_config/global_config/updates_handler.py"
GC = "qubes_config/global_config/global_config.py"
ST = "qubesmanager/settings.py"

if which == "dlm":
    # --- 1: rule grouping -------------------------------------------------
    edit(DA, '''        """Unique identifier of a device_assignment, consists of a device id,
        port id and options."""
        return (
            device_assignment.device_id,
            device_assignment.port_id,
            str(device_assignment.options),
        )
''', '''        """Identifier of the rule a device_assignment belongs to; assignments
        that differ only in the frontend qube are shown as one rule."""
        return (
            str(device_assignment.backend_domain),
            device_assignment.device_id,
            device_assignment.port_id,
            device_assignment.mode,
            str(device_assignment.options),
        )
''')
    edit(DA, "        assignments: dict[tuple[str, str, str], list[DeviceAssignment]] = {}\n",
         "        assignments: dict[tuple, list[DeviceAssignment]] = {}\n")
    commit("global config: don't merge device rules of different modes or backends",
           "Device Assignments groups the assignments of one device into one row,\n"
           "keyed by device id, port id and options only. An auto-attach and an\n"
           "ask-to-attach assignment of the same device ended up in one row that\n"
           "shows the mode of the first one, and saving an edit of that row wrote\n"
           "that mode to every qube in it. The same happened to devices with the\n"
           "same port and device id in two backend qubes.\n\n"
           "Add the backend qube and the mode to the key.")

    # --- 2: read-only option ----------------------------------------------
    edit(DA, '''    @classmethod
    def new_from_existing(cls, assignments: List[DeviceAssignment]):
''', '''    @staticmethod
    def _option_set(assignment: DeviceAssignment, option: str) -> bool:
        """Is a boolean option on? This tool stores "True", qvm-device stores
        values such as "yes"."""
        return assignment.options.get(option, "").lower() in ("true", "yes", "1", "on")

    @classmethod
    def new_from_existing(cls, assignments: List[DeviceAssignment]):
''')
    edit(DA, '''        aw.no_strict_reset = (
            aw.assignments[0].options.get("no-strict-reset", "") == "True"
        )
        aw.permissive = aw.assignments[0].options.get("permissive", "") == "True"
        aw.read_only = aw.assignments[0].options.get("read-only", "") == "True"
''', '''        aw.no_strict_reset = cls._option_set(aw.assignments[0], "no-strict-reset")
        aw.permissive = cls._option_set(aw.assignments[0], "permissive")
        aw.read_only = cls._option_set(aw.assignments[0], "read-only")
''')
    edit(DA, '''            if "no-strict-reset" in options:
                del options["no-strict-reset"]
            if "permissive" in options:
                del options["permissive"]
''', '''            for option in ("no-strict-reset", "permissive", "read-only"):
                options.pop(option, None)
''')
    commit("global config: let the read-only option of a device rule be turned off",
           "Saving a rule copied the old options and removed only no-strict-reset\n"
           "and permissive before setting the ticked ones again, so read-only stayed\n"
           "set after it was unticked.\n\n"
           "Removing it needs the dialog to read the option correctly first: only\n"
           "the value \"True\" counted as set, while qvm-device --ro stores \"yes\".\n"
           "Such a rule was shown with read-only unticked, and dropping the option\n"
           "on save would have made the device writable. Accept the values qubesd\n"
           "accepts (true, yes, 1, on) for all three options.")

    # --- 3: devices sharing a device id -------------------------------------
    edit(DW, '''                    dw = dev_row_class.new_from_device_info(dev)
                    dev_list[dw.device_id] = (dw.long_name, dw)
''', '''                    dw = dev_row_class.new_from_device_info(dev)
                    if dw.device_id in dev_list:
                        # identical devices on different ports share a device
                        # id; list the earlier one under an id with its port
                        earlier = dev_list.pop(dw.device_id)
                        dev_list[f"{earlier[1].port_id}:{dw.device_id}"] = earlier
                    dev_list[dw.device_id] = (dw.long_name, dw)
''')
    commit("global config: list every device when two share a device id",
           "The device drop-down of the assignment dialogs is keyed by device id.\n"
           "Two identical devices on different ports (or same-numbered block devices\n"
           "of two qubes) have the same device id, so only the last one was listed.\n"
           "A rule for the other one could not be edited either: the dialog had no\n"
           "device selected and OK failed with an AttributeError.\n\n"
           "Keep the device id as the key of the last such device and add the port\n"
           "to the key of the earlier ones.")

    # --- 4: double click on a row that cannot be edited -----------------------
    edit(DW, '''        current_row = self.rule_list.get_selected_row()
        self.edit_dialog.run_for_existing(current_row)
''', '''        current_row = self.rule_list.get_selected_row()
        if not current_row.valid:
            return
        self.edit_dialog.run_for_existing(current_row)
''')
    commit("global config: don't open the edit dialog for rules that can't be edited",
           "The Edit button is disabled for such a rule (for example one that\n"
           "assigns a device to dom0), but activating the row opened the dialog\n"
           "anyway.")

    # --- 5: remove before save ------------------------------------------------
    edit(DW, '''        # new and existing
        for row in self.rule_list.get_children():
            row.save()

        # removed
        for row in self.removed_rows:
            row.remove_self()

''', '''        # removed first, so a rule can be replaced by a new one for the same
        # device and qube in one go
        for row in self.removed_rows:
            row.remove_self()

        # new and existing
        for row in self.rule_list.get_children():
            row.save()

''')
    commit("global config: remove deleted device rules before saving the others",
           "Removing a rule and adding a new one for the same device and qube\n"
           "failed on save with \"already assigned\", because the new rule was\n"
           "saved while the old assignment still existed.")

    # --- 6: qui-devices, refused removal --------------------------------------
    edit(QW, '''        self.dispatcher.add_handler("domain-pre-delete", self.remove_domain_item)
''', '''        self.dispatcher.add_handler("domain-delete", self.remove_domain_item)
''')
    commit("devices widget: forget a qube when it is removed, not when removal is tried",
           "qubesd sends domain-pre-delete before it checks whether the qube may\n"
           "be removed. When the removal was refused (the qube is still used as a\n"
           "default_dispvm, say), the widget had already dropped a disposable\n"
           "template from the \"attach to new disposable\" list. Listen for\n"
           "domain-delete instead; the handler only needs the name.")

    # --- 7: qui-devices, internal feature --------------------------------------
    edit(QW, '''        if bool(value) == bool(oldvalue):
            return
        wrapped_vm = backend.VM(vm)
        if not value:
            self.vms.discard(wrapped_vm)
''', '''        wrapped_vm = backend.VM(vm)
        if value:
            self.vms.discard(wrapped_vm)
''')
    commit("devices widget: hide internal qubes, show them again when the mark is cleared",
           "The check was inverted: setting the internal feature added the qube\n"
           "to the attach targets and clearing it with an empty value removed it.\n"
           "Removing the feature did nothing at all, because domain-feature-delete\n"
           "carries neither value nor oldvalue and the handler returned early when\n"
           "both looked the same.")

    # --- 8: qmemman.conf with a key missing -------------------------------------
    edit(BH, '''            for key in result:
                str_value = self.qmemman_config.get("global", key)
''', '''            for key in result:
                if not self.qmemman_config.has_option("global", key):
                    continue
                str_value = self.qmemman_config.get("global", key)
''')
    edit(BH, '''            for line in lines_to_add:
                config_lines.append(line)
''', '''            for line in lines_to_add.values():
                config_lines.append(line)
''')
    commit("global config: accept a qmemman.conf without vm-min-mem or dom0-mem-boost",
           "qmemman uses its default when one of these keys is missing or commented\n"
           "out in the [global] section, but Global Config failed to start with\n"
           "NoOptionError. Use the default too.\n\n"
           "Saving then has to add the missing key. That code appended the key\n"
           "name instead of the \"key = value\" line, which left a file that\n"
           "neither tool can parse.")

    # --- 9: values shown after Apply ----------------------------------------------
    edit(BH, '''        self.mem_helper.save_values(values)
''', '''        self.mem_helper.save_values(values)
        self.initial_values = values
''')
    edit(UH, '''            self.qapp.updatevm = self.dom0_updatevm_model.get_selected()
''', '''            self.qapp.updatevm = self.dom0_updatevm_model.get_selected()
            self.dom0_updatevm_model.update_initial()
''')
    commit("global config: keep saved memory and dom0 update qube values after Apply",
           "The page is reset to its initial values after a save. These two\n"
           "settings didn't record the saved value as the new initial one, so\n"
           "Apply saved the change and then showed the old value again. A later\n"
           "Apply of the other memory field wrote that old value back.")

    # --- 10: update proxy exceptions without Whonix ---------------------------------
    edit(UH, '''        if [rule.raw_rule for rule in self.current_exception_rules] != self.rules[:-2]:
            return True
''', '''        initial_exceptions = [
            rule for rule in self.rules if not self._rule_filter(rule)
        ]
        current_exceptions = [rule.raw_rule for rule in self.current_exception_rules]
        if current_exceptions != initial_exceptions:
            return True
''')
    commit("global config: don't report update proxy exceptions as unsaved without Whonix",
           "is_changed() dropped the last two rules of the policy file as the\n"
           "default ones. Without Whonix there is only one default rule, so the\n"
           "last exception was dropped as well and the page always claimed unsaved\n"
           "changes. Leave out the default rules the way the exception list does.")

    # --- 11: OK after a failed save ---------------------------------------------------
    edit(GC, '''    def _apply(self, _widget=None):
        page = self.get_current_page()
        if page:
            self.save_page(page)
''', '''    def _apply(self, _widget=None) -> bool:
        page = self.get_current_page()
        if page:
            return self.save_page(page)
        return True
''')
    edit(GC, '''    def _ok(self, widget):
        self._apply(widget)
        self._quit(widget)
''', '''    def _ok(self, widget):
        if self._apply(widget):
            self._quit(widget)
''')
    commit("global config: stay open when \"Apply Changes and Close\" fails to save",
           "The error was shown and then the window closed, dropping the changes\n"
           "that could not be saved.")

elif which == "qm":
    # --- 1: PCI strict reset ----------------------------------------------------
    edit(ST, '''            if assignment.options.get("no-strict-reset", False):
                self.current_strict_reset_list.append(
                    assignment.port_id.replace("_", ":")
                )
''', '''            # the values qubesd takes as "on"
            value = str(assignment.options.get("no-strict-reset", "")).lower()
            if value in ("1", "yes", "true", "on"):
                self.current_strict_reset_list.append(assignment.port_id)
''')
    edit(ST, '''                    current_assignment.options["no-strict-reset"] = (
                        dev.port_id in self.new_strict_reset_list
                    )

                    self.vm.devices["pci"].assign(current_assignment)
''', '''                    if dev.port_id in self.new_strict_reset_list:
                        current_assignment.options["no-strict-reset"] = True
                    else:
                        current_assignment.options.pop("no-strict-reset", None)

                    self.vm.devices["pci"].assign(current_assignment)
''')
    edit(ST, '''            for ass in self.vm.devices["pci"].get_assigned_devices(required_only=True):
                if ass.device not in new_devs:
                    self.vm.devices["pci"].unassign(ass)

''', '''            for ass in self.vm.devices["pci"].get_assigned_devices(required_only=True):
                if ass.device not in new_devs:
                    self.vm.devices["pci"].unassign(ass)

            self.current_strict_reset_list = self.new_strict_reset_list.copy()

''')
    commit("settings: show and clear the no-strict-reset option of PCI devices",
           "The list of devices with no-strict-reset was kept with \":\" in the\n"
           "port id (00:1f.3) and compared with port ids that use \"_\" (00_1f.3).\n"
           "The \"Configure strict reset\" dialog therefore showed no device as\n"
           "selected, and unselecting a device changed nothing, so the option\n"
           "could not be turned off again in Qube Settings.\n\n"
           "Keep the port id as it is, remove the option instead of storing\n"
           "\"False\" (qubesd before 4.3.54 treats any value as set), read the\n"
           "stored value the way qubesd does, and remember the applied state so\n"
           "a second Apply compares against it.")

    # --- 2: search boxes -----------------------------------------------------------
    edit(ST, '''                if not re.search(
                    word,
''', '''                if not re.search(
                    re.escape(word),
''', count=4)
    commit("settings: search for the typed text, not for a regular expression",
           "The device and application search boxes passed each typed word to\n"
           "re.search(). A word such as \"[\" or \"(ICH9\" is not a valid pattern and\n"
           "raised an error dialog on every keystroke.")

    # --- 3: prohibit-start ---------------------------------------------------------
    edit(ST, '''            if bool(rationale) and self.prohibit_start_checkbox.isChecked():
                self.vm.features["prohibit-start"] = rationale
            else:
                del self.vm.features["prohibit-start"]
''', '''            if bool(rationale) and self.prohibit_start_checkbox.isChecked():
                self.vm.features["prohibit-start"] = rationale
            elif "prohibit-start" in self.vm.features:
                del self.vm.features["prohibit-start"]
''')
    commit("settings: don't remove a prohibit-start feature that isn't set",
           "With \"Prohibit start\" ticked and an empty rationale on a qube that\n"
           "has no prohibit-start feature, saving tried to remove the feature. The\n"
           "error stopped the save, so later settings in the same dialog were lost.")
