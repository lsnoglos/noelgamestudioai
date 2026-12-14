"""Test our own local export with a real WebGL context and press New Game."""
import functools
import http.server
import pathlib
import sys
import threading
from playwright.sync_api import sync_playwright

folder = pathlib.Path(sys.argv[1]).resolve()
platformer = len(sys.argv) > 3 and sys.argv[3] == "2D"
expected = "Noel runtime | Noel Adventure | 234" if platformer else "Noel runtime | Bosque abandonado | 469"
area = "Noel play | Bosque de la aventura" if platformer else "Noel play | El vado"
move = "d" if platformer else "w"
race = len(sys.argv) > 3 and sys.argv[3] == "Race"
if race:
    expected = "Noel runtime | Noel Racing"
    area = "Noel play | Ciudad | Carreras"
    move = "a"
handler = functools.partial(http.server.SimpleHTTPRequestHandler, directory=str(folder))
with http.server.ThreadingHTTPServer(("127.0.0.1", 0), handler) as httpd:
    threading.Thread(target=httpd.serve_forever,daemon=True).start()
    with sync_playwright() as p:
        browser=p.chromium.launch(executable_path=sys.argv[2],args=["--use-gl=angle","--use-angle=swiftshader","--enable-unsafe-swiftshader"])
        page=browser.new_page(viewport={"width":540,"height":960} if race else {"width":1280,"height":720})
        page.on("pageerror",lambda e: print("ERROR",e))
        page.on("console",lambda e: print(e.type,e.text[:250]))
        with page.expect_console_message(predicate=lambda msg:expected in msg.text, timeout=90000):
            page.goto(f"http://127.0.0.1:{httpd.server_port}/")
        page.wait_for_timeout(1800)
        with page.expect_console_message(predicate=lambda msg:area in msg.text,timeout=30000):
            if race:
                page.mouse.click(150,688)  # Continuar
            else:
                page.mouse.click(640,438)
        page.keyboard.down(move)
        page.wait_for_timeout(900)
        page.keyboard.up(move)
        browser.close()
    httpd.shutdown()
