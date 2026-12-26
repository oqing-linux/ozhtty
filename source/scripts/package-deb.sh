#!/bin/sh
# Package the built ozhtty kernel into .deb files without debhelper.
#
# The upstream `make bindeb-pkg` path needs debhelper (dh_* helpers); hosts
# without it fail even with DPKG_FLAGS=-d (rules produce no artifacts).
# This script drives the same pipeline manually using only dpkg-dev, which
# ships with every Debian/Ubuntu system:
#
#   scripts/package/builddeb <package>   -> fills debian/<package>/ file tree
#   dpkg-gencontrol                      -> writes DEBIAN/control metadata
#   dpkg-deb --build                     -> produces the .deb
#
# Prereq: the kernel tree is fully built (bzImage + modules) and
# `make bindeb-pkg` / `make deb-pkg` has been run once to generate the
# debian/ metadata (or run `make debian` alone, which only regenerates it).
#
# Usage: source/scripts/package-deb.sh <kernel-tree-dir>
set -eu

TREE=${1:?usage: $0 <kernel-tree-dir>}
cd "$TREE"

KERNELRELEASE=$(cat include/config/kernel.release)
VERSION=$(dpkg-parsechangelog -S Version)
DEB_HOST_MULTIARCH=$(dpkg-architecture -qDEB_HOST_MULTIARCH 2>/dev/null || echo x86_64-linux-gnu)
export KERNELRELEASE ARCH=x86 KCONFIG_CONFIG=.config
export DEB_RULES_REQUIRES_ROOT=no DEB_HOST_MULTIARCH

# Packages listed in debian/control; the -dbg package only exists with
# CONFIG_DEBUG_INFO enabled.
PKGS=$(sed -n 's/^Package: //p' debian/control | grep -v -- '-dbg')

for pkg in $PKGS; do
	echo "=== $pkg"
	rm -rf "debian/$pkg"
	make run-command KBUILD_RUN_COMMAND="+\$(srctree)/scripts/package/builddeb $pkg" \
		ARCH=x86 KERNELRELEASE="$KERNELRELEASE"
	mkdir -p "debian/$pkg/DEBIAN"
	dpkg-gencontrol -p"$pkg" -P"debian/$pkg" -ldebian/changelog
	dpkg-deb --build "debian/$pkg" "../${pkg}_${VERSION}_$(dpkg-architecture -qDEB_HOST_ARCH).deb"
done

echo "produced in $TREE/..:"
ls -la ../*.deb
