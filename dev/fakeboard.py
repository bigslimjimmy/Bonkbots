"""A pretend notice board (what src/meet.gd uses of ntfy.sh) for dev/nettest.sh. Usage: fakeboard.py IP PORT"""
import json, sys, threading, time, uuid
from http.server import BaseHTTPRequestHandler, ThreadingHTTPServer
pages, news = {}, threading.Condition()
class H(BaseHTTPRequestHandler):
    protocol_version = "HTTP/1.1"
    def log_message(self, *a): pass
    def say(self, d): b = (json.dumps(d) + "\n").encode(); self.wfile.write(b"%x\r\n%s\r\n" % (len(b), b)); self.wfile.flush()
    def do_POST(self):
        t = self.path.strip("/"); m = {"id": uuid.uuid4().hex[:12], "time": int(time.time()), "event": "message", "topic": t, "message": self.rfile.read(int(self.headers["Content-Length"])).decode()}
        with news: pages.setdefault(t, []).append(m); news.notify_all()
        b = json.dumps(m).encode(); self.send_response(200); self.send_header("Content-Length", str(len(b))); self.end_headers(); self.wfile.write(b)
    def do_GET(self):
        t = self.path.strip("/").split("/")[0]; self.send_response(200); self.send_header("Transfer-Encoding", "chunked"); self.end_headers(); self.say({"id": "x", "time": int(time.time()), "event": "open", "topic": t}); at = 0
        try:
            while True:
                with news:
                    while len(pages.get(t, [])) <= at: news.wait(20)
                    l = pages[t][at:]; at += len(l)
                for m in l:
                    if m["time"] > time.time() - 60: self.say(m)
        except OSError: pass
ThreadingHTTPServer((sys.argv[1], int(sys.argv[2])), H).serve_forever()
