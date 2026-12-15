# Context for PR 368 (code on main 364dc8a)

## qui/updater/progress_page.py on main (lines 107-111, 325-350, 438-455)
```python

        self.progress_list: Gtk.TreeView = self.builder.get_object("progress_list")
        self.selection: Gtk.TreeSelection = self.progress_list.get_selection()
        self.progress_list.connect("row-activated", self.row_selected)
        progress_column: Gtk.TreeViewColumn = self.builder.get_object("progress_column")
    def back_by_row_selection(self, _emitter, path, *args):
        """Show this page and select row selected on summary page."""
        self.show()
        self.row_selected(_emitter, path, *args)

    def show(self):
        """Show this page and handle buttons."""
        self.log.debug("Show progress page")
        self.selection.unselect_all()
        # Restarting is only offered before the summary is built, so the
        # summary always matches the final update statuses.
        self.update_details.set_restart_allowed(False)
        self.update_details.set_active_row(None)
        self.stack.set_visible_child(self.page)

        self.next_button.set_label(l("_Next"))
        self.cancel_button.hide()

    def row_selected(self, _emitter, path, _col):
        """Handle clicking on a row to show more info.

        Set updated details (name of vm and textview)."""
        self.selection.unselect_all()
        self.selection.select_path(path)
        self.update_details.set_active_row(self.vms_to_update[path.get_indices()[0]])

    def set_active_row(self, row):
        self.active_row = row
        row_activated = self.active_row is not None
        if not row_activated:
            self.details_label.set_text(l("Select a qube to see details."))
        else:
            self.details_label.set_text(l("Details for") + "  ")
            self.qube_icon.set_from_pixbuf(self.active_row.icon)
            self.qube_label.set_markup(" " + str(self.active_row.color_name))
        self.update_buffer()

        self.qube_icon.set_visible(row_activated)
        self.qube_label.set_visible(row_activated)
        self.colon.set_visible(row_activated)
        self.progress_scrolled_window.set_visible(row_activated)
        self.progress_textview.set_visible(row_activated)
        self.copy_button.set_visible(row_activated)
        self.update_restart_button()
```

## qui/updater/summary_page.py:104 and qui/updater/updater.py:177
```python
            self.head_checkbox_button, self.next_button
        )

        self.summary_list: Gtk.TreeView = self.builder.get_object("summary_list")
        self.summary_list.connect("row-activated", back_by_row_selection)

            ),
        )
        self.summary_page = SummaryPage(
            self.builder,
            self.log,
            self.next_button,
            self.cancel_button,
            self.progress_page.back_by_row_selection,
        )

        self.button_settings: Gtk.Button = self.builder.get_object("button_settings")
```

## qui/updater/utils.py ListWrapper (sort func per column) and RowWrapper (column 0 holds the wrapper)
```python
    def __init__(self, list_store, vm, raw_row: list):
        super().__init__()
        self.raw_row_list = raw_row
        self.raw_row = None
        self.__list_store = None
        self.vm = vm
        self.list_store = list_store

    @property
    def list_store(self):
        return self.__list_store

    @list_store.setter
    def list_store(self, value):
        self.__list_store = value
        if value is not None:
            self.__list_store.append([self, *self.raw_row_list])
            self.raw_row = self.__list_store[-1]
class ListWrapper:
    def __init__(self, row_type, list_store_raw):
        self.list_store_raw = list_store_raw
        self.list_store_wrapped: list = []
        self.hidden_rows: list = []
        self.row_type = row_type
        for idx in range(self.row_type.COLUMN_NUM):
            self.list_store_raw.set_sort_func(idx, self.sort_func, idx)

    def __iter__(self) -> UpdateListIter:
    def sort_func(self, model, iter1, iter2, data):
        # Get the values at the two iter indices
        value1 = model[iter1][data]
        value2 = model[iter2][data]

        # Compare the values and return -1, 0, or 1
        if value1 < value2:
            return -1
        if value1 == value2:
            return 0
        return 1
```

