# Python 版本与镜像选择

> **先选镜像，再检查目标节点 Python。** 更新 `spray-job` 镜像不会升级目标节点 Python；Python 版本符合要求也不等于完整集群生命周期已经验证。

## 两套镜像的要求

控制端是运行 Ansible 的 **`spray-job` 容器**；目标端是被管理的 **Kubernetes 节点，包括 control-plane 和 worker**。

以下对应当前源码的构建配置，镜像仓库为 `ghcr.io/kubean-io/spray-job`，`<version>` 表示 Kubean 版本。历史镜像以其实际依赖为准。

> 表中的 `2.21` 及对应 Ansible 版本会随锁定的 Kubespray 升级而变化，**以镜像实际内容为准**，本页可能滞后。用页末命令自查。

| 镜像 tag | Ansible / ansible-core | 控制端 Python 支持范围 | 目标端 Python 支持范围 |
| --- | --- | --- | --- |
| `<version>-ansible-core2.21`，别名 `<version>`（默认） | 当前为 14.4.0 / 2.21 | 3.12–3.14 | 3.9–3.14 |
| `<version>-ansible-core2.16`，别名 `<version>-legacy` | 9.13.0 / 2.16 | 3.10–3.12 | 2.7 或 3.6–3.12 |

- 范围包含两端，是 ansible-core 的支持范围，不是镜像内实际安装的 Python 版本。
- core 版本 tag 与对应别名指向同一次构建的镜像。core 版本从镜像读取；未来升级时，准确 tag 会随之变化，`<version>` 保持简短入口。
- 默认镜像跟随锁定的 Kubespray，`latest` 同样指向它；Helm chart 和 operator 的默认值也是 `<version>`。生产环境请选择明确版本或 digest。
- **legacy 镜像只能安装集群。** 它在已 EOL 的 Ansible 9 / core 2.16 上运行同一份锁定的 Kubespray，因此卸载、移除节点、升级都无法完成：卸载（移除节点也会执行）依赖 core 2.18 才有的 `mount_facts`，旧引擎下升级会改写 Calico IPPool 字段类型。扩容未经验证。
- Kubean v0.40.3 及更早版本采用另一套布局：`<version>` 为 core 2.16 镜像，`<version>-modern` 为 core 2.21 镜像。这些历史 tag 保持不变。
- 使用默认镜像时，`ping.yml` 和 `precheck.yml` 会先检查各目标节点的 Python 解释器；版本低于 3.9 或找不到解释器时直接终止，并提示参考本页。

自查镜像内实际版本：`docker run --rm --entrypoint ansible <image> --version`。

## 主要系统的默认 Python 参考

以下覆盖 kubean 当前适配的全部离线系统软件包（`os-pkgs-*`），整理于 2026-10-08。标记 † 的行未经实机验证，为该发行版官方默认值或同源发行版（如 RHEL 兼容系统）的推断值，部署前建议在目标节点自查确认；未标记的为实机记录。补丁版本和命令别名可能随系统镜像、更新及配置变化，请以目标节点实际解释器为准；本表不是完整 OS 支持认证。

| 系统 | os-pkgs 标识 | `python` | `python3` | 满足 core 2.16 目标范围<br>（2.7 或 3.6–3.12） | 满足 core 2.21/默认镜像目标范围<br>（3.9–3.14） |
| --- | --- | --- | --- | --- | --- |
| BigCloud 21.10 † | `os-pkgs-bigcloud2110` | 未记录 | 3.6.8 † | 是 | **否** |
| CentOS 7 | `os-pkgs-centos7` | 2.7.5 | 未默认安装（可装 3.6.8） | 是 | **否** |
| Kylin V10 SP2 † | `os-pkgs-kylin-v10sp2` | 2.7.18 † | 3.7.9 † | 是 | **否** |
| Kylin V10 SP3 | `os-pkgs-kylin-v10sp3` | 2.7.18 | 3.7.9 | 是 | **否** |
| Kylin V11 2503（原 Swan25） | `os-pkgs-kylin-v112503` | 未找到命令 | 3.11.6 | 是 | 是 |
| openEuler 22.03 LTS † | `os-pkgs-openeuler22.03` | 未记录 | 3.9.9 † | 是 | 是 |
| openEuler 24.03 LTS SP4 † | `os-pkgs-openeuler24.03` | 未记录 | 3.11.6 † | 是 | 是 |
| Oracle Linux 8 † | `os-pkgs-oracle8` | 未安装 | 3.6.8 † | 是 | **否** |
| Oracle Linux 9 † | `os-pkgs-oracle9` | 未安装 | 3.9.18 † | 是 | 是 |
| RHEL 10 † | `os-pkgs-redhat10` | 未安装 | 3.12.x † | 是（恰在上限） | 是 |
| RHEL 7 | `os-pkgs-redhat7` | 2.7.5 | 未默认安装（可装 3.6.8） | 是 | **否** |
| RHEL 8 | `os-pkgs-redhat8` | 未安装 | 3.6.8 | 是 | **否** |
| RHEL 9.2（Plow） | `os-pkgs-redhat9` | 3.9.16 | 3.9.16 | 是 | 是 |
| Rocky Linux 8 † | `os-pkgs-rocky8` | 未安装 | 3.6.8 † | 是 | **否** |
| Rocky Linux 9.2 | `os-pkgs-rocky9` | 3.9.16 | 3.9.16 | 是 | 是 |
| SLES 15 SP7 | `os-pkgs-sles15sp7` | 未找到命令 | 3.6.15 | 是 | **否** |
| TencentOS Server 3.1 † | `os-pkgs-tencent31` | 未记录 | 3.6.8 † | 是 | **否** |
| Ubuntu 20.04 LTS | `os-pkgs-ubuntu2004` | 未找到命令 | 3.8.10 | 是 | **否** |
| Ubuntu 22.04.4 LTS | `os-pkgs-ubuntu2204` | 未找到命令 | 3.10.12 | 是 | 是 |
| Ubuntu 24.04 LTS | `os-pkgs-ubuntu2404` | 未找到命令 | 3.12.3 | 是 | 是 |

