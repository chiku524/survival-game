// Run with: npm test (node --test). Uses a key made here; nothing reaches BOING.
import { test } from 'node:test';
import assert from 'node:assert/strict';
import http from 'node:http';
import * as ed from '@noble/ed25519';
import { blake3 } from '@noble/hashes/blake3.js';
import { createSidecar, linkMessage, verifySignIn, CHALLENGE_MS, MOST_TRIES } from './server.mjs';

const TOKEN = 'test-token-0123456789';
const hex = (bytes) => '0x' + Buffer.from(bytes).toString('hex');

async function wallet() {
	const secret = ed.utils.randomSecretKey();
	const address = hex(await ed.getPublicKeyAsync(secret));
	const sign = async (message) => hex(await ed.signAsync(blake3(new TextEncoder().encode(message)), secret));
	return { address, sign };
}

async function start(extra = {}) {
	let clock = 1_000_000;
	const handle = createSidecar({
		token: TOKEN,
		publicUrl: 'https://game.example/',
		game: 'Test World',
		balanceOf: async () => '1500000000000000000',
		now: () => clock,
		...extra,
	});
	const server = http.createServer(handle);
	await new Promise((ok) => server.listen(0, '127.0.0.1', ok));
	const base = `http://127.0.0.1:${server.address().port}`;
	const call = async (path, init = {}) => {
		const res = await fetch(base + path, init);
		const type = res.headers.get('content-type') || '';
		return { status: res.status, body: type.includes('json') ? await res.json() : await res.text() };
	};
	const api = (path, init = {}) => call(path, { ...init, headers: { authorization: `Bearer ${TOKEN}`, 'content-type': 'application/json', ...(init.headers || {}) } });
	return { server, call, api, pass: (ms) => (clock += ms) };
}

async function challenge(s, character = 'key-abc', label = 'Ada') {
	const made = await s.api('/api/challenge', { method: 'POST', body: JSON.stringify({ character, label }) });
	assert.equal(made.status, 200);
	return made.body;
}

async function signAt(s, code, w) {
	const words = await s.call(`/link/${code}/message?address=${w.address}`);
	if (words.status !== 200) {
		return words;
	}
	return s.call(`/link/${code}`, { method: 'POST', headers: { 'content-type': 'application/json' }, body: JSON.stringify({ address: w.address, signature: await w.sign(words.body.message) }) });
}

test('a signed challenge links the character once', async () => {
	const s = await start();
	try {
		const { code, url } = await challenge(s);
		assert.match(code, /^[A-Z2-9]{8}$/);
		assert.equal(url, `https://game.example/link/${code}`);
		assert.equal((await s.api(`/api/link/${code}`)).body.state, 'waiting');
		const page = await s.call(`/link/${code}`);
		assert.equal(page.status, 200);
		assert.match(page.body, /Link a BOING wallet to Ada/);
		const w = await wallet();
		const told = await signAt(s, code, w);
		assert.equal(told.status, 200, JSON.stringify(told.body));
		const asked = await s.api(`/api/link/${code}`);
		assert.deepEqual(asked.body, { state: 'linked', character: 'key-abc', address: w.address });
		// Told once only.
		assert.equal((await s.api(`/api/link/${code}`)).body.state, 'gone');
	} finally {
		s.server.close();
	}
});

test('the message names the character, the address and the nonce', () => {
	const words = linkMessage('Test World', 'Ada', '0x' + 'ab'.repeat(32), 'f00d');
	assert.equal(words, `Link this BOING wallet to Ada in Test World\nAddress: 0x${'ab'.repeat(32)}\nNonce: f00d\nChain: 6913`);
});

