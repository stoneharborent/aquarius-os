#!/usr/bin/python3 -I
"""A pretend Drive, for the checks of Miracle Drive's part in the background.

    pretend-drive.py PORT FOLDER

It knows one account and keeps everything in memory: a film with one file in it. What
arrives here is also written into FOLDER, so that a check can look at it. It can do just
enough for a computer to sign in, get that file and send one of its own.
"""
import base64
import hashlib
import http.server
import json
import pathlib
import re
import struct
import sys
import uuid

PORT, ARRIVED = int(sys.argv[1]), pathlib.Path(sys.argv[2])
EMAIL, PASSWORD = "mara@example.com", "a-good-password"
ADDRESS = f"http://127.0.0.1:{PORT}"
WHEN = "2026-12-29T12:00:00.000Z"
nodes, versions = {}, {}


def add(name, parent=None, data=None):
    node = {"id": str(uuid.uuid4()), "parentId": parent, "kind": "folder" if data is None else "file", "name": name,
            "sizeBytes": 0, "proxyExt": None, "lease": None, "currentVersionId": None,
            "createdAt": WHEN, "updatedAt": WHEN, "modifiedAt": None}
    nodes[node["id"]] = node
    if data is not None:
        make_current(announce(node, len(data)), data)
    return node


def announce(node, size):
    version = str(uuid.uuid4())
    versions[version] = {"node": node, "size": size, "data": b""}
    return version


def make_current(version, data=None):
    it = versions[version]
    it["data"] = data if data is not None else it["data"]
    it["node"].update(currentVersionId=version, sizeBytes=len(it["data"]), modifiedAt=WHEN)


def pieces(version, link):
    size = versions[version]["size"]
    return [{"idx": 0, "offset": 0, "sizeBytes": size, link: f"{ADDRESS}/bytes/{version}"}]


class Drive(http.server.BaseHTTPRequestHandler):
    protocol_version = "HTTP/1.1"

    def log_message(self, *_):
        pass

    def answer(self, status, body=b"", kind="application/octet-stream"):
        self.send_response(status)
        self.send_header("Content-Type", kind)
        self.send_header("Content-Length", str(len(body)))
        self.end_headers()
        self.wfile.write(body)

    def say(self, body, status=200):
        self.answer(status, json.dumps(body).encode(), "application/json")

    def stream(self):
        """Says hello, and then nothing more until the computer hangs up."""
        key = self.headers["Sec-WebSocket-Key"] + "258EAFA5-E914-47DA-95CA-C5AB0DC85B11"
        self.send_response(101)
        self.send_header("Upgrade", "websocket")
        self.send_header("Connection", "Upgrade")
        self.send_header("Sec-WebSocket-Accept", base64.b64encode(hashlib.sha1(key.encode()).digest()).decode())
        self.end_headers()
        hello = json.dumps({"type": "hello", "cursor": "0", "deviceId": None}).encode()
        self.wfile.write(struct.pack("BB", 0x81, len(hello)) + hello)
        self.rfile.read(1)
        self.close_connection = True

    def handle_one(self):
        sent = self.rfile.read(int(self.headers.get("Content-Length") or 0))
        path, _, query = self.path.partition("?")
        what = f"{self.command} {path}"
        if what == "GET /health":
            return self.say({"service": "aquarius-drive", "name": "pretend"})
        if what == "POST /auth/login":
            asked = json.loads(sent)
            if (asked["email"], asked["password"]) != (EMAIL, PASSWORD):
                return self.say({"error": "invalid credentials"}, 401)
            return self.say({"token": "pretend", "deviceId": str(uuid.uuid4())})
        if version := re.fullmatch(r"/bytes/(.+)", path):
            if self.command == "PUT":
                versions[version[1]]["data"] = sent
                return self.answer(200)
            return self.answer(200, versions[version[1]]["data"])
        if self.headers.get("Authorization") != "Bearer pretend":
            return self.say({"error": "sign in first"}, 401)
        if what == "GET /changes/stream":
            return self.stream()
        if what == "GET /changes/cursor":
            return self.say({"cursor": "0"})
        if what == "GET /changes":
            roots = [n["id"] for n in nodes.values() if n["parentId"] is None]
            return self.say({"changes": [], "cursor": "0", "hasMore": False, "roots": roots, "showsEnds": True})
        if what == "GET /nodes":
            return self.say([n for n in nodes.values() if (n["parentId"] or "") == query.removeprefix("parentId=")])
        if (node := re.fullmatch(r"GET /nodes/([^/]+)(/.*download)?", what)) and node[1] in nodes:
            node, wants_bytes = nodes[node[1]], node[2]
            if not wants_bytes:
                return self.say(node)
            version = node["currentVersionId"]
            return self.say({"versionId": version, "modifiedAt": WHEN, "kind": "original", "ext": "txt",
                             "sizeBytes": node["sizeBytes"], "chunks": pieces(version, "downloadUrl")})
        if what == "POST /uploads/begin":
            asked = json.loads(sent)
            version = announce(add(asked["name"], asked["parentId"], b""), asked["sizeBytes"])
            return self.say({"nodeId": versions[version]["node"]["id"], "versionId": version, "representationId": version,
                             "chunks": pieces(version, "uploadUrl")})
        if done := re.fullmatch(r"POST /uploads/reps/([^/]+)/(chunks/0/complete|finalize)", what):
            if done[2] == "finalize":
                make_current(done[1])
                it = versions[done[1]]
                (ARRIVED / it["node"]["name"]).write_bytes(it["data"])
            return self.say({})
        if what in ("GET /asks", "GET /links", "GET /devices"):
            return self.say([])
        return self.say({"error": f"this pretend Drive doesn't know {what}"}, 404)

    do_GET = do_POST = do_PUT = do_DELETE = do_PATCH = handle_one


film = add("Dawn")
add("notes.txt", film["id"], b"first light at 6:41\n")
ARRIVED.mkdir(parents=True, exist_ok=True)
http.server.ThreadingHTTPServer(("127.0.0.1", PORT), Drive).serve_forever()
