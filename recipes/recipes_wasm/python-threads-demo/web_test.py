"""Runs the demo site in headless chromium (playwright).

The server sends NO COOP / COEP headers, like GitHub Pages: cross-origin
isolation has to come from coi-serviceworker.js.
"""

import functools
import http.server
import os
import sys
import threading

from playwright.sync_api import sync_playwright

site = os.path.join(os.environ["PREFIX"], "share", "python-threads-demo")
handler = functools.partial(http.server.SimpleHTTPRequestHandler, directory=site)
handler.log_message = lambda *args: None
server = http.server.ThreadingHTTPServer(("127.0.0.1", 0), handler)
threading.Thread(target=server.serve_forever, daemon=True).start()

with sync_playwright() as p:
    browser = p.chromium.launch(headless=True)
    page = browser.new_page()
    page.on("console", lambda msg: print(f"  [console] {msg.text}", flush=True))
    page.on("pageerror", lambda err: print(f"  [page error] {err}", flush=True))
    page.goto(f"http://127.0.0.1:{server.server_address[1]}/index.html")
    # the service worker reloads the page once
    page.wait_for_function("() => globalThis.crossOriginIsolated === true", timeout=60_000)
    page.wait_for_selector("#run:not([disabled])", timeout=60_000)
    page.click("#run")
    page.wait_for_selector("body[data-done]", timeout=300_000)
    output = page.inner_text("#out")
    print(output, flush=True)
    browser.close()

server.shutdown()
sys.exit(0 if "python threads demo: ok" in output else 1)
