mdvm_orig=$(qubes-prefs management_dispvm)
if qubes-prefs --hide-default | grep -q '^management_dispvm '; then
    mdvm_was_set=1
else
    mdvm_was_set=0
fi
mdvm_restore() {
    if [ "$mdvm_was_set" = 1 ]; then
        qubes-prefs management_dispvm "$mdvm_orig"
    else
        qubes-prefs --default management_dispvm
    fi
    echo "management_dispvm restored to: [$(qubes-prefs management_dispvm)] (was explicitly set: $mdvm_was_set)"
}
echo "management_dispvm before: [$mdvm_orig] (explicitly set: $mdvm_was_set)"
