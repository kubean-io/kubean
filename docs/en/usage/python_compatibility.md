# Python versions and image selection

> **Choose the image, then check target-node Python.** Updating `spray-job` does not upgrade Python on target nodes. Meeting the Python requirement does not establish full cluster lifecycle compatibility.

## Requirements for the two images

The control node is the **`spray-job` container** running Ansible. Target nodes are the managed **Kubernetes nodes, including control-plane and worker nodes**.

The following reflects the current source build configuration. The image repository is `ghcr.io/kubean-io/spray-job`; `<version>` denotes a Kubean version. Historical images retain their own dependencies.

> The `2.21` shown below, and its Ansible version, move whenever the pinned Kubespray revision is upgraded. **The image contents are authoritative**, this page may lag behind. Use the command at the end of this section to check.

| Image tag | Ansible / ansible-core | Supported control-node Python | Supported target-node Python |
| --- | --- | --- | --- |
| `<version>-ansible-core2.21`, alias `<version>` (default) | Currently 14.4.0 / 2.21 | 3.12–3.14 | 3.9–3.14 |
| `<version>-ansible-core2.16`, alias `<version>-legacy` | 9.13.0 / 2.16 | 3.10–3.12 | 2.7 or 3.6–3.12 |

- Ranges include both endpoints and describe ansible-core support, not the Python version actually installed in an image.
- The core-version tag and its alias refer to the same image build. The core version is read from the image; future upgrades change the explicit tag while `<version>` remains the short alias.
- The default image follows the pinned Kubespray revision, and so does `latest`. The Helm chart and the operator also default to `<version>`. Use an explicit version or digest in production.
- **The legacy image can only install a cluster.** It runs the same pinned Kubespray on the EOL Ansible 9 / core 2.16, so reset, remove-node and upgrade cannot work there: reset (also run by remove-node) needs `mount_facts` from core 2.18, and upgrading under the old engine rewrites Calico IPPool field types. Scaling is not verified on it.
- Kubean v0.40.3 and earlier used a different layout: `<version>` was the core 2.16 image and `<version>-modern` was the core 2.21 image. Those historical tags are not changed.
- With the default image, `ping.yml` and `precheck.yml` first check the Python interpreter on each target node. If it is older than 3.9 or missing, they stop with a message that points to this page.

Check the version actually shipped in an image: `docker run --rm --entrypoint ansible <image> --version`.

## Default Python reference for common systems

The table below covers every offline OS package (`os-pkgs-*`) currently supported by kubean, compiled on 2026-10-08. Rows marked † are not machine-verified; they are the distro's official default or an inference from a closely related distro (e.g. an RHEL-compatible system), and should be confirmed on the actual target node before deployment. Unmarked rows are machine observations. Patch versions and command aliases can vary with OS images, updates and configuration. Check the actual target interpreter; this is not a full OS certification matrix.

| System | os-pkgs tag | `python` | `python3` | Meets core 2.16 target range<br>(2.7 or 3.6–3.12) | Meets core 2.21/default image target range<br>(3.9–3.14) |
| --- | --- | --- | --- | --- | --- |
| BigCloud 21.10 † | `os-pkgs-bigcloud2110` | Not recorded | 3.6.8 † | Yes | **No** |
| CentOS 7 | `os-pkgs-centos7` | 2.7.5 | Not installed by default (3.6.8 available) | Yes | **No** |
| Kylin V10 SP2 † | `os-pkgs-kylin-v10sp2` | 2.7.18 † | 3.7.9 † | Yes | **No** |
| Kylin V10 SP3 | `os-pkgs-kylin-v10sp3` | 2.7.18 | 3.7.9 | Yes | **No** |
| Kylin V11 2503 (formerly Swan25) | `os-pkgs-kylin-v112503` | Command not found | 3.11.6 | Yes | Yes |
| openEuler 22.03 LTS † | `os-pkgs-openeuler22.03` | Not recorded | 3.9.9 † | Yes | Yes |
| openEuler 24.03 LTS SP4 † | `os-pkgs-openeuler24.03` | Not recorded | 3.11.6 † | Yes | Yes |
| Oracle Linux 8 † | `os-pkgs-oracle8` | Not installed | 3.6.8 † | Yes | **No** |
| Oracle Linux 9 † | `os-pkgs-oracle9` | Not installed | 3.9.18 † | Yes | Yes |
| RHEL 10 † | `os-pkgs-redhat10` | Not installed | 3.12.x † | Yes (right at the upper bound) | Yes |
| RHEL 7 | `os-pkgs-redhat7` | 2.7.5 | Not installed by default (3.6.8 available) | Yes | **No** |
| RHEL 8 | `os-pkgs-redhat8` | Not installed | 3.6.8 | Yes | **No** |
| RHEL 9.2 (Plow) | `os-pkgs-redhat9` | 3.9.16 | 3.9.16 | Yes | Yes |
| Rocky Linux 8 † | `os-pkgs-rocky8` | Not installed | 3.6.8 † | Yes | **No** |
| Rocky Linux 9.2 | `os-pkgs-rocky9` | 3.9.16 | 3.9.16 | Yes | Yes |
| SLES 15 SP7 | `os-pkgs-sles15sp7` | Command not found | 3.6.15 | Yes | **No** |
| TencentOS Server 3.1 † | `os-pkgs-tencent31` | Not recorded | 3.6.8 † | Yes | **No** |
| Ubuntu 20.04 LTS | `os-pkgs-ubuntu2004` | Command not found | 3.8.10 | Yes | **No** |
| Ubuntu 22.04.4 LTS | `os-pkgs-ubuntu2204` | Command not found | 3.10.12 | Yes | Yes |
| Ubuntu 24.04 LTS | `os-pkgs-ubuntu2404` | Command not found | 3.12.3 | Yes | Yes |

