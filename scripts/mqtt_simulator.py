import itertools
import json
import random
import socket
import struct
import time

HOST = "broker.hivemq.com"
PORT = 1883
TOPIC = "netpulse/kyalabut/telemetry"

NODE_PROFILES = [
    {"nodeId": "node-1", "rssi": (-46, -38), "ping": (2, 9), "load": (20, 48), "clients": (7, 12)},
    {"nodeId": "node-2", "rssi": (-62, -52), "ping": (8, 22), "load": (40, 68), "clients": (3, 7)},
    {"nodeId": "node-3", "rssi": (-79, -68), "ping": (55, 110), "load": (65, 92), "clients": (2, 5)},
    {"nodeId": "node-4", "rssi": (-70, -58), "ping": (14, 35), "load": (15, 42), "clients": (1, 4)},
]


def encode_varint(n: int) -> bytes:
    out = bytearray()
    while True:
        byte = n % 128
        n //= 128
        if n > 0:
            byte |= 0x80
        out.append(byte)
        if n == 0:
            break
    return bytes(out)


def pack_str(s: str) -> bytes:
    data = s.encode("utf-8")
    return struct.pack("!H", len(data)) + data


def build_connect(client_id: str) -> bytes:
    var_header = pack_str("MQTT") + b"\x04\x02" + struct.pack("!H", 60)
    payload = pack_str(client_id)
    body = var_header + payload
    return b"\x10" + encode_varint(len(body)) + body


def build_publish(topic: str, message: str) -> bytes:
    body = pack_str(topic) + message.encode("utf-8")
    return b"\x30" + encode_varint(len(body)) + body


def main() -> None:
    client_id = f"netpulse_sim_{int(time.time())}"
    with socket.create_connection((HOST, PORT), timeout=10) as sock:
        sock.sendall(build_connect(client_id))
        connack = sock.recv(4)
        if len(connack) < 4 or connack[0] != 0x20 or connack[3] != 0x00:
            raise RuntimeError(f"Broker rejected connection: {connack!r}")

        print(f"Connected to {HOST}:{PORT} | Topic: {TOPIC}")
        try:
            for profile in itertools.cycle(NODE_PROFILES):
                payload = json.dumps(
                    {
                        "nodeId": profile["nodeId"],
                        "rssiDbm": random.randint(*profile["rssi"]),
                        "pingMs": random.randint(*profile["ping"]),
                        "channelLoad": random.randint(*profile["load"]),
                        "clientsCount": random.randint(*profile["clients"]),
                    }
                )
                sock.sendall(build_publish(TOPIC, payload))
                print(f"[SENT] {payload}")
                time.sleep(2)
        except KeyboardInterrupt:
            sock.sendall(b"\xe0\x00")
            print("\nDisconnected.")


if __name__ == "__main__":
    main()