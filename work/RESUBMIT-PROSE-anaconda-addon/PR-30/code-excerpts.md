# Code excerpts for the PR 30 body (exact lines, with line numbers)

qubes-anaconda-addon at main d19b7de1a14db30e59918a16077499faa7c2bb16; qubes-mgmt-salt-dom0-virtual-machines at main e0836d5424d984fa4e3ba69509889efd44bb7dfe. The PR's diff is in the pr-30-current.patch context file.

## org_qubes_os_initial_setup/gui/spokes/qubes_os.py lines 66-93: QubesChoiceBase: set_selected, set_sensitive, get_selected (a greyed-out box reads as unticked), dependency handling

https://github.com/QubesOS/qubes-anaconda-addon/blob/d19b7de1a14db30e59918a16077499faa7c2bb16/org_qubes_os_initial_setup/gui/spokes/qubes_os.py#L66-L93

```
   66  
   67      def connect(self, *args):
   68          raise NotImplementedError
   69  
   70      def set_selected(self, value):
   71          self.widget.set_active(value)
   72          if self.selected is not None:
   73              self.selected = value
   74  
   75      def set_sensitive(self, sensitive):
   76          if self._can_be_sensitive:
   77              self.widget.set_sensitive(sensitive)
   78  
   79      def get_selected(self):
   80          return (
   81              self.selected
   82              if self.selected is not None
   83              else self.widget.get_sensitive() and self.widget.get_active()
   84          )
   85  
   86      def are_dependencies_selected(self):
   87          dependencies_status = [
   88              dependency.get_selected() for dependency in self.dependencies
   89          ]
   90          return all(dependencies_status)
   91  
   92      def friend_on_toggled(self, *args):
   93          self.set_sensitive(self.are_dependencies_selected())
```

## org_qubes_os_initial_setup/gui/spokes/qubes_os.py lines 100-119: QubesButtonChoice: selected stays None; dependencies re-grey the box on toggled and notify::sensitive

https://github.com/QubesOS/qubes-anaconda-addon/blob/d19b7de1a14db30e59918a16077499faa7c2bb16/org_qubes_os_initial_setup/gui/spokes/qubes_os.py#L100-L119

```
  100      def __init__(self, location, label, dependencies=None, indent=False):
  101          super().__init__(
  102              widget=Gtk.CheckButton(label=label),
  103              location=location,
  104              indent=indent,
  105              dependencies=dependencies,
  106          )
  107          self.label = label
  108          self.selected = None
  109  
  110          for dependency in self.dependencies:
  111              dependency.connect(self.friend_on_toggled)
  112              # trigger it now
  113              self.friend_on_toggled(dependency)
  114  
  115          choices_instances.append(self)
  116  
  117      def connect(self, *args):
  118          self.widget.connect("toggled", *args)
  119          self.widget.connect("notify::sensitive", *args)
```

## org_qubes_os_initial_setup/gui/spokes/qubes_os.py lines 513-547: the sys-usb box (disabled when running from a USB disk) and the mouse and keyboard boxes that depend on it

https://github.com/QubesOS/qubes-anaconda-addon/blob/d19b7de1a14db30e59918a16077499faa7c2bb16/org_qubes_os_initial_setup/gui/spokes/qubes_os.py#L513-L547

