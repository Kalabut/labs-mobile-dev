import base64
import copy
import hashlib
import hmac
import json
import secrets
import time
import uuid
from http.server import BaseHTTPRequestHandler, ThreadingHTTPServer
from pathlib import Path
from urllib.parse import urlparse

HOST = "0.0.0.0"
PORT = 8000
JWT_SECRET = b"netpulse-lab5-super-secret-key-2026"
JWT_TTL_SECONDS = 60 * 60 * 24 * 7  # 7 days
DB_PATH = Path(__file__).with_name(".netpulse_db.json")

DEFAULT_NODES = [
    {
        "id": "node-1",
        "name": "Головний роутер",
        "location": "Вітальня",
        "ipAddress": "192.168.1.1",
        "rssiDbm": -41,
        "pingMs": 3,
        "channelLoad": 31,
        "clientsCount": 10,
        "status": "online",
    },
    {
        "id": "node-2",
        "name": "Mesh-вузол #1",
        "location": "Робоча зона",
        "ipAddress": "192.168.1.12",
        "rssiDbm": -54,
        "pingMs": 9,
        "channelLoad": 52,
        "clientsCount": 6,
        "status": "online",
    },
    {
        "id": "node-3",
        "name": "Mesh-вузол #2",
        "location": "Спальня",
        "ipAddress": "192.168.1.18",
        "rssiDbm": -76,
        "pingMs": 84,
        "channelLoad": 81,
        "clientsCount": 4,
        "status": "warning",
    },
    {
        "id": "node-4",
        "name": "IoT-шлюз Zigbee",
        "location": "Кухня",
        "ipAddress": "192.168.1.25",
        "rssiDbm": -65,
        "pingMs": 16,
        "channelLoad": 22,
        "clientsCount": 2,
        "status": "online",
    },
]


def _b64url_encode(data: bytes) -> str:
    return base64.urlsafe_b64encode(data).rstrip(b"=").decode("ascii")


def _b64url_decode(raw: str) -> bytes:
    padding = "=" * (-len(raw) % 4)
    return base64.urlsafe_b64decode(raw + padding)


def create_jwt(email: str, name: str) -> str:
    header = _b64url_encode(
        json.dumps({"alg": "HS256", "typ": "JWT"}, separators=(",", ":")).encode()
    )
    payload = _b64url_encode(
        json.dumps(
            {
                "sub": email,
                "name": name,
                "iat": int(time.time()),
                "exp": int(time.time()) + JWT_TTL_SECONDS,
            },
            separators=(",", ":"),
        ).encode()
    )
    signing_input = f"{header}.{payload}".encode("ascii")
    signature = _b64url_encode(
        hmac.new(JWT_SECRET, signing_input, hashlib.sha256).digest()
    )
    return f"{header}.{payload}.{signature}"


def verify_jwt(token: str) -> dict | None:
    parts = token.split(".")
    if len(parts) != 3:
        return None
    header_b64, payload_b64, sig_b64 = parts
    signing_input = f"{header_b64}.{payload_b64}".encode("ascii")
    expected_sig = _b64url_encode(
        hmac.new(JWT_SECRET, signing_input, hashlib.sha256).digest()
    )
    if not hmac.compare_digest(sig_b64, expected_sig):
        return None
    try:
        payload = json.loads(_b64url_decode(payload_b64).decode("utf-8"))
    except (ValueError, UnicodeDecodeError):
        return None
    if payload.get("exp", 0) < int(time.time()):
        return None
    return payload


def hash_password(password: str, salt: str | None = None) -> str:
    salt = salt or secrets.token_hex(16)
    digest = hashlib.pbkdf2_hmac(
        "sha256", password.encode("utf-8"), salt.encode("ascii"), 100_000
    ).hex()
    return f"{salt}${digest}"


def verify_password(password: str, stored_hash: str) -> bool:
    if "$" not in stored_hash:
        return False
    salt, _ = stored_hash.split("$", 1)
    return hmac.compare_digest(hash_password(password, salt), stored_hash)


def load_db() -> dict:
    if not DB_PATH.exists():
        return {"users": {}, "nodes": {}}
    return json.loads(DB_PATH.read_text(encoding="utf-8"))


def save_db(db: dict) -> None:
    DB_PATH.write_text(
        json.dumps(db, ensure_ascii=False, indent=2), encoding="utf-8"
    )


