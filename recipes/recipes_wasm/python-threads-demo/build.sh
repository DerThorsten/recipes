#!/bin/bash
set -euo pipefail

if [[ "${EM_FORGE_THREADS:-0}" != "1" ]]; then
    echo "python-threads-demo needs the threads flavour of the compiler (-m variant_threads.yaml)"
    exit 1
fi

# main module with the threaded libpython (same link line as python/build_tests.sh)
# em++: numpy's side modules need libc++ / libc++abi from the main module
STATIC="$PREFIX/lib/python${PY_VER}/static"
FLAGS=(
    -O2
    -I"$PREFIX/include/python${PY_VER}"
    -sMAIN_MODULE=1
    -sMODULARIZE=1
    -sEXPORT_NAME="createModule"
    -sEXPORTED_RUNTIME_METHODS='["FS","ccall"]'
    -sEXPORTED_FUNCTIONS='["_start_python","_python_status"]'
    -sDEFAULT_PTHREAD_STACK_SIZE=4MB
    -sINVOKE_RUN=0
    -sNO_EXIT_RUNTIME=1
    -fwasm-exceptions
    -sSUPPORT_LONGJMP
    -sALLOW_MEMORY_GROWTH=1
    -sSTACK_SIZE=32mb
    -sINITIAL_MEMORY=256MB
    -sMAXIMUM_MEMORY=4GB
    -pthread
    -sPTHREAD_POOL_SIZE=8
    -sPTHREAD_POOL_SIZE_STRICT=0
    test_main.cpp
    "$STATIC/libexpat.a" "$STATIC/libmpdec.a"
    "$STATIC/libHacl_Hash_BLAKE2.a" "$STATIC/libHacl_Hash_MD5.a" "$STATIC/libHacl_Hash_SHA1.a"
    "$STATIC/libHacl_Hash_SHA2.a" "$STATIC/libHacl_Hash_SHA3.a"
    "$PREFIX/lib/libbz2.a" "$PREFIX/lib/libz.a" "$PREFIX/lib/libsqlite3.a" "$PREFIX/lib/libffi.a"
    "$PREFIX/lib/libzstd.a" "$PREFIX/lib/libssl.a" "$PREFIX/lib/libcrypto.a" "$PREFIX/lib/liblzma.a"
    "$PREFIX/lib/libpython${PY_VER}.a"
)

# --- node --------------------------------------------------------------------
em++ "${FLAGS[@]}" -o test_main.js
cp "$RECIPE_DIR/demo.mjs" "$RECIPE_DIR/demo.py" .
node demo.mjs

# --- browser: a static site (python stdlib, numpy and regex preloaded) --------
SITE="$PREFIX/share/python-threads-demo"
mkdir -p "$SITE"
cp "$RECIPE_DIR"/web/* "$RECIPE_DIR/demo.py" "$SITE/"
em++ "${FLAGS[@]}" \
    -sENVIRONMENT=web,worker \
    --preload-file "$PREFIX/lib/python${PY_VER}@/lib/python${PY_VER}" \
    --exclude-file "*__pycache__*" \
    --exclude-file "*.a" \
    --exclude-file "*/lib/python${PY_VER}/test/*" \
    --exclude-file "*/lib/python${PY_VER}/idlelib/*" \
    --exclude-file "*/lib/python${PY_VER}/tkinter/*" \
    --exclude-file "*/lib/python${PY_VER}/turtledemo/*" \
    --exclude-file "*/site-packages/numpy/*/tests/*" \
    -o "$SITE/python.js"
