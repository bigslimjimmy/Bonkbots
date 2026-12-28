#!/usr/bin/env python3
"""Dev only: a pretend GitHub on this machine, for dev/launchtest.sh. Speaks HTTPS with a certificate made on the spot.

  python3 -I dev/fakehub.py DIR

DIR/releases/VERSION/  holds the files of one release (what dev/package.sh made), optionally notes.md and a file called `test` for a test version.
DIR/mode.json          says how to misbehave; read again for every request. Keys, all optional:
  latest   version that is "the latest release" (else the highest finished one)
  api      ok | limit | limit429 | forbidden | error | garbage | huge | nowhere | empty | elsewhere (links to another host) | plain (links to http) | badtag | nolist | silent
  assets   ok | limit (the direct address fails too)
  dl       ok | norange | flip | long | error | silent
  cut      [bytes, times]  hangs up after so many bytes, that many times
  rate     bytes per second
  private  the key that opens the project; without it there is nothing to see, with another one the answer is 401
Writes DIR/port, DIR/ca.pem and DIR/requests.log (one JSON line per request). `github.com`, `api.github.com` and `release-assets.githubusercontent.com`
are told apart by the Host header, as the launcher keeps using the real names.
"""
import http.server, json, os, re, ssl, subprocess, sys, threading, time

top = os.path.abspath(sys.argv[1]); lock = threading.Lock(); cuts = {}; ids = {}
HOSTS = ['api.github.com', 'github.com', 'release-assets.githubusercontent.com']


def certificates():
    def run(*a, stdin=None): subprocess.run(['openssl', *a], check=True, capture_output=True, input=stdin)
    p = lambda n: os.path.join(top, n)
    run('req', '-x509', '-newkey', 'rsa:2048', '-nodes', '-keyout', p('ca.key'), '-out', p('ca.pem'), '-days', '2', '-subj', '/CN=Throwaway test authority', '-addext', 'basicConstraints=critical,CA:TRUE')
    run('req', '-newkey', 'rsa:2048', '-nodes', '-keyout', p('hub.key'), '-out', p('hub.csr'), '-subj', '/CN=github.com')
    open(p('hub.ext'), 'w').write('subjectAltName=' + ','.join('DNS:' + h for h in HOSTS) + '\nbasicConstraints=CA:FALSE\n')
    run('x509', '-req', '-in', p('hub.csr'), '-CA', p('ca.pem'), '-CAkey', p('ca.key'), '-CAcreateserial', '-out', p('hub.pem'), '-days', '2', '-extfile', p('hub.ext'))


def order(v):
    m = re.fullmatch(r'(\d+)\.(\d+)\.(\d+)(?:-([a-z]+)(\d*))?', v); return (int(m[1]), int(m[2]), int(m[3]), ['test', 'beta', 'rc', None].index(m[4]), int(m[5] or 0))


