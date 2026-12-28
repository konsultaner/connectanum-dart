#!/usr/bin/env python3
"""Diagnose Flutter web loader support without publishing Chrome output."""
from http.server import BaseHTTPRequestHandler, ThreadingHTTPServer
import os
import re
import subprocess
import tempfile
import time


# Mirror the WebGL and GC checks in Flutter's flutter_js/browser_environment.js.
PAGE = b"""<!doctype html><body><script>
const canvas = document.createElement('canvas');
canvas.width = canvas.height = 1;
const gl = canvas.getContext('webgl2') ? 2 : canvas.getContext('webgl') ? 1 : 0;
const gc = WebAssembly.validate(new Uint8Array([0,97,115,109,1,0,0,0,1,5,1,95,1,120,0]));
fetch('/result/' + gl + '/' + Number(gc));
</script></body>"""


class Handler(BaseHTTPRequestHandler):
    def log_message(self, *args):
        pass

    def do_GET(self):
        result = re.fullmatch(r'/result/([012])/([01])', self.path)
        if self.path == '/':
            self.send_response(200)
            self.send_header('Content-Type', 'text/html')
            self.end_headers()
            self.wfile.write(PAGE)
        else:
            self.send_response(204 if result else 404)
            self.end_headers()
            if result:
                self.server.result = f'WebGL={result[1]} WasmGC={result[2]}'


def probe(chrome):
    with ThreadingHTTPServer(('127.0.0.1', 0), Handler) as server, \
            tempfile.TemporaryDirectory() as directory:
        server.timeout = 0.1
        server.result = None
        with subprocess.Popen(
            [chrome, '--headless', '--disable-extensions', '--no-first-run',
             '--disable-search-engine-choice-screen', '--disable-background-networking',
             '--user-data-dir=' + directory, f'http://127.0.0.1:{server.server_port}/'],
            stdout=subprocess.DEVNULL, stderr=subprocess.DEVNULL, start_new_session=True,
        ) as process:
            try:
                deadline = time.monotonic() + 10
                while not server.result and time.monotonic() < deadline:
                    if process.poll() is not None:
                        return 'browser-error'
                    server.handle_request()
                return server.result or 'timeout'
            finally:
                if process.poll() is None:
                    process.terminate()
                    try:
                        process.wait(timeout=2)
                    except subprocess.TimeoutExpired:
                        process.kill()


def main():
    try:
        status = probe(os.environ['CHROME_EXECUTABLE'])
    except (OSError, KeyError):
        status = 'unavailable'
    # Never substitute a capability check for running the actual WASM suite.
    print('Flutter WASM startup probe:', status)


if __name__ == '__main__':
    main()
