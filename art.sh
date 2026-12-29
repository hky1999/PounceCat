#!/bin/bash
set -euo pipefail
cd "$(dirname "$0")"
mkdir -p build
for tool in Tap Poses Preview Sprites; do
    swiftc Sources/{Chase,Tabby,Touch,Pounce,Pie,Kitten}.swift "Tools/$tool.swift" -o "build/$tool"
    "build/$tool"
done
build/Preview --pie