class Hub(http.server.BaseHTTPRequestHandler):
    protocol_version = 'HTTP/1.1'
    def log_message(self, *a): pass

    def answer(self, code, body=b'', head=(), kind='application/json; charset=utf-8'):
        if isinstance(body, (dict, list)): body = json.dumps(body).encode()
        self.send_response(code); self.send_header('Content-Type', kind); self.send_header('Content-Length', str(len(body)))
        for k, v in head: self.send_header(k, v)
        self.end_headers(); self.wfile.write(body)

    def release(self, v, mode):
        d = os.path.join(top, 'releases', v); files = [f for f in sorted(os.listdir(d)) if f not in ('notes.md', 'test')]; base = 'https://github.com/' + self.repo
        if mode.get('api') == 'elsewhere': base = 'https://github.com.evil.example/' + self.repo
        if mode.get('api') == 'plain': base = 'http://github.com/' + self.repo
        if mode.get('api') == 'nolist': files = [f for f in files if f != 'manifest.json']
        notes = os.path.join(d, 'notes.md'); tag = 'spring-party' if mode.get('api') == 'badtag' else 'v' + v
        for f in files: ids.setdefault((v, f), 7000 + len(ids))
        return {'url': f'https://api.github.com/repos/{self.repo}/releases/1', 'html_url': f'{base}/releases/tag/{tag}', 'id': 1, 'tag_name': tag, 'target_commitish': 'main', 'name': tag, 'draft': False, 'immutable': False,
                'prerelease': os.path.exists(os.path.join(d, 'test')), 'published_at': '2026-12-25T12:00:00Z', 'body': open(notes, encoding='utf-8').read() if os.path.exists(notes) else None,
                'assets': [{'name': f, 'state': 'uploaded', 'size': os.path.getsize(os.path.join(d, f)), 'content_type': 'application/octet-stream', 'url': f'https://api.github.com/repos/{self.repo}/releases/assets/{ids[(v, f)]}', 'browser_download_url': f'{base}/releases/download/{tag}/{f}'} for f in files]}

    def do_GET(self):
        host = self.headers.get('Host', '').split(':')[0]; path = self.path.split('?')[0]
        try: mode = json.load(open(os.path.join(top, 'mode.json')))
        except (OSError, ValueError): mode = {}
        with lock: open(os.path.join(top, 'requests.log'), 'a').write(json.dumps({'host': host, 'path': self.path, 'head': dict(self.headers)}) + '\n')
        have = sorted((v for v in os.listdir(os.path.join(top, 'releases'))), key=order); done = [v for v in have if not os.path.exists(os.path.join(top, 'releases', v, 'test'))]
        latest = mode.get('latest') or (done[-1] if done else None); api = mode.get('api', 'ok')
        if host == 'api.github.com':
            m = re.fullmatch(r'/repos/([^/]+/[^/]+)(/releases(?:/latest|/assets/\d+)?)?', path); key = self.headers.get('Authorization')
            if mode.get('private') and key and key != 'Bearer ' + mode['private']: return self.answer(401, {'message': 'Bad credentials', 'status': '401'})
            if mode.get('private') and not key: return self.answer(404, {'message': 'Not Found', 'status': '404'})
            if not m or m[1].lower() != 'some-person/bonk-bots' or api == 'nowhere': return self.answer(404, {'message': 'Not Found', 'status': '404'})
            self.repo = m[1]; limit = [('x-ratelimit-limit', '60')]
            if not m[2]: return self.answer(200, {'full_name': self.repo, 'private': False})
            if '/assets/' in m[2]:
                hit = [k for k, n in ids.items() if n == int(m[2].split('/')[-1])]
                if not hit: return self.answer(404, {'message': 'Not Found', 'status': '404'})
                if self.headers.get('Accept') != 'application/octet-stream': return self.answer(200, {'name': hit[0][1]})
                return self.answer(302, head=[('Location', f'https://release-assets.githubusercontent.com/x/{hit[0][0]}/{hit[0][1]}?sp=r&sig=abc%2Bdef%3D')])
            if api == 'forbidden': return self.answer(403, {'message': 'Resource not accessible by personal access token'}, limit + [('x-ratelimit-remaining', '4999')])
            if api in ('limit', 'limit429'): return self.answer(403 if api == 'limit' else 429, {'message': "API rate limit exceeded for 203.0.113.7."}, limit + [('x-ratelimit-remaining', '0'), ('x-ratelimit-reset', str(int(time.time()) + 1500))])
            if api == 'silent': time.sleep(60); return
            if api == 'error': return self.answer(502, b'<html>Unicorn!</html>', kind='text/html')
            if api == 'garbage': return self.answer(200, b'{"tag_name": "v9.9.9", "assets": [{]')
            if api == 'huge': return self.answer(200, b'[' + b'0,' * 4000000 + b'0]')
            if api == 'empty' or not latest: return self.answer(404, {'message': 'Not Found', 'status': '404'}) if m[2].endswith('latest') else self.answer(200, [])
            body = json.dumps(self.release(latest, mode) if m[2].endswith('latest') else [self.release(v, mode) for v in have]).encode()
            tag = 'W/"%08x"' % (hash(body) & 0xffffffff)
            if self.headers.get('If-None-Match') == tag: return self.answer(304, head=[('ETag', tag)])
            return self.answer(200, body, limit + [('x-ratelimit-remaining', '59'), ('ETag', tag)])
        if host == 'github.com':
            if mode.get('private'): return self.answer(404, b'Not Found', kind='text/plain')
            m = re.fullmatch(r'/([^/]+/[^/]+)/releases/latest/download/([^/]+)', path)
            if m: return self.answer(429) if mode.get('assets') == 'limit' or not latest else self.answer(302, head=[('Location', f'https://github.com/{m[1]}/releases/download/v{latest}/{m[2]}')])
            m = re.fullmatch(r'/([^/]+/[^/]+)/releases/download/v([^/]+)/([^/]+)', path)
            if m and os.path.isfile(os.path.join(top, 'releases', m[2], m[3])): return self.answer(302, head=[('Location', f'https://release-assets.githubusercontent.com/x/{m[2]}/{m[3]}?sp=r&sig=abc%2Bdef%3D')])
            return self.answer(404, b'Not Found', kind='text/plain')
        if host == 'release-assets.githubusercontent.com':
            m = re.fullmatch(r'/x/([^/]+)/([^/]+)', path); return self.send(os.path.join(top, 'releases', m[1], m[2]), mode)
        self.answer(421)

    def send(self, path, mode):
        body = open(path, 'rb').read(); big = path.endswith('.zip'); dl = mode.get('dl', 'ok') if big else 'ok'; start = 0; code = 200; head = [('Accept-Ranges', 'bytes')]
        if dl == 'error': return self.answer(503, b'busy', kind='text/plain')
        if dl == 'silent': time.sleep(60); return
        if dl == 'flip': body = body[:len(body) // 2] + bytes([body[len(body) // 2] ^ 1]) + body[len(body) // 2 + 1:]
        if dl == 'long': body += b'x' * 100000
        r = re.fullmatch(r'bytes=(\d+)-', self.headers.get('Range', ''))
        if r and dl != 'norange':
            start = int(r[1])
            if start >= len(body): return self.answer(416, head=[('Content-Range', f'bytes */{len(body)}')])
            code = 206; head.append(('Content-Range', f'bytes {start}-{len(body) - 1}/{len(body)}'))
        body = body[start:]; stop = len(body)
        if big and mode.get('cut'):
            n, times = mode['cut']
            with lock:
                if cuts.get(json.dumps(mode), 0) < times: cuts[json.dumps(mode)] = cuts.get(json.dumps(mode), 0) + 1; stop = min(n, stop)
        self.send_response(code); self.send_header('Content-Type', 'application/octet-stream'); self.send_header('Content-Length', str(len(body)))
        for k, v in head: self.send_header(k, v)
        self.end_headers(); rate = mode.get('rate', 0) if big else 0
        for i in range(0, stop, 65536):
            try: self.wfile.write(body[i:min(i + 65536, stop)])
            except OSError: return
            if rate: self.wfile.flush(); time.sleep(65536 / rate)
        if stop < len(body): self.wfile.flush(); self.connection.close(); self.close_connection = True


class Server(http.server.ThreadingHTTPServer):
    daemon_threads = True
    def handle_error(self, *a): pass # people hanging up on us is the point
    def finish_request(self, sock, addr): super().finish_request(ctx.wrap_socket(sock, server_side=True), addr) # in the thread: a slow handshake holds up nobody


os.makedirs(os.path.join(top, 'releases'), exist_ok=True)
if not os.path.exists(os.path.join(top, 'hub.pem')): certificates()
ctx = ssl.SSLContext(ssl.PROTOCOL_TLS_SERVER); ctx.load_cert_chain(os.path.join(top, 'hub.pem'), os.path.join(top, 'hub.key'))
s = Server(('127.0.0.1', 0), Hub)
open(os.path.join(top, 'port.new'), 'w').write(str(s.server_address[1])); os.replace(os.path.join(top, 'port.new'), os.path.join(top, 'port')); s.serve_forever()
