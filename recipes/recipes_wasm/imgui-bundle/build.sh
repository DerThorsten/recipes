#!/bin/bash
set -e

# nanobind from the build env
NANOBIND_CMAKE_DIR=$(python -m nanobind --cmake_dir)
CMAKE_ARGS="${CMAKE_ARGS} -Dnanobind_DIR=${NANOBIND_CMAKE_DIR}"

# the sdist contains all submodules
CMAKE_ARGS="${CMAKE_ARGS} -DIMGUI_BUNDLE_AUTO_CLONE_SUBMODULES=OFF"
# SDL2 / html5 / GL come from the pyjs runtime (main module), no pthreads, no
# test engine (patches/0001-*)
CMAKE_ARGS="${CMAKE_ARGS} -DIMGUI_BUNDLE_SDL2_IN_MAIN_MODULE=ON"
# immvision needs OpenCV
CMAKE_ARGS="${CMAKE_ARGS} -DIMGUI_BUNDLE_WITH_IMMVISION=OFF"

# imgui-bundle-slim: only imgui, hello_imgui, immapp, implot (+ the icon fonts);
# set by the output in recipe.yaml
if [[ "${IMGUI_BUNDLE_SLIM}" == "1" ]]; then
    for lib in IMGUI_NODE_EDITOR IMPLOT3D IMANIM MICROTEX IMGUI_RICH_MD NANOVG \
               IMGUIZMO IMGUI_TEX_INSPECT IMGUI_EXPLORER_LIB IMFILEDIALOG; do
        CMAKE_ARGS="${CMAKE_ARGS} -DIMGUI_BUNDLE_WITH_${lib}=OFF"
    done
    # no demos / demo assets / LaTeX fonts in the package (as imgui_bundle's
    # slim pyodide wheel)
    export IMGUI_BUNDLE_SLIM_PYODIDE_WHEEL=1
fi

# point FindPython at the (cross) target python
CMAKE_ARGS="${CMAKE_ARGS} -DPython_EXECUTABLE=${PYTHON}"
CMAKE_ARGS="${CMAKE_ARGS} -DPython_INCLUDE_DIR=${PREFIX}/include/python${PY_VER}"
CMAKE_ARGS="${CMAKE_ARGS} -DPython_LIBRARY=${PREFIX}/lib/libpython${PY_VER}.a"

export CMAKE_ARGS

# the extension must be an emscripten side module (with a dylink section):
# imgui_bundle's CMake does not add it (pyodide-build passes it via LDFLAGS),
# without it the .so is a plain wasm module python cannot load
export LDFLAGS="${LDFLAGS} -sSIDE_MODULE=1"

# without CONDA_BUILD: imgui_bundle would switch to "system libraries" mode
# (imgui_bundle_conda.cmake: plutosvg, ... from conda packages, which
# emscripten-forge does not have); this way it builds them itself, as in its
# pyodide build
env -u CONDA_BUILD ${PYTHON} -m pip install . --prefix="$PREFIX" --no-deps --no-build-isolation -vv