**Quick summary**:

- **Meets the default image (`<version>` / core 2.21) requirement**, target node can use it directly: Kylin V11 2503, openEuler 22.03/24.03, Oracle Linux 9, RHEL 9/10, Rocky Linux 9, Ubuntu 22.04/24.04.
- **Default Python is below 3.9** — install Python 3.9+ as described in "Choosing an image", then use the default image: BigCloud 21.10, CentOS 7, Kylin V10 SP2/SP3, Oracle Linux 8, RHEL 7/8, Rocky Linux 8, SLES 15 SP7, TencentOS Server 3.1, Ubuntu 20.04.

All Python versions above fall within core 2.16's target-node range. A missing `python` command does not prevent Ansible use; the selected interpreter is what matters.

## Choosing an image

- Targets already have Python 3.9–3.14: reuse that interpreter with the default image. **Python 3.12 is not mandatory.**
- Systems whose default Python is below 3.9 (RHEL 8, Rocky Linux 8, Kylin V10, SLES 15 SP7, ...): install an additional Python 3.9+ and set `ansible_python_interpreter` to its actual path. Keep the system Python. See "Standalone Python" below; SLES 15 SP7 can also use its own `python311`.
- RHEL 7 / CentOS 7: the default image cannot manage packages there, because ansible-core 2.17+ runs `yum` tasks through `dnf`, which these systems do not have. Only the legacy image can install them, and the cluster cannot be reset, shrunk or upgraded afterwards.
- Prepare the interpreter before Python-dependent prechecks and hooks. Offline installations also need OS- and architecture-matched packages with all dependencies; replacing the control image alone is insufficient.

### Standalone Python

[python-build-standalone](https://github.com/astral-sh/python-build-standalone) provides relocatable Python builds that run on glibc 2.17+, so one tarball covers all of the systems above and needs no package repository. Kubean's e2e tests use it on RHEL 8, Rocky Linux 8 and Kylin V10.

1. Download `cpython-<version>+<release>-<arch>-unknown-linux-gnu-install_only_stripped.tar.gz` from its [releases](https://github.com/astral-sh/python-build-standalone/releases), where `<arch>` is `x86_64` or `aarch64`. Offline, download it elsewhere and copy it to the nodes.
2. Extract it on every node:

    ```ShellSession
    mkdir -p /opt/kubean-python
    tar -xzf cpython-*-install_only_stripped.tar.gz -C /opt/kubean-python --strip-components=1
    /opt/kubean-python/bin/python3 -V
    ```

3. Set the interpreter in `hosts-conf`, for all hosts or per host:

    ```yaml
        all:
          vars:
            ansible_python_interpreter: /opt/kubean-python/bin/python3
    ```

The system packages that only provide bindings for the system Python are handled by the image: package tasks run `dnf` through the system Python, and the SELinux task falls back to calling `libselinux` directly. Nothing else needs to be installed on the nodes.

### SLES 15 SP7

SLES 15 SP7 ships Python 3.6 as `/usr/bin/python3`, so the two image lines need
different host configuration.

| Image line | Interpreter used | `hosts-conf` entry |
| --- | --- | --- |
| `<version>` (core 2.21) | `/usr/bin/python3.11` | `ansible_python_interpreter: /usr/bin/python3.11` |
| `<version>-legacy` (core 2.16, install only) | system `/usr/bin/python3` (3.6) | not needed |

For the default image, install the interpreter before running any playbook, including
`ping.yml`. `python311` comes from the Python 3 module, so the node must be registered
with `SUSEConnect`, or the module must be available offline (the `Module-Python3`
directory of the Full ISO, or the `sles` os-pkgs source):

```ShellSession
zypper install python311
```

Then set the interpreter per host:

```yaml
    all:
      hosts:
        node1:
          ansible_python_interpreter: /usr/bin/python3.11
```

References: [official Ansible support matrix](https://docs.ansible.com/projects/ansible-core/devel/reference_appendices/release_and_maintenance.html#ansible-core-support-matrix), [pinned Kubespray requirements](https://github.com/kubernetes-sigs/kubespray/blob/2a28e1d35fd6dc543baacb63276d6685280a4bd0/requirements.txt).
