#!/usr/bin/env python3
"""Exercise the harmless marker page through a real local HTTP server."""
from http.server import SimpleHTTPRequestHandler, ThreadingHTTPServer
from pathlib import Path
from threading import Thread
from urllib.request import Request, urlopen
import functools

ROOT = Path(__file__).resolve().parents[1] / "webserver"
MARKER = "WII-DNSPLOIT-VPS-HTTP-001"


class QuietHandler(SimpleHTTPRequestHandler):
    def log_message(self, _format, *_args):
        pass


handler = functools.partial(QuietHandler, directory=str(ROOT))
server = ThreadingHTTPServer(("127.0.0.1", 0), handler)
thread = Thread(target=server.serve_forever, daemon=True)
thread.start()

try:
    url = f"http://127.0.0.1:{server.server_port}/"
    request = Request(url, headers={"Host": "controlled.example"})
    with urlopen(request, timeout=5) as response:
        body = response.read().decode("utf-8")
        assert response.status == 200, f"unexpected HTTP status: {response.status}"
        assert response.headers.get_content_type() == "text/html", (
            f"unexpected content type: {response.headers.get('Content-Type')}"
        )
        assert MARKER in body, "HTTP response is missing the expected marker"
        assert "HTTP delivery only" in body, "safety notice is missing"
    print("PASS HTTP smoke test: status 200, text/html, marker and safety notice present")
finally:
    server.shutdown()
    server.server_close()
    thread.join(timeout=5)
