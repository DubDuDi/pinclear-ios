#!/bin/bash
set -euo pipefail
cd "$(dirname "$0")/.."
mkdir -p build
xcrun swiftc -parse-as-library -module-cache-path build/ModuleCache PinterestClean/Core/*.swift PinterestClean/Web/FilterStore.swift PinterestClean/Web/AuthResume.swift Tests/WebKitMain.swift -framework Cocoa -framework WebKit -o build/webkit-tests
build/webkit-tests "$PWD" "${1:?Pass the maintained filter-list path}"
