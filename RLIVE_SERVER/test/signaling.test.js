import test from 'node:test';
import assert from 'node:assert/strict';
import { spawn } from 'node:child_process';
import { setTimeout as delay } from 'node:timers/promises';
import WebSocket from 'ws';

const port = 18765 + Math.floor(Math.random() * 1000);
const baseUrl = `http://127.0.0.1:${port}`;
const wsUrl = `ws://127.0.0.1:${port}`;

function waitForType(socket, type, timeoutMs = 5000) {
  return new Promise((resolve, reject) => {
    const timer = setTimeout(() => {
      socket.off('message', onMessage);
      reject(new Error(`Timed out waiting for ${type}`));
    }, timeoutMs);
    const onMessage = (raw) => {
      let message;
      try { message = JSON.parse(raw.toString()); } catch { return; }
      if (message.type !== type) return;
      clearTimeout(timer);
      socket.off('message', onMessage);
      resolve(message);
    };
    socket.on('message', onMessage);
  });
}

test('health endpoint and random matching relay work', async (t) => {
  const server = spawn(process.execPath, ['src/server.js'], {
    cwd: new URL('..', import.meta.url),
    env: { ...process.env, PORT: String(port), HOST: '127.0.0.1' },
    stdio: 'ignore',
  });
  t.after(() => {
    server.kill('SIGTERM');
  });

  let healthy = false;
  for (let attempt = 0; attempt < 50; attempt += 1) {
    try {
      const response = await fetch(`${baseUrl}/health`);
      if (response.ok) {
        const body = await response.json();
        assert.equal(body.service, 'rlive-signaling');
        healthy = true;
        break;
      }
    } catch {
      await delay(100);
    }
  }
  assert.equal(healthy, true, 'server should become healthy');

  const first = new WebSocket(wsUrl);
  const second = new WebSocket(wsUrl);
  t.after(() => {
    first.close();
    second.close();
  });

  const firstConnected = waitForType(first, 'connected');
  const secondConnected = waitForType(second, 'connected');
  const [firstHello, secondHello] = await Promise.all([firstConnected, secondConnected]);

  const firstQueued = waitForType(first, 'queued');
  const secondQueued = waitForType(second, 'queued');
  first.send(JSON.stringify({ type: 'join_random' }));
  second.send(JSON.stringify({ type: 'join_random' }));
  await Promise.all([firstQueued, secondQueued]);

  const firstMatched = waitForType(first, 'matched');
  const secondMatched = waitForType(second, 'matched');
  const [firstMatch, secondMatch] = await Promise.all([firstMatched, secondMatched]);
  assert.equal(firstMatch.initiator, true);
  assert.equal(secondMatch.initiator, false);
  assert.equal(firstMatch.peerId, secondHello.clientId);
  assert.equal(secondMatch.peerId, firstHello.clientId);

  const relayedSignal = waitForType(second, 'signal');
  first.send(JSON.stringify({
    type: 'signal',
    payload: { kind: 'offer', data: { sdp: 'test-sdp', type: 'offer' } },
  }));
  const received = await relayedSignal;
  assert.equal(received.payload.kind, 'offer');
  assert.equal(received.payload.data.sdp, 'test-sdp');

  const peerLeft = waitForType(second, 'peer_left');
  first.close();
  await peerLeft;
});
