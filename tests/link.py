"""Loopback-only link simulator for three instances of the local test client."""
import heapq
import random
import selectors
import socket
import time
import signal

server = ("127.0.0.1", 24558)
rng = random.Random(59004)
pending = []
sockets = selectors.DefaultSelector()
clients = {}
count = lost = 0
for i in range(1, 4):
    channel = socket.socket(socket.AF_INET, socket.SOCK_DGRAM)
    channel.bind(("127.0.0.1", 24558 + i))
    sockets.register(channel, selectors.EVENT_READ)

def stop(*_):
    print(f"packets={count} dropped={lost} simulated RTT=170ms jitter=+/-8ms per direction", flush=True)
    raise SystemExit

signal.signal(signal.SIGTERM, stop)
print("LINK READY", flush=True)
while True:
    now = time.monotonic()
    while pending and pending[0][0] <= now:
        _, _, channel, payload, dest = heapq.heappop(pending)
        channel.sendto(payload, dest)
    for key, _ in sockets.select(max(0, pending[0][0]-now) if pending else 0.1):
        channel = key.fileobj
        payload, src = channel.recvfrom(65536)
        if src[0] != "127.0.0.1":
            continue
        if src != server:
            clients[channel] = src
            dest = server
        else:
            dest = clients.get(channel)
        if not dest:
            continue
        count += 1
        if rng.random() < 0.025:
            lost += 1
        else:
            due = time.monotonic() + rng.uniform(.077, .093)
            heapq.heappush(pending, (due, count, channel, payload, dest))
