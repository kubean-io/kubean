#!/bin/sh
# Copyright 2023 Authors of kubean-io
# SPDX-License-Identifier: Apache-2.0

# Installs python-build-standalone into /opt/kubean-python; check-python-compatibility.yml decides when.
# The spray-job image appends the tarball after the __PAYLOAD__ line, one script per architecture.
set -eu
dest=/opt/kubean-python

rm -rf "$dest" "$dest.tmp"
mkdir -p "$dest.tmp"
tail -n +"$(awk '/^__PAYLOAD__$/ { print NR + 1; exit }' "$0")" "$0" | tar -xzf - -C "$dest.tmp" --strip-components=1
"$dest.tmp/bin/python3" -V
mv "$dest.tmp" "$dest"
exit 0
__PAYLOAD__
