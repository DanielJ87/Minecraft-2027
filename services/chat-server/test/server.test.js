"use strict";

const test = require("node:test");
const assert = require("node:assert/strict");
const WebSocket = require("ws");
const { createChatServer } = require("../server");

async function setup(t) {
  const app = createChatServer({
    verifyToken: async (token) => {
      if (!token.startsWith("test:")) throw new Error("bad token");
      return { uid: token.slice(5) };
    }
  });
  await new Promise((resolve) => app.server.listen(0, "127.0.0.1", resolve));
  const address = app.server.address();
  t.after(() => app.close());
  return "ws://127.0.0.1:" + address.port;
}

function connect(url, uid, room = "test-room", blocked = []) {
  return new Promise((resolve, reject) => {
    const ws = new WebSocket(url);
    const packets = [];
    ws.on("message", (data) => {
      const packet = JSON.parse(data.toString());
      packets.push(packet);
      if (packet.type === "auth_ok") resolve({ ws, packets });
    });
    ws.on("open", () => ws.send(JSON.stringify({
      type: "auth", token: "test:" + uid, room_id: room,
      display_name: uid, blocked_uids: blocked
    })));
    ws.on("error", reject);
    setTimeout(() => reject(new Error("auth timeout")), 2000).unref();
  });
}

function waitForPacket(client, type, timeout = 1200) {
  const existing = client.packets.find((packet) => packet.type === type);
  if (existing) return Promise.resolve(existing);
  return new Promise((resolve, reject) => {
    const timer = setTimeout(() => reject(new Error("packet timeout: " + type)), timeout);
    const handler = (data) => {
      const packet = JSON.parse(data.toString());
      client.packets.push(packet);
      if (packet.type === type) {
        clearTimeout(timer);
        client.ws.off("message", handler);
        resolve(packet);
      }
    };
    client.ws.on("message", handler);
  });
}

test("only authenticated users can enter a room", async (t) => {
  const url = await setup(t);
  const ws = new WebSocket(url);
  const result = await new Promise((resolve) => {
    ws.on("open", () => ws.send(JSON.stringify({ type: "auth", token: "bad", room_id: "r" })));
    ws.on("message", (data) => resolve(JSON.parse(data.toString())));
  });
  assert.equal(result.type, "auth_error");
  ws.close();
});

test("chat messages are delivered only to members of the same room", async (t) => {
  const url = await setup(t);
  const a = await connect(url, "alice", "room-a");
  const b = await connect(url, "bob", "room-a");
  const c = await connect(url, "carol", "room-b");
  const received = waitForPacket(b, "chat_message");
  a.ws.send(JSON.stringify({ type: "chat_message", text: "Hola equipo" }));
  assert.equal((await received).text, "Hola equipo");
  assert.equal(c.packets.some((packet) => packet.text === "Hola equipo"), false);
  a.ws.close(); b.ws.close(); c.ws.close();
});

test("a receiver's block list prevents delivery", async (t) => {
  const url = await setup(t);
  const a = await connect(url, "alice", "room", ["bob"]);
  const b = await connect(url, "bob", "room");
  b.ws.send(JSON.stringify({ type: "chat_message", text: "No debe llegar" }));
  await new Promise((resolve) => setTimeout(resolve, 120));
  assert.equal(a.packets.some((packet) => packet.text === "No debe llegar"), false);
  a.ws.close(); b.ws.close();
});

test("oversized messages are rejected", async (t) => {
  const url = await setup(t);
  const a = await connect(url, "alice");
  const response = waitForPacket(a, "error");
  a.ws.send(JSON.stringify({ type: "chat_message", text: "x".repeat(301) }));
  assert.match((await response).message, /300/);
  a.ws.close();
});
