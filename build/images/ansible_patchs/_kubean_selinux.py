"""Fallback for ansible.posix.selinux when the interpreter lacks the libselinux Python bindings.

EL8 ships the bindings only for its system Python 3.6, which ansible-core 2.17+ cannot run modules on.
ansible-core's ctypes compat layer covers everything the module calls except security_setenforce, which
is why ansible-collections/ansible.posix#554 was not merged; add only that.
"""
from ansible.module_utils.compat.selinux import (  # noqa: F401
    _selinux_lib,
    is_selinux_enabled,
    security_getenforce,
    selinux_getpolicytype,
)


def security_setenforce(value):
    return _selinux_lib.security_setenforce(int(value))
