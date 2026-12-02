import { createServer } from 'node:http';
import { randomUUID } from 'node:crypto';
import { WebSocketServer, WebSocket } from 'ws';

const PORT = Number(process.env.PORT || 8080);
const HOST = process.env.HOST || '0.0.0.0';
const MAX_MESSAGE_BYTES = 32 * 1024;
const HEARTBEAT_INTERVAL_MS = 30_000;

const httpServer = createServer((req, res) => {
  if (req.url === '/health') {
    res.writeHead(200, { 'content-type': 'application/json' });
    res.end(JSON.stringify({ ok: true, service: 'rlive-signaling', version: '0.1.0' }));
    return;
  }
  res.writeHead(404, { 'content-type': 'application/json' });
  res.end(JSON.stringify({ error: 'not_found' }));
});

const wss = new WebSocketServer({
  server: httpServer,
  maxPayload: MAX_MESSAGE_BYTES,
  perMessageDeflate: false,
});

const clients = new Map(); // clientId -> { ws, peerId, queued, alive }
const waitingQueue = [];

function send(ws, payload) {
  if (ws.readyState === WebSocket.OPEN) ws.send(JSON.stringify(payload));
}

function removeFromQueue(clientId) {
  const index = waitingQueue.indexOf(clientId);
  if (index >= 0) waitingQueue.splice(index, 1);
}

function unpair(clientId, notifyPeer = true) {
  const client = clients.get(clientId);
  if (!client?.peerId) return;
  const peerId = client.peerId;
  client.peerId = null;
  const peer = clients.get(peerId);
  if (peer && peer.peerId === clientId) {
    peer.peerId = null;
    if (notifyPeer) send(peer.ws, { type: 'peer_left' });
  }
}

function queueClient(clientId) {
  const client = clients.get(clientId);
  if (!client || client.ws.readyState !== WebSocket.OPEN) return;
  if (client.peerId) unpair(clientId);
  removeFromQueue(clientId);
  client.queued = true;
  waitingQueue.push(clientId);
  send(client.ws, { type: 'queued' });
  matchWaitingClients();
}

function matchWaitingClients() {
  while (waitingQueue.length >= 2) {
    const firstId = waitingQueue.shift();
    const secondId = waitingQueue.shift();
    const first = clients.get(firstId);
    const second = clients.get(secondId);
    if (!first || !second || first.ws.readyState !== WebSocket.OPEN || second.ws.readyState !== WebSocket.OPEN) {
      if (first?.ws.readyState === WebSocket.OPEN) queueClient(firstId);
      if (second?.ws.readyState === WebSocket.OPEN) queueClient(secondId);
      continue;
    }
    first.queued = false;
    second.queued = false;
    first.peerId = secondId;
    second.peerId = firstId;
    // Exactly one peer creates the offer to avoid offer glare.
    send(first.ws, { type: 'matched', peerId: secondId, initiator: true });
    send(second.ws, { type: 'matched', peerId: firstId, initiator: false });
  }
}

function handleMessage(clientId, raw) {
  const client = clients.get(clientId);
  if (!client) return;

  let message;
  try {
    message = JSON.parse(raw.toString());
  } catch {
    send(client.ws, { type: 'error', code: 'invalid_json' });
    return;
  }

  if (!message || typeof message.type !== 'string') {
    send(client.ws, { type: 'error', code: 'invalid_message' });
    return;
  }

  switch (message.type) {
    case 'join_random':
      queueClient(clientId);
      break;
    case 'leave_queue':
      removeFromQueue(clientId);
      client.queued = false;
      send(client.ws, { type: 'queue_left' });
      break;
    case 'leave_call':
      unpair(clientId);
      send(client.ws, { type: 'call_left' });
      break;
    case 'signal': {
      const peerId = client.peerId;
      const peer = peerId ? clients.get(peerId) : null;
      const signal = message.payload;
      if (!peer || peer.ws.readyState !== WebSocket.OPEN || !signal || !['offer', 'answer', 'ice'].includes(signal.kind)) {
        send(client.ws, { type: 'error', code: 'invalid_signal_target' });
        break;
      }
      send(peer.ws, { type: 'signal', from: clientId, payload: signal });
      break;
    }
    case 'ping':
      send(client.ws, { type: 'pong', at: Date.now() });
      break;
    default:
      send(client.ws, { type: 'error', code: 'unknown_message_type' });
  }
}

wss.on('connection', (ws) => {
  const clientId = randomUUID();
  clients.set(clientId, { ws, peerId: null, queued: false, alive: true });
  send(ws, { type: 'connected', clientId });

  ws.on('pong', () => {
    const client = clients.get(clientId);
    if (client) client.alive = true;
  });

  ws.on('message', (raw) => handleMessage(clientId, raw));

  ws.on('close', () => {
    removeFromQueue(clientId);
    unpair(clientId);
    clients.delete(clientId);
  });

  ws.on('error', () => {
    removeFromQueue(clientId);
    unpair(clientId);
    clients.delete(clientId);
  });
});

const heartbeat = setInterval(() => {
  for (const [clientId, client] of clients) {
    if (!client.alive) {
      client.ws.terminate();
      removeFromQueue(clientId);
      unpair(clientId);
      clients.delete(clientId);
      continue;
    }
    client.alive = false;
    if (client.ws.readyState === WebSocket.OPEN) client.ws.ping();
  }
}, HEARTBEAT_INTERVAL_MS);

httpServer.listen(PORT, HOST, () => {
  console.log(`RLIVE signaling server listening on ${HOST}:${PORT}`);
});

function shutdown() {
  clearInterval(heartbeat);
  for (const client of clients.values()) client.ws.close(1001, 'server_shutdown');
  wss.close();
  httpServer.close(() => process.exit(0));
}
process.on('SIGINT', shutdown);
process.on('SIGTERM', shutdown);
