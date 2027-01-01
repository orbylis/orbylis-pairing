#!/bin/sh
# Runs TestRealHost as root in a throwaway container. usage: real-host.sh BUILDDIR [LINK_PREFIX]
set -e
build=$(realpath "$1")
prefix=${2:+$(realpath "$2")}
exec podman run --rm --security-opt label=disable -v "$build":/build:ro ${prefix:+-v "$prefix":/prefix:ro} \
    registry.fedoraproject.org/fedora-toolbox:45 sh -c '
    dnf -q -y install libgee json-glib libsodium libsoup3 openssh util-linux >/dev/null
    useradd -m alex
    export LD_LIBRARY_PATH=/prefix/lib64
    # The account has to reach the program and its libraries
    install -m 755 /build/src/orbylis-pairing-files /usr/local/bin/
    if [ -d /prefix ]; then cp -a /prefix/lib64/. /usr/local/lib64/; ldconfig /usr/local/lib64; echo /usr/local/lib64 > /etc/ld.so.conf.d/local.conf; ldconfig; fi
    /build/tests/test-real-host /usr/local/bin/orbylis-pairing-files'
