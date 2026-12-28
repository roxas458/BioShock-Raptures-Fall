"""One local ENet test. Hold datagrams for 85 ms each way and lose every 40th."""
import asyncio
import signal

HOST = ("127.0.0.1", 24558)
TEST = ("127.0.0.1", 24559)


class Link(asyncio.DatagramProtocol):
    def __init__(self, loop, forward):
        self.loop = loop
        self.forward = forward
        self.count = 0

    def connection_made(self, transport):
        self.transport = transport

    def datagram_received(self, data, addr):
        self.count += 1
        if self.count % 40:
            self.loop.call_later(.085, self.forward, data, addr)


async def main():
    loop = asyncio.get_running_loop()
    stop = asyncio.Event()
    loop.add_signal_handler(signal.SIGTERM, stop.set)
    lines = {}
    sockets = []

    async def open_line(client, first):
        def send_back(data, _):
            entry.sendto(data, client)
        outgoing, link = await loop.create_datagram_endpoint(
            lambda: Link(loop, send_back), remote_addr=HOST)
        sockets.append((outgoing, link))
        lines[client] = outgoing
        outgoing.sendto(first)

    def send(data, client):
        if client not in lines and len(lines) < 3:
            lines[client] = None
            loop.create_task(open_line(client, data))
        elif lines.get(client):
            lines[client].sendto(data)

    entry, incoming = await loop.create_datagram_endpoint(
        lambda: Link(loop, send), local_addr=TEST)
    sockets.append((entry, incoming))
    print("READY LOOPBACK", flush=True)
    await stop.wait()
    for sock, _ in sockets:
        sock.close()
    total = sum(link.count for _, link in sockets)
    lost = sum(link.count // 40 for _, link in sockets)
    print(f"LOCAL ENET peer paths={len(lines)} scheduled RTT=170ms dropped={lost}/{total}")
    if len(lines) != 3 or lost == 0:
        raise SystemExit(1)


if __name__ == "__main__":
    asyncio.run(main())
