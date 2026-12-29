FROM alpine:3.21 AS spray-build

ARG SPRAY_REF=master
ARG KUBE_VERSION

ARG TZ=Etc/UTC
RUN ln -snf /usr/share/zoneinfo/$TZ /etc/localtime && echo $TZ > /etc/timezone
# py3-packaging 必须显式安装：否则作为 py3-pip 的传递依赖，会在末尾 apk del py3-pip 时被级联删除
# 先 apk upgrade：基础镜像 tag 可能滞后于仓库安全修复，确保系统包为当前分支最新版本
RUN apk upgrade --no-cache \
  && apk add --update --no-cache python3 openssh curl sshpass rsync bash py3-packaging \
  gcc musl-dev python3-dev libffi-dev py3-pip git patch

RUN git clone https://github.com/kubernetes-sigs/kubespray.git /kubespray \
  && cd /kubespray \
  && git checkout $SPRAY_REF

WORKDIR /kubespray

# Some tools like yamllint need this
# Pip needs this as well at the moment to install ansible
# (and potentially other packages)
# See: https://github.com/pypa/pip/issues/10219
ENV LANG=C.UTF-8

ARG FIX_ANSIBLE9=0
# Fix ansible to 9.13.0
RUN \
  if [ $FIX_ANSIBLE9 != 0 ]; then \
  sed -i 's/ansible==.*/ansible==9.13.0/' requirements.txt \
  && sed -i 's/minimal_ansible_version: .*/minimal_ansible_version: 2.16.4/;s/maximal_ansible_version: .*/maximal_ansible_version: 2.17.0/' playbooks/ansible_version.yml; \
  fi

# toml 供 playbooks/filter_plugins/toml_filters.py 使用；因运行期会移除 pip，必须在此一并装好。
RUN python3 -m pip install --no-cache-dir --disable-pip-version-check --break-system-packages -U pip \
  && python3 -m pip install --no-cache-dir --disable-pip-version-check --break-system-packages -r requirements.txt toml