## qui/updater.glade: progress_list and summary_list both activate-on-single-click; summary columns sortable
```xml
                              <object class="GtkTreeView" id="progress_list">
                                <property name="visible">True</property>
                                <property name="can-focus">False</property>
                                <property name="hexpand">True</property>
                                <property name="vexpand">True</property>
                                <property name="model">list_store</property>
                                <property name="headers-visible">False</property>
                                <property name="activate-on-single-click">True</property>
                                <child internal-child="selection">
                                  <object class="GtkTreeSelection"/>
                                </child>
                                <child>
                      <object class="GtkTreeView" id="summary_list">
                        <property name="visible">True</property>
                        <property name="can-focus">True</property>
                        <property name="hexpand">True</property>
                        <property name="vexpand">True</property>
                        <property name="model">list_store</property>
                        <property name="activate-on-single-click">True</property>
                        <child internal-child="selection">
                          <object class="GtkTreeSelection"/>
                        </child>
                        <child>
                        </child>
                        <child>
                          <object class="GtkTreeViewColumn" id="summary_name_column">
                            <property name="title">Qube name</property>
                            <property name="sort-column-id">3</property>
                            <child>
                              <object class="GtkCellRendererText" id="summary_name_renderer"/>
```

## Test fixtures: qui/updater/tests/conftest.py MockWidget (no hide()), real_builder, updateable_vms_list
```python
@pytest.fixture
def real_builder():
    """Gtk builder with actual config glade file registered"""
    builder = Gtk.Builder()
    builder.set_translation_domain("desktop-linux-manager")
    glade_ref = importlib.resources.files("qui") / "updater.glade"
    with importlib.resources.as_file(glade_ref) as path:
        builder.add_from_file(str(path))
    return builder


class MockWidget:
    def __init__(self):
        self.sensitive = None
        self.label = None
        self.visible = True
        self.text = None
        self.halign = None
        self.model = None
        self.buffer = None

    def set_sensitive(self, value: bool):
        self.sensitive = value

    def set_label(self, text):
        self.label = text

    def show(self):
        self.visible = True

    def set_visible(self, visible):
        self.visible = visible

    def set_text(self, text):
        self.text = text

    def set_halign(self, halign):
        self.halign = halign

    def set_model(self, model):
        self.model = model

    def get_buffer(self):
        return self.buffer


@pytest.fixture
@pytest.fixture
def updateable_vms_list(test_qapp, mock_list_store):
    result = ListWrapper(UpdateRowWrapper, mock_list_store)
    for vm in test_qapp.domains:
        if vm.klass in ("AdminVM", "TemplateVM", "StandaloneVM"):
            expected_row(vm.name, test_qapp)
            result.append_vm(vm)
    return result

```

## Existing tests of the details pane (test_progress_page.py 294-320)
```python
def test_set_active_row(real_builder, updateable_vms_list):
    sut = QubeUpdateDetails(real_builder)
    row = updateable_vms_list[0]
    sut.set_active_row(row)

    assert sut.details_label.get_text().strip() == "Details for"
    assert sut.qube_label.get_text().strip() == str(row.name)
    assert sut.qube_icon.get_visible()
    assert sut.qube_label.get_visible()
    assert sut.colon.get_visible()
    assert sut.progress_scrolled_window.get_visible()
    assert sut.progress_textview.get_visible()
    assert sut.copy_button.get_visible()


def test_set_active_row_none(real_builder):
    sut = QubeUpdateDetails(real_builder)

    sut.set_active_row(None)

    assert sut.details_label.get_text() == "Select a qube to see details."
    assert not sut.qube_icon.get_visible()
    assert not sut.qube_label.get_visible()
    assert not sut.colon.get_visible()
    assert not sut.progress_scrolled_window.get_visible()
    assert not sut.progress_textview.get_visible()
    assert not sut.copy_button.get_visible()
```

Commit prefixes in git log -- qui/updater: updater: 50, qubes-vm-update: 28, qui-updater: 2 (both by one outside contributor), update-gui: 1, Updater: 1.