```
  513  
  514          if self.qubes_data.usbvm_available:
  515              self.choice_usb = QubesButtonChoice(
  516                  location=self.mainBox,
  517                  label=_(
  518                      "Use a qube to hold all USB controllers (create a new qube called sys-usb by default)"
  519                  ),
  520                  dependencies=[self.choice_default_template],
  521              )
  522          else:
  523              self.choice_usb = QubesDisabledButtonChoice(
  524                  location=self.mainBox,
  525                  label=_("USB qube configuration disabled - you are using USB disk"),
  526              )
  527  
  528          self.choice_usb_with_netvm = QubesButtonChoice(
  529              location=self.mainBox,
  530              label=_("Use sys-net qube for both networking and USB devices"),
  531              dependencies=[self.choice_usb],
  532              indent=True,
  533          )
  534          self.choice_allow_usb_mouse = QubesButtonChoice(
  535              location=self.mainBox,
  536              label=_("Automatically accept USB mice (discouraged)"),
  537              dependencies=[self.choice_usb],
  538              indent=True,
  539          )
  540          self.choice_allow_usb_keyboard = QubesButtonChoice(
  541              location=self.mainBox,
  542              label=_(
  543                  "Automatically accept USB keyboard (discouraged if non-USB keyboard is available)"
  544              ),
  545              dependencies=[self.choice_usb],
  546              indent=True,
  547          )
```

## org_qubes_os_initial_setup/gui/spokes/qubes_os.py lines 692-708: refresh(): the boxes are set from the setup service each time the screen opens

https://github.com/QubesOS/qubes-anaconda-addon/blob/d19b7de1a14db30e59918a16077499faa7c2bb16/org_qubes_os_initial_setup/gui/spokes/qubes_os.py#L692-L708

```
  692          self.choice_usb.set_selected(self.qubes_data.usbvm)
  693          self.choice_usb_with_netvm.set_selected(self.qubes_data.usbvm_with_netvm)
  694          self.choice_allow_usb_mouse.set_selected(self.qubes_data.allow_usb_mouse)
  695          self.choice_allow_usb_keyboard.set_selected(self.qubes_data.allow_usb_keyboard)
  696          if self.qubes_data.usb_keyboards_detected:
  697              self.usb_keyboards_list.label_widget.set_markup(
  698                  _(
  699                      "<b>INFO:</b> the following USB keyboards will be connected to sys-usb:\n{}\n"
  700                      "<b>If you disable the option above, they will not function in Qubes.</b>"
  701                  ).format(
  702                      "\n".join(
  703                          "- {}".format(k) for k in self.qubes_data.usb_keyboards_detected
  704                      )
  705                  )
  706              )
  707          self.usb_keyboards_list.widget.set_visible(
  708              bool(self.qubes_data.usb_keyboards_detected)
```

## org_qubes_os_initial_setup/gui/spokes/qubes_os.py lines 754-759: apply() on main: the mouse box is saved, the keyboard box is not (the PR adds it after line 756)

https://github.com/QubesOS/qubes-anaconda-addon/blob/d19b7de1a14db30e59918a16077499faa7c2bb16/org_qubes_os_initial_setup/gui/spokes/qubes_os.py#L754-L759

```
  754          self.qubes_data.usbvm = self.choice_usb.get_selected()
  755          self.qubes_data.usbvm_with_netvm = self.choice_usb_with_netvm.get_selected()
  756          self.qubes_data.allow_usb_mouse = self.choice_allow_usb_mouse.get_selected()
  757  
  758          self.qubes_data.whonix_vms = self.choice_whonix.get_selected()
  759          self.qubes_data.whonix_default = self.choice_whonix_updates.get_selected()
```

## org_qubes_os_initial_setup/service/qubes.py lines 111-116: start values in the setup service

https://github.com/QubesOS/qubes-anaconda-addon/blob/d19b7de1a14db30e59918a16077499faa7c2bb16/org_qubes_os_initial_setup/service/qubes.py#L111-L116

```
  111  
  112          self.usb_keyboards_detected = usb_keyboard_present()
  113          self._usbvm = self.usbvm_available
  114          self._usbvm_with_netvm = False
  115          self._allow_usb_mouse = False
  116          self._allow_usb_keyboard = bool(self.usb_keyboards_detected)
```

## org_qubes_os_initial_setup/service/tasks.py lines 260-263: the usb-keyboard pillar is enabled when allow_usb_keyboard is true