RUN ARCH="$(uname -m | sed -e 's/x86_64/amd64/' -e 's/\(arm\)\(64\)\?.*/\1\2/' -e 's/aarch64$/arm64/')" \
  && if [ -z "$KUBE_VERSION" ]; then \
  if [ -f 'roles/kubespray_defaults/vars/main/checksums.yml' ]; then \
  KUBE_VERSION=$(sed -n 's/^kube_version: //p' roles/kubespray_defaults/defaults/main/main.yml); \
  if [[ "$KUBE_VERSION" == *{{* ]]; then \
  KUBE_VERSION=$(python3 -c "import yaml,pathlib;f=pathlib.Path('roles/kubespray_defaults/vars/main/checksums.yml');d=yaml.safe_load(f.read_text());print(list(d['kubelet_checksums']['amd64'].keys())[0])"); \
  fi \
  elif [ -d 'roles/kubespray-defaults/defaults/main' ]; then \
  KUBE_VERSION=$(sed -n 's/^kube_version: //p' roles/kubespray-defaults/defaults/main/main.yml); \
  if [[ "$KUBE_VERSION" == *{{* ]]; then \
  KUBE_VERSION=$(python3 -c "import yaml,pathlib;f=pathlib.Path('roles/kubespray-defaults/defaults/main/checksums.yml');d=yaml.safe_load(f.read_text());print(list(d['kubelet_checksums']['amd64'].keys())[0])"); \
  fi \
  elif [ -d 'roles/kubespray_defaults/defaults/main' ]; then \
  KUBE_VERSION=$(sed -n 's/^kube_version: //p' roles/kubespray_defaults/defaults/main/main.yml); \
  if [[ "$KUBE_VERSION" == *{{* ]]; then \
  KUBE_VERSION=$(python3 -c "import yaml,pathlib;f=pathlib.Path('roles/kubespray_defaults/defaults/main/checksums.yml');d=yaml.safe_load(f.read_text());print(list(d['kubelet_checksums']['amd64'].keys())[0])"); \
  fi \
  else \
  KUBE_VERSION=$(sed -n 's/^kube_version: //p' roles/kubespray-defaults/defaults/main.yaml); \
  fi; \
  fi \
  && echo "KUBE_VERSION: ${KUBE_VERSION}" \
  && curl -LO https://dl.k8s.io/release/v$KUBE_VERSION/bin/linux/$ARCH/kubectl \
  && curl -LO https://github.com/mikefarah/yq/releases/download/v4.52.4/yq_linux_$ARCH \
  && chmod a+x kubectl yq_linux_$ARCH \
  && mv kubectl /usr/local/bin/kubectl \
  && mv yq_linux_$ARCH /usr/local/bin/yq

RUN pip3 cache purge \
  && apk del --quiet gcc musl-dev python3-dev libffi-dev git \
  && find / -type d -name '*__pycache__' -print0 | xargs -0 -r rm -rf \
  && bash -c "rm -rf /kubespray/{.git,docs}"

COPY build/images/ansible_patchs/* /tmp/
# 版本落盘供 hack/ansible-core-version.sh 读取，避免为了拼 tag 去执行镜像内代码。
# 本层末尾移除 pip：运行期不装包，留着只会把 pip 自带的 vendored 依赖（certifi 等）暴露给安全扫描。
# Backport ansible/ansible#87842 (Anolis / Alibaba Cloud Linux -> RedHat) until Kubespray adopts ansible-core 2.23+.
# ansible.posix.selinux 在 EL8 等节点使用 3.9+ 解释器时缺少 libselinux 绑定，补一个 ctypes 回退。
RUN ANSIBLE_CORE_VERSION=$(pip show ansible-core | grep Version: | awk '{print $2}' | cut -d. -f1-2) \
  && echo "ANSIBLE_CORE_VERSION: ${ANSIBLE_CORE_VERSION}" \
  && mkdir -p /etc/kubean \
  && echo "${ANSIBLE_CORE_VERSION}" > /etc/kubean/ansible-core-version \
  && SITE_PKG_PATH=$(python3 -c 'import sysconfig; print(sysconfig.get_paths()["purelib"])') \
  && PKG_MGR_PATH="${SITE_PKG_PATH}/ansible/module_utils/facts/system/pkg_mgr.py" \
  && DISTRIBUTION_PATH="${SITE_PKG_PATH}/ansible/module_utils/facts/system/distribution.py" \
  && echo "PKG_MGR_PATH: ${PKG_MGR_PATH}" \
  && echo "DISTRIBUTION_PATH: ${DISTRIBUTION_PATH}" \
  && if [[ "${ANSIBLE_CORE_VERSION}" == "2.14" ]]; then \
  echo "patch-2.14"; patch ${PKG_MGR_PATH} /tmp/pkg_mgr_2.14.patch; \
  elif [[ "${ANSIBLE_CORE_VERSION}" == "2.15" ]]; then  \
  echo "patch-2.15"; patch ${PKG_MGR_PATH} /tmp/pkg_mgr_2.15.patch; \
  elif [[ "${ANSIBLE_CORE_VERSION}" == "2.16" ]]; then \
  echo "patch-2.16"; patch ${PKG_MGR_PATH} /tmp/pkg_mgr_2.16.patch; \
  fi \
  && python3 -B /tmp/patch_distribution.py "${DISTRIBUTION_PATH}" \
  && POSIX_PLUGINS="${SITE_PKG_PATH}/ansible_collections/ansible/posix/plugins" \
  && patch "${POSIX_PLUGINS}/modules/selinux.py" /tmp/posix_selinux.patch \
  && cp /tmp/_kubean_selinux.py "${POSIX_PLUGINS}/module_utils/" \
  && apk del --quiet py3-pip patch \
  && rm -rf "${SITE_PKG_PATH}"/pip "${SITE_PKG_PATH}"/pip-*.dist-info /tmp/pkg_mgr_*.patch /tmp/patch_distribution.py /tmp/posix_selinux.patch /tmp/_kubean_selinux.py \
  && python3 -B -c 'import ansible, packaging, resolvelib, toml; from ansible.module_utils.facts.system.distribution import Distribution; assert all(Distribution.OS_FAMILY.get(d) == "RedHat" for d in ("Anolis", "Anolis OS", "Alibaba Cloud Linux"))'

FROM scratch

ARG DOCKERFILE_COMMIT

LABEL io.kubean.dockerfile-commit=${DOCKERFILE_COMMIT}

COPY --from=spray-build / /

ENV ANSIBLE_CONFIG=/kubespray/ansible.cfg
WORKDIR /kubespray
