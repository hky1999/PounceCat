#!/bin/bash
set -euo pipefail
cd "$(dirname "$0")"
mkdir -p build
for tool in Sprites Poses Preview; do
    swiftc Sources/{Chase,Tabby,Touch,Kitten}.swift "Tools/$tool.swift" -o "build/$tool"
    "build/$tool"
done
