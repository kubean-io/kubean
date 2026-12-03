#!/usr/bin/env bash

# Copyright 2023 Authors of kubean-io
# SPDX-License-Identifier: Apache-2.0

# Older e2e OSes (RHEL 8, Rocky 8, Kylin V10, ...) ship a Python below the 3.9 required by the default
# spray-job image. Install a python-build-standalone interpreter on their nodes and point the inventory
# at it, which is also the path documented for users.

TARGET_PYTHON_PREFIX="/opt/kubean-python"
export TARGET_PYTHON="${TARGET_PYTHON_PREFIX}/bin/python3"
PBS_RELEASE="${PBS_RELEASE:-20261201}"
PBS_PYTHON_VERSION="${PBS_PYTHON_VERSION:-3.12.16}"
PBS_BASE_URL="${PBS_BASE_URL:-https://files.m.daocloud.io/github.com/astral-sh/python-build-standalone/releases/download}"
TARGET_PYTHON_SSH_OPTS=(-o StrictHostKeyChecking=no -o UserKnownHostsFile=/dev/null)

# target_python::install <amd64|arm64> <root_password> <node_ip>...
function target_python::install() {
  local arch=$1 password=$2
  shift 2
  local triple
  case "${arch}" in
    amd64) triple="x86_64-unknown-linux-gnu" ;;
    arm64) triple="aarch64-unknown-linux-gnu" ;;
    *) echo "unsupported arch: ${arch}" >&2; return 1 ;;
  esac
  local tarball="cpython-${PBS_PYTHON_VERSION}+${PBS_RELEASE}-${triple}-install_only_stripped.tar.gz"
  local cache="${PBS_CACHE_DIR:-/tmp/kubean-pbs}/${tarball}"
  if [[ ! -s "${cache}" ]]; then
    mkdir -p "$(dirname "${cache}")"
    curl -fsSL --retry 3 -o "${cache}.part" "${PBS_BASE_URL}/${PBS_RELEASE}/${tarball//+/%2B}"
    mv "${cache}.part" "${cache}"
  fi
  local ip
  for ip in "$@"; do
    echo "==> install ${tarball} to ${ip}:${TARGET_PYTHON_PREFIX}"
    sshpass -p "${password}" scp "${TARGET_PYTHON_SSH_OPTS[@]}" "${cache}" "root@${ip}:/tmp/kubean-python.tar.gz"
    sshpass -p "${password}" ssh "${TARGET_PYTHON_SSH_OPTS[@]}" "root@${ip}" \
      "rm -rf ${TARGET_PYTHON_PREFIX} && mkdir -p ${TARGET_PYTHON_PREFIX} \
       && tar -xzf /tmp/kubean-python.tar.gz -C ${TARGET_PYTHON_PREFIX} --strip-components=1 \
       && rm -f /tmp/kubean-python.tar.gz && ${TARGET_PYTHON} -V"
  done
}

# target_python::use_in_inventory <hosts-conf-cm.yml>
function target_python::use_in_inventory() {
  sed -i "s#^    all:\$#    all:\n      vars:\n        ansible_python_interpreter: ${TARGET_PYTHON}#" "$1"
}
