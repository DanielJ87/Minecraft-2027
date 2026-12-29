"use strict";

const http = require("node:http");
const WebSocket = require("ws");

const MAX_TEXT_LENGTH = 300;
const MAX_MESSAGES_PER_WINDOW = 8;
const RATE_WINDOW_MS = 10_000;

function createChatServer(options = {}) {
  const verifyToken = options.verifyToken;
  if (typeof verifyToken !== "function") {
    throw new Error("createChatServer requires a Firebase ID token verifier");
  }

  const server = http.createServer((req, res) => {
    res.writeHead(200, { "content-type": "application/json" });
    res.end(JSON.stringify({ service: "minecraft-2027-chat", status: "online" }));
  });
  const wss = new WebSocket.Server({ server, maxPayload: 16 * 1024 });
  const rooms = new Map();

  function send(ws, payload) {
    if (ws.readyState === WebSocket.OPEN) ws.send(JSON.stringify(payload));
  }

  function roomMembers(roomId) {
    return rooms.get(roomId) || new Set();
  }

  function removeClient(ws) {
    if (!ws.roomId) return;
    const members = roomMembers(ws.roomId);
    members.delete(ws);
    for (const member of members) {
      send(member, { type: "player_left", uid: ws.uid });
    }
    if (members.size === 0) rooms.delete(ws.roomId);
    ws.roomId = null;
  }

  function isBlocked(receiver, senderUid) {
    return receiver.blockedUids.has(senderUid);
  }

  wss.on("connection", (ws) => {
    ws.isAlive = true;
    ws.authenticated = false;
    ws.rateWindow = Date.now();
    ws.messageCount = 0;
    ws.blockedUids = new Set();

    ws.on("pong", () => { ws.isAlive = true; });
    ws.on("message", async (buffer) => {
      let packet;
      try {
        packet = JSON.parse(buffer.toString("utf8"));
      } catch {
        send(ws, { type: "error", message: "JSON inválido." });
        return;
      }
      if (!packet || typeof packet !== "object" || Array.isArray(packet)) return;

      if (!ws.authenticated) {
        if (packet.type !== "auth" || typeof packet.token !== "string" ||
            typeof packet.room_id !== "string" || packet.room_id.length < 1 ||
            packet.room_id.length > 80) {
          send(ws, { type: "auth_error", reason: "auth_required" });
          ws.close(1008, "authentication required");
          return;
        }
        try {
          const claims = await verifyToken(packet.token);
          if (!claims || typeof claims.uid !== "string" || !claims.uid) throw new Error("invalid uid");
          ws.uid = claims.uid;
          ws.displayName = String(packet.display_name || "Jugador").replace(/[<>]/g, "").slice(0, 24);
          ws.roomId = packet.room_id;
          ws.blockedUids = new Set(Array.isArray(packet.blocked_uids)
            ? packet.blocked_uids.filter((id) => typeof id === "string" && id.length <= 128)
            : []);
          ws.authenticated = true;
          if (!rooms.has(ws.roomId)) rooms.set(ws.roomId, new Set());
          const members = roomMembers(ws.roomId);
          for (const member of members) {
            send(member, { type: "player_joined", uid: ws.uid, display_name: ws.displayName });
            send(ws, { type: "player_joined", uid: member.uid, display_name: member.displayName });
          }
          members.add(ws);
          send(ws, {
            type: "auth_ok",
            uid: ws.uid,
            players: [...members].map((member) => ({ uid: member.uid, display_name: member.displayName }))
          });
        } catch {
          send(ws, { type: "auth_error", reason: "invalid_token" });
          ws.close(1008, "invalid token");
        }
        return;
      }

      if (packet.type === "update_blocks") {
        if (!Array.isArray(packet.blocked_uids) || packet.blocked_uids.length > 500) return;
        ws.blockedUids = new Set(packet.blocked_uids.filter((id) =>
          typeof id === "string" && id.length > 0 && id.length <= 128));
        return;
      }

      if (packet.type === "chat_message") {
        const now = Date.now();
        if (now - ws.rateWindow >= RATE_WINDOW_MS) {
          ws.rateWindow = now;
          ws.messageCount = 0;
        }
        ws.messageCount += 1;
        if (ws.messageCount > MAX_MESSAGES_PER_WINDOW) {
          send(ws, { type: "error", message: "Demasiados mensajes. Esperá un momento." });
          return;
        }
        if (typeof packet.text !== "string") return;
        const text = packet.text.trim();
        if (!text || text.length > MAX_TEXT_LENGTH) {
          send(ws, { type: "error", message: "El mensaje debe tener entre 1 y 300 caracteres." });
          return;
        }
        const payload = {
          type: "chat_message",
          uid: ws.uid,
          display_name: ws.displayName,
          text
        };
        for (const member of roomMembers(ws.roomId)) {
          if (member !== ws && !isBlocked(member, ws.uid) && !ws.blockedUids.has(member.uid)) send(member, payload);
        }
        send(ws, payload);
        return;
      }

      if (packet.type === "voice_signal") {
        if (typeof packet.to !== "string" || !packet.payload ||
            JSON.stringify(packet.payload).length > 8_000) return;
        const target = [...roomMembers(ws.roomId)].find((member) => member.uid === packet.to);
        if (target && !isBlocked(target, ws.uid) && !ws.blockedUids.has(target.uid)) {
          send(target, { type: "voice_signal", from: ws.uid, payload: packet.payload });
        }
      }
    });

    ws.on("close", () => removeClient(ws));
    ws.on("error", () => removeClient(ws));
  });

  const heartbeat = setInterval(() => {
    for (const ws of wss.clients) {
      if (!ws.isAlive) {
        ws.terminate();
        continue;
      }
      ws.isAlive = false;
      ws.ping();
    }
  }, 30_000);
  heartbeat.unref();

  return {
    server,
    wss,
    rooms,
    async close() {
      clearInterval(heartbeat);
      for (const ws of wss.clients) ws.close();
      await new Promise((resolve) => wss.close(resolve));
      if (server.listening) await new Promise((resolve) => server.close(resolve));
    }
  };
}

function firebaseVerifier() {
  const admin = require("firebase-admin");
  if (!admin.apps.length) admin.initializeApp();
  return (token) => admin.auth().verifyIdToken(token);
}

if (require.main === module) {
  const port = Number(process.env.PORT || 8080);
  const chat = createChatServer({ verifyToken: firebaseVerifier() });
  chat.server.listen(port, "0.0.0.0", () => {
    process.stdout.write("MINECRAFT-2027 chat listening on " + port + "\n");
  });
}

module.exports = { createChatServer };
