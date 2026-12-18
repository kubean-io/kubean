ARG SPRAY_TAG=master
ARG REPO=kubean-io

FROM ghcr.io/${REPO}/kubespray:${SPRAY_TAG}

WORKDIR /kubespray

COPY playbooks/ /kubespray/

# Add extra collections needed for the playbooks (python deps are preinstalled in the base image)
RUN ansible-galaxy collection install sivel.toiletwater

# 默认镜像线（ansible-core 2.17+）要求目标节点 Python 3.9+。内置 python-build-standalone，
# 由 check-python-compatibility.yml 装到旧系统节点的 /opt/kubean-python，并让解释器发现优先选中它。
# 放在此处而非 kubespray 基础镜像：基础镜像仅在其 Dockerfile 变更时重建。
ARG PBS_BASE_URL=https://github.com/astral-sh/python-build-standalone/releases/download
RUN set -eu; \
  if [ "$(cat /etc/kubean/ansible-core-version)" != 2.16 ]; then \
  for pkg in x86_64:9c494efad4224aa6f6ed2e0083ff26abd2a743c6698451fd99758974b453a617 \
    aarch64:75e8448caee1ad84d8ed3b923e7f48046da746b5f944acc9ff0834b5d27d4f67; do \
  curl -fsSL --retry 3 --retry-all-errors -o /tmp/python.tar.gz \
    "${PBS_BASE_URL}/20261201/cpython-3.12.16%2B20261201-${pkg%%:*}-unknown-linux-gnu-install_only_stripped.tar.gz"; \
  echo "${pkg#*:}  /tmp/python.tar.gz" | sha256sum -c -; \
  cat install-python.sh /tmp/python.tar.gz > "install-python-${pkg%%:*}.sh"; \
  done; \
  rm /tmp/python.tar.gz; \
  BASE_YML="$(python3 -c 'import ansible, os; print(os.path.dirname(ansible.__file__))')/config/base.yml"; \
  sed -i '/^INTERPRETER_PYTHON_FALLBACK:/,/^  default:/s|^  default:$|&\n  - /opt/kubean-python/bin/python3|' "${BASE_YML}"; \
  python3 -B -c 'from ansible import constants as C; assert C.config.get_config_value("INTERPRETER_PYTHON_FALLBACK")[0] == "/opt/kubean-python/bin/python3"'; \
  fi
# kubespray 基础镜像在 Dockerfile 未变更时会被复用，此处升级系统包以纳入其后发布的安全修复
RUN apk upgrade --no-cache && apk add --no-cache openssl
