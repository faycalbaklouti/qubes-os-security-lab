#!/bin/bash
set -exuo pipefail

SRCROOT="path/to/devuan-qports"

if [[ ! -d "$SRCROOT" ]]; then
    echo "Error: source code root directory '$SRCROOT' does not exist"
    exit 1
fi

if [[ -z "$(ls -d "$SRCROOT"/*/ 2>/dev/null)" ]]; then
    echo "Error: no subdirectories found in '$SRCROOT'"
    exit 1
fi

echo "Starting to process source package dependencies..."
echo "Source code root directory: $SRCROOT"
echo ""

for package_dir in "$SRCROOT"/*/; do
    package_name=$(basename "$package_dir")

    if [[ ! -d "$package_dir" ]] || [[ "$package_name" == .* ]]; then
        continue
    fi

    if [[ ! -f "$package_dir/debian/control" ]]; then
        echo "Skipping '$package_name': debian/control not found"
        continue
    fi

    echo "Processing package: $package_name"

    if pushd "$package_dir" > /dev/null 2>&1; then
        echo "   Installing build dependencies..."

		if  apt-get build-dep ./ -y; then
			echo " $package_name build dependencies installed successfully"
		else
			echo " $package_name build dependencies installation failed"
		fi

        popd > /dev/null 2>&1
    else
        echo " Unable to enter directory $package_dir"
    fi

    echo ""
done

echo "Processing completed!"