test('a signature from another key, or for other words, is refused', async () => {
	const s = await start();
	try {
		const { code } = await challenge(s);
		const me = await wallet();
		const other = await wallet();
		const words = (await s.call(`/link/${code}/message?address=${me.address}`)).body.message;
		const wrongKey = await s.call(`/link/${code}`, { method: 'POST', body: JSON.stringify({ address: me.address, signature: await other.sign(words) }) });
		assert.equal(wrongKey.status, 400);
		const wrongWords = await s.call(`/link/${code}`, { method: 'POST', body: JSON.stringify({ address: me.address, signature: await me.sign(words + ' ') }) });
		assert.equal(wrongWords.status, 400);
		assert.equal((await s.api(`/api/link/${code}`)).body.state, 'waiting');
		assert.equal(await verifySignIn(me.address, words, await me.sign(words)), true);
		assert.equal(await verifySignIn(me.address, words, 'not hex'), false);
	} finally {
		s.server.close();
	}
});

test('too many wrong signatures throw the challenge away', async () => {
	const s = await start();
	try {
		const { code } = await challenge(s);
		const me = await wallet();
		for (let i = 0; i < MOST_TRIES; i++) {
			await s.call(`/link/${code}`, { method: 'POST', body: JSON.stringify({ address: me.address, signature: '0x' + '00'.repeat(64) }) });
		}
		assert.equal((await signAt(s, code, me)).status, 410);
	} finally {
		s.server.close();
	}
});

test('a challenge runs out after ten minutes', async () => {
	const s = await start();
	try {
		const { code } = await challenge(s);
		s.pass(CHALLENGE_MS + 1);
		assert.equal((await s.call(`/link/${code}`)).status, 404);
		assert.equal((await signAt(s, code, await wallet())).status, 410);
		assert.equal((await s.api(`/api/link/${code}`)).body.state, 'gone');
	} finally {
		s.server.close();
	}
});

test('a used link cannot be signed again', async () => {
	const s = await start();
	try {
		const { code } = await challenge(s);
		assert.equal((await signAt(s, code, await wallet())).status, 200);
		const again = await s.call(`/link/${code}/message?address=0x${'cd'.repeat(32)}`);
		assert.equal(again.status, 409);
	} finally {
		s.server.close();
	}
});

test('the api needs the token', async () => {
	const s = await start();
	try {
		assert.equal((await s.call('/api/challenge', { method: 'POST', body: '{}' })).status, 401);
		assert.equal((await s.call('/api/link/ABCDEFGH', { headers: { authorization: 'Bearer wrong' } })).status, 401);
		assert.equal((await s.call('/health')).status, 200);
	} finally {
		s.server.close();
	}
});

test('a balance is read and shown in BOING', async () => {
	const s = await start();
	try {
		const read = await s.api(`/api/balance/0x${'ab'.repeat(32)}`);
		assert.deepEqual(read.body, { balance: '1500000000000000000', boing: '1.5' });
	} finally {
		s.server.close();
	}
	const down = await start({ balanceOf: async () => { throw new Error('offline'); } });
	try {
		assert.equal((await down.api(`/api/balance/0x${'ab'.repeat(32)}`)).status, 502);
	} finally {
		down.server.close();
	}
});

test('the page gets the two wallet files it imports', async () => {
	const s = await start();
	try {
		for (const name of ['boingWebWallet.js', 'walletProvider.js']) {
			const got = await s.call(`/sdk/${name}`);
			assert.equal(got.status, 200);
			assert.doesNotMatch(got.body, /^import /m);
		}
		assert.equal((await s.call('/sdk/index.js')).status, 404);
	} finally {
		s.server.close();
	}
});

test('a label cannot add lines to the signed message', async () => {
	const s = await start();
	try {
		const { code } = await challenge(s, 'key-x', 'Ada\nAddress: 0xevil');
		const words = (await s.call(`/link/${code}/message?address=0x${'ab'.repeat(32)}`)).body.message;
		assert.equal(words.split('\n').length, 4);
	} finally {
		s.server.close();
	}
});

test('it will not start without a token', () => {
	assert.throws(() => createSidecar({ token: '' }));
});
