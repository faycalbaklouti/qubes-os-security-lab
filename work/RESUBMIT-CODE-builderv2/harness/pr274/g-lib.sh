# sourced by the g-*.sh scripts in the builder qube
tree() {
    rm -rf ~/qb-$1; mkdir ~/qb-$1; tar -C ~/qb-$1 -xzf ~/qb-$1.tgz
    cd ~/qb-$1 || exit 1
    echo "--- [$1] $(cat .tree-label); executors/qubes.py sha256=$(sha256sum qubesbuilder/executors/qubes.py | cut -c1-16)"
}
echo "builder qube $(hostname): $(rpm -q qubes-utils git-core python3 python3-pytest | tr '\n' ' ')"
export QUBES_EXECUTOR_DISPVM=qubes-builder-dvm
