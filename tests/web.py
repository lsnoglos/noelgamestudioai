"""Test our own local export with a real WebGL context and press New Game."""
import functools
import http.server
import pathlib
import sys
import threading
from playwright.sync_api import sync_playwright

folder = pathlib.Path(sys.argv[1]).resolve()
handler = functools.partial(http.server.SimpleHTTPRequestHandler, directory=str(folder))
with http.server.ThreadingHTTPServer(("127.0.0.1", 0), handler) as httpd:
    threading.Thread(target=httpd.serve_forever,daemon=True).start()
    with sync_playwright() as p:
        browser=p.chromium.launch(executable_path=sys.argv[2],args=["--use-gl=angle","--use-angle=swiftshader","--enable-unsafe-swiftshader"])
        page=browser.new_page(viewport={"width":1280,"height":720})
        page.on("pageerror",lambda e: print("ERROR",e))
        page.on("console",lambda e: print(e.type,e.text[:250]))
        with page.expect_console_message(predicate=lambda msg:"Noel runtime | Bosque abandonado | 469" in msg.text, timeout=90000):
            page.goto(f"http://127.0.0.1:{httpd.server_port}/")
        page.wait_for_timeout(1800)
        with page.expect_console_message(predicate=lambda msg:"Noel play | El vado" in msg.text,timeout=30000):
            page.mouse.click(640,438)
        page.keyboard.down("w")
        page.wait_for_timeout(900)
        page.keyboard.up("w")
        browser.close()
    httpd.shutdown()
