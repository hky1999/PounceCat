#!/bin/bash
set -euo pipefail
cd "$(dirname "$0")"
mkdir -p build/smoke
swiftc Sources/{Chase,Tabby,Touch,Pounce,Pie,Play,Kitten}.swift Tools/Tests.swift -o build/tests
build/tests
sed '/^app.run()/,$d' Sources/main.swift >build/smoke/main.swift
cat Tools/MenuTest.swift >>build/smoke/main.swift
swiftc Sources/{Chase,Tabby,Touch,Pounce,Pie,Play,Kitten}.swift build/smoke/main.swift -o build/smoke/PounceSmokeTest
build/smoke/PounceSmokeTest
