#!/bin/sh
# The archive to upload to the KDE Store: the package, metadata.json at its root.
# Raise "Version" in package/metadata.json first: it is the version KDE shows.
#   dev/release.sh   writes dist/oh-my-switcher-<version>.tar.gz
set -eu

root=$(realpath "$(dirname "$0")/..")
version=$(python3 -c 'import json, sys; print(json.load(sys.stdin)["KPlugin"]["Version"])' \
    < "$root/package/metadata.json")
out="$root/dist/oh-my-switcher-$version.tar.gz"

# What gets released is what is committed, not the working tree
if [ -n "$(git -C "$root" status --porcelain -- package)" ]; then
    echo "package/ has uncommitted changes: commit them first" >&2
    exit 1
fi

mkdir -p "$root/dist"
git -C "$root" archive --format=tar.gz --output="$out" HEAD:package
echo "$out"