class NetPulseApiHandler(BaseHTTPRequestHandler):
    def log_message(self, format: str, *args) -> None:
        return  # custom structured logs below

    def _send_json(self, status: int, body: dict | list) -> None:
        raw = json.dumps(body, ensure_ascii=False).encode("utf-8")
        self.send_response(status)
        self.send_header("Content-Type", "application/json; charset=utf-8")
        self.send_header("Content-Length", str(len(raw)))
        self.send_header("Access-Control-Allow-Origin", "*")
        self.end_headers()
        self.wfile.write(raw)
        print(f"[API] {self.command} {self.path} -> {status}")

    def _read_json(self) -> dict | None:
        length = int(self.headers.get("Content-Length", "0"))
        if length <= 0:
            return {}
        try:
            return json.loads(self.rfile.read(length).decode("utf-8"))
        except (ValueError, UnicodeDecodeError):
            self._send_json(400, {"message": "Некоректний формат JSON"})
            return None

    def _require_auth(self) -> dict | None:
        header = self.headers.get("Authorization", "")
        if not header.startswith("Bearer "):
            self._send_json(401, {"message": "Відсутній JWT-токен авторизації"})
            return None
        payload = verify_jwt(header[7:].strip())
        if payload is None:
            self._send_json(401, {"message": "Недійсний або прострочений JWT-токен"})
            return None
        return payload

    def do_GET(self) -> None:
        parsed = urlparse(self.path)
        path = parsed.path.rstrip("/") or "/"

        if path == "/health":
            self._send_json(200, {"status": "ok"})
            return

        if path == "/auth/me":
            claims = self._require_auth()
            if not claims:
                return
            db = load_db()
            user = db["users"].get(claims["sub"])
            if not user:
                self._send_json(404, {"message": "Користувача не знайдено"})
                return
            self._send_json(
                200, {"user": {"name": user["name"], "email": user["email"]}}
            )
            return

        if path == "/nodes":
            claims = self._require_auth()
            if not claims:
                return
            db = load_db()
            nodes = db["nodes"].get(claims["sub"])
            if nodes is None:
                nodes = copy.deepcopy(DEFAULT_NODES)
                db["nodes"][claims["sub"]] = nodes
                save_db(db)
            self._send_json(200, nodes)
            return

        self._send_json(404, {"message": f"Маршрут {path} не знайдено"})

    def do_POST(self) -> None:
        parsed = urlparse(self.path)
        path = parsed.path.rstrip("/") or "/"
        body = self._read_json()
        if body is None:
            return

        if path == "/auth/register":
            name = str(body.get("name", "")).strip()
            email = str(body.get("email", "")).strip().lower()
            password = str(body.get("password", ""))
            if not name or "@" not in email or len(password) < 8:
                self._send_json(
                    400, {"message": "Невалідні дані реєстрації"}
                )
                return

            db = load_db()
            if email in db["users"]:
                self._send_json(
                    409, {"message": "Користувач із таким email вже існує"}
                )
                return

            db["users"][email] = {
                "name": name,
                "email": email,
                "passwordHash": hash_password(password),
            }
            db["nodes"][email] = copy.deepcopy(DEFAULT_NODES)
            save_db(db)

            token = create_jwt(email, name)
            self._send_json(
                201, {"token": token, "user": {"name": name, "email": email}}
            )
            return

        if path == "/auth/login":
            email = str(body.get("email", "")).strip().lower()
            password = str(body.get("password", ""))
            db = load_db()
            user = db["users"].get(email)
            if not user or not verify_password(password, user["passwordHash"]):
                self._send_json(
                    401, {"message": "Невірна електронна пошта або пароль"}
                )
                return

            token = create_jwt(email, user["name"])
            self._send_json(
                200,
                {
                    "token": token,
                    "user": {"name": user["name"], "email": user["email"]},
                },
            )
            return

        if path == "/nodes":
            claims = self._require_auth()
            if not claims:
                return
            db = load_db()
            user_nodes = db["nodes"].setdefault(
                claims["sub"], copy.deepcopy(DEFAULT_NODES)
            )
            node = dict(body)
            node["id"] = str(node.get("id") or f"node-{uuid.uuid4().hex[:8]}")
            user_nodes.append(node)
            save_db(db)
            self._send_json(201, node)
            return

        self._send_json(404, {"message": f"Маршрут {path} не знайдено"})

    def do_PUT(self) -> None:
        parsed = urlparse(self.path)
        path = parsed.path.rstrip("/") or "/"
        if not path.startswith("/nodes/"):
            self._send_json(404, {"message": f"Маршрут {path} не знайдено"})
            return

        claims = self._require_auth()
        if not claims:
            return
        body = self._read_json()
        if body is None:
            return

        node_id = path.split("/nodes/", 1)[1]
        db = load_db()
        user_nodes = db["nodes"].get(claims["sub"], [])
        for idx, existing in enumerate(user_nodes):
            if existing.get("id") == node_id:
                updated = dict(body)
                updated["id"] = node_id
                user_nodes[idx] = updated
                save_db(db)
                self._send_json(200, updated)
                return

        self._send_json(404, {"message": f"Вузол {node_id} не знайдено"})

    def do_DELETE(self) -> None:
        parsed = urlparse(self.path)
        path = parsed.path.rstrip("/") or "/"
        if not path.startswith("/nodes/"):
            self._send_json(404, {"message": f"Маршрут {path} не знайдено"})
            return

        claims = self._require_auth()
        if not claims:
            return

        node_id = path.split("/nodes/", 1)[1]
        db = load_db()
        user_nodes = db["nodes"].get(claims["sub"], [])
        filtered = [n for n in user_nodes if n.get("id") != node_id]
        if len(filtered) == len(user_nodes):
            self._send_json(404, {"message": f"Вузол {node_id} не знайдено"})
            return

        db["nodes"][claims["sub"]] = filtered
        save_db(db)
        self._send_json(200, {"deleted": node_id})


def main() -> None:
    server = ThreadingHTTPServer((HOST, PORT), NetPulseApiHandler)
    print(f"NetPulse REST API running on http://{HOST}:{PORT}")
    print("Emulator URL: http://10.0.2.2:8000 | DB:", DB_PATH)
    try:
        server.serve_forever()
    except KeyboardInterrupt:
        print("\nServer stopped.")
        server.server_close()


if __name__ == "__main__":
    main()