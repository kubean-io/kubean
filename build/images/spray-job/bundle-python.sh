#!/bin/sh
# Copyright 2023 Authors of kubean-io
# SPDX-License-Identifier: Apache-2.0

# Bundles python-build-standalone into the spray-job image for target nodes without Python 3.9+,
# see playbooks/check-python-compatibility.yml. To upgrade, change the version and the sha256 values
# (from the SHA256SUMS of the release).
set -eu

release=20261201
python=3.12.16
url=${PBS_URL:-https://github.com/astral-sh/python-build-standalone/releases/download}/$release

# The -legacy image (ansible-core 2.16) still supports old Pythons on the targets.
[ "$(cat /etc/kubean/ansible-core-version)" != 2.16 ] || exit 0

cd /tmp
while read -r sha256 arch; do
  curl -fsSL --retry 3 --retry-all-errors -o python.tar.gz \
    "$url/cpython-$python%2B$release-$arch-unknown-linux-gnu-install_only_stripped.tar.gz"
  echo "$sha256  python.tar.gz" | sha256sum -c -
  cat /kubespray/install-python.sh python.tar.gz > "/kubespray/install-python-$arch.sh"
done <<EOF
9c494efad4224aa6f6ed2e0083ff26abd2a743c6698451fd99758974b453a617 x86_64
75e8448caee1ad84d8ed3b923e7f48046da746b5f944acc9ff0834b5d27d4f67 aarch64
EOF
rm python.tar.gz

# Put the bundled Python first in interpreter discovery, so hosts-conf needs no ansible_python_interpreter.
base_yml=$(python3 -B -c 'import ansible, os; print(os.path.dirname(ansible.__file__))')/config/base.yml
sed -i '/^INTERPRETER_PYTHON_FALLBACK:/,/^  default:/s|^  default:$|&\n  - /opt/kubean-python/bin/python3|' "$base_yml"
python3 -B -c 'from ansible import constants as C; assert C.config.get_config_value("INTERPRETER_PYTHON_FALLBACK")[0] == "/opt/kubean-python/bin/python3"'