**结论速查**：

- **满足默认镜像（`<version>` / core 2.21）要求**，目标节点可直接使用：Kylin V11 2503、openEuler 22.03/24.03、Oracle Linux 9、RHEL 9/10、Rocky Linux 9、Ubuntu 22.04/24.04。
- **默认 Python 低于 3.9**，请按「如何选择」一节安装 Python 3.9+ 后使用默认镜像：BigCloud 21.10、CentOS 7、Kylin V10 SP2/SP3、Oracle Linux 8、RHEL 7/8、Rocky Linux 8、SLES 15 SP7、TencentOS Server 3.1、Ubuntu 20.04。

上述所有 Python 版本均在 core 2.16 的目标端支持范围内。`python` 命令缺失不代表无法使用 Ansible；关键是实际选中的解释器。

## 如何选择

- 目标节点已有 Python 3.9–3.14：可复用该解释器使用默认镜像，**不必强制安装 Python 3.12**。
- 默认 Python 低于 3.9 的系统（RHEL 8、Rocky Linux 8、Kylin V10、SLES 15 SP7 等）：额外安装 Python 3.9+，并通过 `ansible_python_interpreter` 指定实际路径；保留系统 Python。见下文「独立 Python」，SLES 15 SP7 也可用系统自带的 `python311`。
- RHEL 7 / CentOS 7：默认镜像无法管理其软件包，因为 ansible-core 2.17+ 通过 `dnf` 执行 `yum` 任务，而这些系统没有 `dnf`。只能用 legacy 镜像安装，之后无法卸载、缩容或升级。
- 新 Python 必须在执行依赖 Python 的预检查及 hooks 前准备好。离线环境还需提供匹配系统和架构的软件包及完整依赖；不能只更换控制端镜像。

### 独立 Python

[python-build-standalone](https://github.com/astral-sh/python-build-standalone) 提供可随意放置的 Python 构建，可在 glibc 2.17+ 上运行，同一个压缩包即可覆盖上述系统，且不依赖软件源。Kubean 的 e2e 在 RHEL 8、Rocky Linux 8 和 Kylin V10 上使用它。

1. 从其 [releases](https://github.com/astral-sh/python-build-standalone/releases) 下载 `cpython-<version>+<release>-<arch>-unknown-linux-gnu-install_only_stripped.tar.gz`，`<arch>` 为 `x86_64` 或 `aarch64`。离线环境可在其他机器下载后拷贝到节点。
2. 在每个节点上解压：

    ```ShellSession
    mkdir -p /opt/kubean-python
    tar -xzf cpython-*-install_only_stripped.tar.gz -C /opt/kubean-python --strip-components=1
    /opt/kubean-python/bin/python3 -V
    ```

3. 在 `hosts-conf` 中为所有主机或单个主机指定解释器：

    ```yaml
        all:
          vars:
            ansible_python_interpreter: /opt/kubean-python/bin/python3
    ```

只为系统 Python 提供绑定的系统包由镜像处理：软件包任务会通过系统 Python 调用 `dnf`，SELinux 任务会回退为直接调用 `libselinux`。节点上无需再安装其他内容。

### SLES 15 SP7

SLES 15 SP7 的 `/usr/bin/python3` 是 Python 3.6，因此两条镜像线所需的主机配置不同。

| 镜像线 | 实际使用的解释器 | `hosts-conf` 配置 |
| --- | --- | --- |
| `<version>`（core 2.21） | `/usr/bin/python3.11` | `ansible_python_interpreter: /usr/bin/python3.11` |
| `<version>-legacy`（core 2.16，仅安装） | 系统自带 `/usr/bin/python3`（3.6） | 不需要 |

使用默认镜像时，需在执行任何 playbook（包括 `ping.yml`）之前先装好解释器。
`python311` 来自 Python 3 模块，节点需先通过 `SUSEConnect` 注册，或以离线方式提供该模块
（Full ISO 的 `Module-Python3` 目录，或 `sles` os-pkgs 源）：

```ShellSession
zypper install python311
```

然后在对应主机上指定解释器：

```yaml
    all:
      hosts:
        node1:
          ansible_python_interpreter: /usr/bin/python3.11
```

依据：[Ansible 官方支持矩阵](https://docs.ansible.com/projects/ansible-core/devel/reference_appendices/release_and_maintenance.html#ansible-core-support-matrix)、[当前锁定的 Kubespray requirements](https://github.com/kubernetes-sigs/kubespray/blob/2a28e1d35fd6dc543baacb63276d6685280a4bd0/requirements.txt)。
