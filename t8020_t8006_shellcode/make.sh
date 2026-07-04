#!/bin/bash

set -e

if [[ ! -n $TARGET ]]; then
    echo "no TARGET specified!"; exit;
fi

mkdir -p build

OUTPUT_NAME=${OUTPUT_NAME:-shellcode_$TARGET}

EXTRA_CFLAGS=()
if [[ "${TRAMPOLINE_PRESERVE:-0}" == "1" ]]; then
    EXTRA_CFLAGS+=("-DTRAMPOLINE_PRESERVE=1")
fi

clang -arch arm64 "${EXTRA_CFLAGS[@]}" start.S -Wl,-segalign,0x10 -Wl,-preload -nostdlib -Itargets/$TARGET -o "build/$OUTPUT_NAME.o"

vmacho -f "build/$OUTPUT_NAME.o" "build/$OUTPUT_NAME.bin"

echo -n "const " > "../resources/$OUTPUT_NAME.h"
xxd -i -n "$OUTPUT_NAME" "build/$OUTPUT_NAME.bin" >> "../resources/$OUTPUT_NAME.h"
