#!/bin/bash
set -euo pipefail
cd "$(dirname "$0")/.."
mkdir -p build
xcrun swiftc -module-cache-path build/ModuleCache PinterestClean/Core/*.swift Tests/main.swift -o build/core-tests
build/core-tests "$@"
