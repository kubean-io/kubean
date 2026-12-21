#!/bin/sh
# Copyright 2023 Authors of kubean-io
# SPDX-License-Identifier: Apache-2.0

# Installs the Python appended after __PAYLOAD__ (see build/images/spray-job/bundle-python.sh) to /opt/kubean-python.
set -eu
rm -rf /opt/kubean-python
mkdir -p /opt/kubean-python
tail -n +"$(awk '/^__PAYLOAD__$/ { print NR + 1; exit }' "$0")" "$0" | tar -xzf - -C /opt/kubean-python --strip-components=1
/opt/kubean-python/bin/python3 -V
exit
__PAYLOAD__
