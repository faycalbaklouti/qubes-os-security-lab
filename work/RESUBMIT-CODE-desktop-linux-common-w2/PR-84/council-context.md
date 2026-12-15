# Context for the #84 plan (QubesOS/qubes-desktop-linux-common, main 992d022c)

The repository guide is attached separately by the council.

## qubesappmenus/__init__.py on main: get_available_filenames(), the menu-side filter in _appmenus_create_onedir(), appicons_create()
```python
    def get_available_filenames(self, vm, template=None):
        """Yield filenames of available .desktop files"""
        templates_dirs = self.templates_dirs(vm, template)
        templates_dirs = (x for x in templates_dirs if os.path.isdir(x))
        if not templates_dirs:
            return

        listed = set()
        for template_dir in templates_dirs:
            for filename in os.listdir(template_dir):
                if filename in listed:
                    continue
                listed.add(filename)
                yield os.path.join(template_dir, filename)
...

        appmenus_dir = self.appmenus_dir(vm)
        if not os.path.exists(appmenus_dir):
            os.makedirs(appmenus_dir)

        anything_changed = False
        directory_changed = False
        directory_file = self._directory_path(vm, dispvm=dispvm)
        data = importlib.resources.files(__package__).joinpath(
            self.directory_template_name(vm, dispvm)).read_text()
        if self.write_desktop_file(
                vm,
                data,
                directory_file,
                dispvm):
            anything_changed = True
            directory_changed = True
        appmenus = list(self.get_available_filenames(vm))
        changed_appmenus = []
        if 'menu-items' in vm.features:
            whitelist = vm.features['menu-items'].split(' ')
            appmenus = [x for x in appmenus if os.path.basename(x) in whitelist]
        elif os.path.exists(self.whitelist_path(vm)):
            with open(self.whitelist_path(vm), encoding='utf-8') as whitelist_f:
                whitelist = [x.rstrip() for x in whitelist_f]
            appmenus = [x for x in appmenus if os.path.basename(x) in whitelist]

    def appicons_create(self, vm, srcdirs=(), force=False):
        """Create/update applications icons"""
        if not srcdirs:
            srcdirs = self.template_icons_dirs(vm)
        if not srcdirs:
            return

        if vm.features.get('internal', False):
            return
        if vm.klass == 'DispVM' and vm.auto_cleanup:
            return

        whitelist = self.whitelist_path(vm)
        if 'menu-items' in vm.features:
            whitelist = vm.features['menu-items'].split(' ')
        elif os.path.exists(whitelist):
            with open(whitelist, encoding='utf-8') as whitelist_f:
                whitelist = [line.strip() for line in whitelist_f]
        else:
            whitelist = None

        dstdir = self.icons_dir(vm)
        if not os.path.exists(dstdir):
            os.makedirs(dstdir)
        elif not os.path.isdir(dstdir):
            os.unlink(dstdir)
            os.makedirs(dstdir)

        if whitelist:
            expected_icons = [os.path.splitext(x)[0] + '.png'
                              for x in whitelist]
        else:
            expected_icons = list(itertools.chain.from_iterable(
                os.listdir(srcdir)
                for srcdir in srcdirs
                if os.path.exists(srcdir)))

        for icon in expected_icons:
            src_icon = self.template_for_file(srcdirs, icon)
            if not src_icon:
                continue

            dst_icon = os.path.join(dstdir, icon)
            if not os.path.exists(dst_icon) or force or \
                    os.path.getmtime(src_icon) > os.path.getmtime(dst_icon):
                qubesimgconverter.tint(src_icon, dst_icon, vm.label.color)

        for icon in os.listdir(dstdir):
            if icon not in expected_icons:
                os.unlink(os.path.join(dstdir, icon))
```

## The revision (head bcf9e2ea, tree 52088b05) as it stands
```diff
diff --git a/qubesappmenus/__init__.py b/qubesappmenus/__init__.py
index c163a62..67647fd 100644
--- a/qubesappmenus/__init__.py
+++ b/qubesappmenus/__init__.py
@@ -560,8 +560,9 @@ class Appmenus(object):
             os.makedirs(dstdir)
 
         if whitelist:
+            # entries are file names; one with "/" would leave dstdir
             expected_icons = [os.path.splitext(x)[0] + '.png'
-                              for x in whitelist]
+                              for x in whitelist if '/' not in x]
         else:
             expected_icons = list(itertools.chain.from_iterable(
                 os.listdir(srcdir)
diff --git a/qubesappmenus/tests.py b/qubesappmenus/tests.py
index 1083f79..c4b7a2e 100644
--- a/qubesappmenus/tests.py
+++ b/qubesappmenus/tests.py
@@ -33,6 +33,7 @@ import unittest
 import unittest.mock
 
 import logging
+import PIL.Image
 import importlib.resources
 import qubesappmenus
 import qubesappmenus.receive
@@ -584,6 +585,26 @@ class TC_00_Appmenus(unittest.TestCase):
             'org.qubes-os.dispvm._test_dinst_ddvm2.evince.desktop')
         self.assertPathNotExists(dispvm_evince)
 
+    def test_010_appicons_create_skips_paths(self):
+        self.appvm.label = self.app.labels[1]
+        other_icon = os.path.join(self.basedir, 'test-other', 'apps.icons',
+            'evince.png')
+        for icon in (os.path.join(
+                self.ext.template_icons_dirs(self.template)[0], 'evince.png'),
+                other_icon):
+            os.makedirs(os.path.dirname(icon), exist_ok=True)
+            PIL.Image.new('RGBA', (1, 1), (128, 128, 128, 255)).save(icon)
+        with open(other_icon, 'rb') as f:
+            other_data = f.read()
+
+        self.appvm.features['menu-items'] = \
+            'evince.desktop ../../test-other/apps.icons/evince.desktop'
+        self.ext.appicons_create(self.appvm, force=True)
+        with open(other_icon, 'rb') as f:
+            self.assertEqual(f.read(), other_data)
+        self.assertEqual(os.listdir(self.ext.icons_dir(self.appvm)),
+            ['evince.png'])
+
     def test_100_get_appmenus(self):
         self.maxDiff = None
         def _run(service, **kwargs):
```

## Live result on a bare-metal Qubes OS 4.3.2 dom0 (KSM off), run 1
qvm-features <red qube> menu-items "thunar.desktop ../../<blue qube>/apps.icons/org.mozilla.firefox.desktop"; qvm-appmenus --update <red qube>:
the blue qube's Firefox icon is overwritten with a red-tinted copy on the signed 4.3.1 packages, on main and on main again after the revision;
it stays unchanged with the revision, and the red qube gets only thunar.png. With normal menu-items all three icons and menu entries are
created in every arm.
