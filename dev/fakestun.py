"""Answers STUN binding requests for dev/nettest.sh. Usage: fakestun.py IP..."""
import socket, struct, select, sys
socks = []
for ip in sys.argv[1:]:
    s = socket.socket(socket.AF_INET, socket.SOCK_DGRAM); s.bind((ip, 3478)); socks.append(s)
while True:
    for s in select.select(socks, [], [])[0]:
        d, a = s.recvfrom(600)
        if len(d) < 20 or d[:2] != b"\0\1": continue
        x = bytes(p ^ q for p, q in zip(socket.inet_aton(a[0]), b"\x21\x12\xa4\x42"))
        body = struct.pack("!HHBBH", 0x20, 8, 0, 1, a[1] ^ 0x2112) + x
        s.sendto(struct.pack("!HH", 0x101, len(body)) + d[4:20] + body, a)
