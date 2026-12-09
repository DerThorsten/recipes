
# threads flavour: appended to activate.sh when built with wasm_threads == "1".
# EMCC_CFLAGS is passed to every emcc call (compile and link), so every object
# gets the atomics + bulk-memory features that shared memory requires.
if [ -z ${EM_FORGE_THREADS+x} ]; then
    export EM_FORGE_THREADS=1
    export EMCC_CFLAGS="${EMCC_CFLAGS} -pthread"
fi
