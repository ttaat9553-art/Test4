#!/bin/bash
set -euo pipefail
cd "$(dirname "$0")"
: "\${THEOS:?Set THEOS to your Theos installation directory}"
export THEOS_PACKAGE_SCHEME=rootless
make clean package FINALPACKAGE=1
