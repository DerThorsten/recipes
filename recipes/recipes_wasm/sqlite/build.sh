#!/bin/bash ddd

echo "#!/usr/bin/env bash" > ldconfig
chmod +x ldconfig
export PATH=${PWD}:$PATH


echo "HOST" $HOST
echo "BUILD" $BUILD


# --build makes configure cross-compile, so the build tools (lemon, ...) use
# the native compiler. The bundled config.sub does not know arm64-apple-*.
emconfigure  ./configure --prefix=${PREFIX} \
            --build=${BUILD/arm64-apple/aarch64-apple} \
            --host=none \
            --disable-threadsafe \
            --disable-shared \
            --disable-static-shell \
            --disable-dependency-tracking \
            --disable-tcl \
            CFLAGS="${CFLAGS} -DSQLITE_ENABLE_COLUMN_METADATA=1 -I${PREFIX}/include -fPIC  -sUSE_PTHREADS=0"
            LDFLAGS="${LDFLAGS} -L${PREFIX}/lib  -sUSE_PTHREADS=0" \
            CPPFLAGS="-DSQLITE_OMIT_POPEN"; \


emmake make -j${CPU_COUNT} ${VERBOSE_AT}
emmake make install

