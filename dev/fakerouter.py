#!/usr/bin/env python3
"""Dev only, for dev/nettest.sh: the part of a home router that opens doors on request (UPnP). Usage: fakerouter.py LAN-IP OUTSIDE-IP LOGFILE [ADDRESS-TO-CLAIM]
Doors are nftables rules, so what comes through them really comes through. With ADDRESS-TO-CLAIM it says that's its outside address, as a router behind a carrier's own does."""
import http.server, re, socket, struct, subprocess, sys, threading
lan, wan, logfile = sys.argv[1:4]; claim = sys.argv[4] if len(sys.argv) > 4 else wan; T = 'urn:schemas-upnp-org:service:WANIPConnection:1'; doors = {}
def log(s): open(logfile, 'a').write(s + '\n')
subprocess.run(['nft', '-f', '-'], input=b'table ip u {\n chain d { type nat hook prerouting priority -100; }\n}\ninsert rule ip t f ct status dnat accept\n', check=True)
DESC = f'''<?xml version="1.0"?><root xmlns="urn:schemas-upnp-org:device-1-0"><specVersion><major>1</major><minor>0</minor></specVersion><device><deviceType>urn:schemas-upnp-org:device:InternetGatewayDevice:1</deviceType><friendlyName>pretend</friendlyName><UDN>uuid:1</UDN>
<deviceList><device><deviceType>urn:schemas-upnp-org:device:WANDevice:1</deviceType><UDN>uuid:2</UDN><serviceList><service><serviceType>urn:schemas-upnp-org:service:WANCommonInterfaceConfig:1</serviceType><serviceId>urn:upnp-org:serviceId:WANCommonIFC1</serviceId><controlURL>/w</controlURL><eventSubURL>/f</eventSubURL><SCPDURL>/w.xml</SCPDURL></service></serviceList><deviceList><device><deviceType>urn:schemas-upnp-org:device:WANConnectionDevice:1</deviceType><UDN>uuid:3</UDN>
<serviceList><service><serviceType>{T}</serviceType><serviceId>urn:upnp-org:serviceId:WANIPConn1</serviceId><controlURL>/c</controlURL><eventSubURL>/e</eventSubURL><SCPDURL>/s.xml</SCPDURL></service></serviceList></device></deviceList></device></deviceList></device></root>'''
class H(http.server.BaseHTTPRequestHandler):
    protocol_version = 'HTTP/1.1'
    def log_message(self, *a): pass
    def out(self, code, body): b = body.encode(); self.send_response(code); self.send_header('Content-Type', 'text/xml'); self.send_header('Content-Length', str(len(b))); self.end_headers(); self.wfile.write(b)
    def do_GET(self): self.out(200, DESC)
    def do_POST(self):
        body = self.rfile.read(int(self.headers.get('Content-Length', 0))).decode(); what = self.headers.get('SOAPAction', '').strip('"').split('#')[-1]
        g = lambda k: (re.search(f'<{k}[^>]*>([^<]*)<', body) or [None, ''])[1]; r = ''
        if what == 'GetExternalIPAddress': r = f'<NewExternalIPAddress>{claim}</NewExternalIPAddress>'
        elif what == 'GetStatusInfo': r = '<NewConnectionStatus>Connected</NewConnectionStatus><NewLastConnectionError>ERROR_NONE</NewLastConnectionError><NewUptime>1000</NewUptime>'
        elif what == 'AddPortMapping':
            p = int(g('NewExternalPort')); q = int(g('NewInternalPort')); c = g('NewInternalClient'); doors[p] = (c, q); log(f'open {p} to {c}:{q} {g("NewProtocol")} for {g("NewLeaseDuration")} s ({g("NewPortMappingDescription")})')
            subprocess.run(['nft', 'add', 'rule', 'ip', 'u', 'd', 'iifname', 'wan', 'udp', 'dport', str(p), 'dnat', 'to', f'{c}:{q}'], check=True)
        elif what == 'DeletePortMapping': doors.pop(int(g('NewExternalPort')), None); log(f'shut {g("NewExternalPort")}'); subprocess.run(['nft', 'flush', 'chain', 'ip', 'u', 'd'], check=True)
        else: self.out(500, 'no'); return
        self.out(200, f'<?xml version="1.0"?><s:Envelope xmlns:s="http://schemas.xmlsoap.org/soap/envelope/"><s:Body><u:{what}Response xmlns:u="{T}">{r}</u:{what}Response></s:Body></s:Envelope>')
threading.Thread(target=http.server.ThreadingHTTPServer((lan, 5000), H).serve_forever, daemon=True).start()
s = socket.socket(socket.AF_INET, socket.SOCK_DGRAM); s.setsockopt(socket.SOL_SOCKET, socket.SO_REUSEADDR, 1); s.bind(('', 1900)); s.setsockopt(socket.IPPROTO_IP, socket.IP_ADD_MEMBERSHIP, struct.pack('4s4s', socket.inet_aton('239.255.255.250'), socket.inet_aton(lan)))
while True:
    b, a = s.recvfrom(2000); st = (re.search(rb'(?i)\r\nST: *([^\r]*)', b) or [b'', b''])[1].decode()
    if b.startswith(b'M-SEARCH') and 'InternetGatewayDevice' in st: s.sendto(f'HTTP/1.1 200 OK\r\nCACHE-CONTROL: max-age=120\r\nST: {st}\r\nUSN: uuid:1::{st}\r\nEXT:\r\nSERVER: pretend\r\nLOCATION: http://{lan}:5000/d.xml\r\n\r\n'.encode(), a)