https://github.com/QubesOS/qubes-anaconda-addon/blob/d19b7de1a14db30e59918a16077499faa7c2bb16/org_qubes_os_initial_setup/service/tasks.py#L260-L263

```
  260          if self.allow_usb_mouse:
  261              states.append("pillar.qvm.sys-usb-allow-mouse")
  262          if self.allow_usb_keyboard:
  263              states.append("pillar.qvm.usb-keyboard")
```

## org_qubes_os_initial_setup/service/tasks.py lines 286-293: after highstate, only non-pillar states and post_disabled_pillars are disabled

https://github.com/QubesOS/qubes-anaconda-addon/blob/d19b7de1a14db30e59918a16077499faa7c2bb16/org_qubes_os_initial_setup/service/tasks.py#L286-L293

```
  286              # After successful call disable all the states to not leave them
  287              # enabled, to not interfere with later user changes (like assigning
  288              # additional PCI devices)
  289              for state in states:
  290                  if not state.startswith("pillar."):
  291                      self.run_command(["qubesctl", "top.disable", state])
  292              for pillar in post_disabled_pillars:
  293                  self.run_command(["qubesctl", "top.disable", pillar, "pillar=True"])
```

## org_qubes_os_initial_setup/utils.py lines 156-182: started_from_usb()

https://github.com/QubesOS/qubes-anaconda-addon/blob/d19b7de1a14db30e59918a16077499faa7c2bb16/org_qubes_os_initial_setup/utils.py#L156-L182

```
  156  def started_from_usb():
  157      def get_all_used_devices(dev):
  158          stat = os.stat(dev)
  159          if stat.st_rdev:
  160              # XXX any better idea how to handle device-mapper?
  161              sysfs_slaves = "/sys/dev/block/{}:{}/slaves".format(
  162                  os.major(stat.st_rdev), os.minor(stat.st_rdev)
  163              )
  164              if os.path.exists(sysfs_slaves):
  165                  for slave_dev in os.listdir(sysfs_slaves):
  166                      for d in get_all_used_devices("/dev/{}".format(slave_dev)):
  167                          yield d
  168              else:
  169                  yield dev
  170  
  171      context = pyudev.Context()
  172      mounts = open("/proc/mounts").readlines()
  173      for mount in mounts:
  174          device = mount.split(" ")[0]
  175          if not os.path.exists(device):
  176              continue
  177          for dev in get_all_used_devices(device):
  178              udev_info = pyudev.Devices.from_device_file(context, dev)
  179              if is_usb_device(udev_info):
  180                  return True
  181  
  182      return False
```

## qvm/sys-usb.sls lines 107-121: qubes-mgmt-salt-dom0-virtual-machines: the keyboard policy comes from the qvm:sys-usb:keyboard-action pillar

https://github.com/QubesOS/qubes-mgmt-salt-dom0-virtual-machines/blob/e0836d5424d984fa4e3ba69509889efd44bb7dfe/qvm/sys-usb.sls#L107-L121

```
  107  {% if salt['pillar.get']('qvm:sys-usb:keyboard-action', 'deny') == 'ask' %}
  108  {% set keyboard_action = 'ask default_target=dom0' %}
  109  {% elif salt['pillar.get']('qvm:sys-usb:keyboard-action', 'deny') == 'allow' %}
  110  {% set keyboard_action = 'allow' %}
  111  {% else %}
  112  {% set keyboard_action = 'deny' %}
  113  {% endif %}
  114  
  115  # Setup Qubes RPC policy
  116  sys-usb-input-proxy:
  117    file.managed:
  118      - name: /etc/qubes/policy.d/50-config-input.policy
  119      - contents: |
  120          qubes.InputMouse * {{ salt['pillar.get']('qvm:sys-usb:name', 'sys-usb') }} dom0 {{ mouse_action }}
  121          qubes.InputKeyboard * {{ salt['pillar.get']('qvm:sys-usb:name', 'sys-usb') }} dom0 {{ keyboard_action }}
```
