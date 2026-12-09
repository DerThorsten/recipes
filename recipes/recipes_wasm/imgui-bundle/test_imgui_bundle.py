import pytest


def test_import():
    import imgui_bundle
    from imgui_bundle import imgui, hello_imgui, immapp  # noqa: F401

    # emscripten build: run() is patched to be non-blocking
    assert imgui_bundle.__bundle_pyodide__


def test_imgui_context():
    from imgui_bundle import imgui

    ctx = imgui.create_context()
    assert ctx is not None
    imgui.destroy_context(ctx)


def test_hello_imgui_manual_render_setup():
    """SDL2 + WebGL2 from the pyjs runtime: hello_imgui creates its window
    (canvas) and GL context, renders a few frames and tears down. Skips when the
    browser has no WebGL2 (e.g. some headless setups)."""
    import pyjs
    from imgui_bundle import hello_imgui, imgui

    if not pyjs.js.Reflect.has(pyjs.js.globalThis, "document"):
        pytest.skip("SDL2 needs the DOM (main thread)")
    probe = pyjs.js.document.createElement("canvas")
    if probe.getContext("webgl2") is None:
        pytest.skip("no WebGL2")

    canvas = pyjs.js.document.createElement("canvas")
    canvas.id = "canvas"
    pyjs.js.document.body.appendChild(canvas)
    pyjs.set_canvas(canvas)

    frames = []

    def gui():
        frames.append(1)
        imgui.text("hello")

    params = hello_imgui.RunnerParams()
    params.callbacks.show_gui = gui
    params.app_window_params.window_geometry.size = (320, 240)
    hello_imgui.manual_render.setup_from_runner_params(params)
    try:
        for _ in range(3):
            hello_imgui.manual_render.render()
    finally:
        hello_imgui.manual_render.tear_down()
    assert len(frames) >= 1
