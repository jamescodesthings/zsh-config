#!/usr/bin/env python3
"""copy-server: puts a PDF code block on the clipboard from a link click.

md-to-pdf's copylink.lua writes a "copy" link under each shell block as
http://127.0.0.1:8767/copy?b=<base64url of the block>. Preview only follows
http links, and hands them to the browser, which asks this server. It
decodes the text, pipes the exact bytes to pbcopy and returns a short page.
It never runs the text.

It binds 127.0.0.1 only, so nothing reaches it from the network and the text
never leaves the Mac. A request a web page makes (Sec-Fetch-Site other than
"none") is refused, so a site cannot fill the clipboard; a link opened from
Preview arrives with "none". Python standard library only.

Environment: COPY_SERVER_PORT (default 8767; 0 picks a free port and prints
it), COPY_SERVER_PBCOPY (default pbcopy, for tests).
"""
import base64
import html
import os
import subprocess
import sys
from http.server import BaseHTTPRequestHandler, HTTPServer
from urllib.parse import parse_qs, urlsplit

MAX_TEXT = 256 * 1024
PBCOPY = os.environ.get("COPY_SERVER_PBCOPY", "pbcopy")


def decode(b):
    """base64url, padding optional, to bytes; ValueError when it is not."""
    if not b or len(b) > MAX_TEXT * 2:
        raise ValueError("empty or too long")
    if any(c not in "ABCDEFGHIJKLMNOPQRSTUVWXYZabcdefghijklmnopqrstuvwxyz0123456789-_=" for c in b):
        raise ValueError("not base64url")
    b = b.rstrip("=")
    if len(b) % 4 == 1:
        raise ValueError("bad length")
    return base64.urlsafe_b64decode(b + "=" * (-len(b) % 4))


def page(title, body):
    return (
        "<!DOCTYPE html><html><head><meta charset=utf-8><title>%s</title>"
        "<style>body{font:15px -apple-system,sans-serif;background:#011627;color:#d6deeb;"
        "margin:3rem}pre{color:#8093a5;white-space:pre-wrap}</style></head>"
        "<body><p>%s</p><script>setTimeout(function(){window.close()},800)</script>"
        "</body></html>" % (html.escape(title), body)
    ).encode()


class Handler(BaseHTTPRequestHandler):
    server_version = "copy-server"

    def reply(self, code, title, body):
        data = page(title, body)
        self.send_response(code)
        self.send_header("Content-Type", "text/html; charset=utf-8")
        self.send_header("Content-Length", str(len(data)))
        self.send_header("Cache-Control", "no-store")
        self.end_headers()
        self.wfile.write(data)

    def do_GET(self):
        url = urlsplit(self.path)
        if url.path == "/health":
            self.reply(200, "ok", "ok")
            return
        if url.path != "/copy":
            self.reply(404, "not found", "not found")
            return
        site = self.headers.get("Sec-Fetch-Site")
        if site not in (None, "none"):
            self.reply(403, "refused", "refused: only a link opened from outside the browser may copy")
            return
        try:
            text = decode(parse_qs(url.query).get("b", [""])[0])
        except ValueError as e:
            self.reply(400, "bad link", "bad link: %s" % html.escape(str(e)))
            return
        try:
            subprocess.run([PBCOPY], input=text, check=True)
        except (OSError, subprocess.CalledProcessError) as e:
            self.reply(500, "copy failed", "copy failed: %s" % html.escape(str(e)))
            return
        lines = text.count(b"\n") + (0 if text.endswith(b"\n") else 1)
        self.reply(200, "copied", "Copied %d line%s. You can close this tab."
                   % (lines, "" if lines == 1 else "s"))

    def log_message(self, fmt, *args):
        # one line per request on stderr (the launchd log), never the text
        sys.stderr.write("%s %s\n" % (self.log_date_time_string(), self.requestline.split("?")[0]))


def main():
    port = int(os.environ.get("COPY_SERVER_PORT", "8767"))
    srv = HTTPServer(("127.0.0.1", port), Handler)
    print(srv.server_address[1], flush=True)
    srv.serve_forever()


if __name__ == "__main__":
    main()
