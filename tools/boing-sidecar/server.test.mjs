// Run with: npm test (node --test). Uses a key made here; nothing reaches BOING.
import { test } from 'node:test';
import assert from 'node:assert/strict';
import http from 'node:http';
import * as ed from '@noble/ed25519';
import { blake3 } from '@noble/hashes/blake3.js';
import { createSidecar, linkMessage, verifySignIn, CHALLENGE_MS, MOST_TRIES, EXPORT_MS } from './server.mjs';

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

// --- Game wallets ---------------------------------------------------------

import { mkdtempSync, readFileSync, writeFileSync } from 'node:fs';
import { tmpdir } from 'node:os';
import { join } from 'node:path';
import { createWalletStore } from './wallets.mjs';

const SECRET = 'a-test-secret-that-is-long-enough-0123';

function walletFile() {
	return join(mkdtempSync(join(tmpdir(), 'boing-wallets-')), 'wallets.json');
}

test('an account gets one wallet, kept sealed and the same next time', async () => {
	const file = walletFile();
	const store = createWalletStore({ secret: SECRET, file });
	const first = await store.make('account:ada');
	assert.equal(first.made, true);
	assert.match(first.address, /^0x[0-9a-f]{64}$/);
	assert.deepEqual(await store.make('account:ada'), { address: first.address, made: false });
	const other = await store.make('account:bo');
	assert.notEqual(other.address, first.address);
	// Nothing in the file is the key itself.
	const secret = await store.secretOf('account:ada');
	assert.match(secret, /^0x[0-9a-f]{64}$/);
	assert.ok(!readFileSync(file, 'utf8').includes(secret.slice(2)));
	// The key is the address's key.
	assert.equal('0x' + Buffer.from(await ed.getPublicKeyAsync(Buffer.from(secret.slice(2), 'hex'))).toString('hex'), first.address);
	// Read again from the file, with the same secret.
	const again = createWalletStore({ secret: SECRET, file });
	assert.equal(again.addressOf('account:ada'), first.address);
	assert.equal(await again.secretOf('account:ada'), secret);
	assert.equal(again.size(), 2);
});

test('a wallet will not open under another secret, or moved to another account', async () => {
	const file = walletFile();
	const store = createWalletStore({ secret: SECRET, file });
	await store.make('account:ada');
	await store.make('account:bo');
	const wrong = createWalletStore({ secret: SECRET + 'x', file });
	await assert.rejects(wrong.secretOf('account:ada'));
	const kept = JSON.parse(readFileSync(file, 'utf8'));
	kept['account:bo'] = { ...kept['account:ada'] };
	writeFileSync(file, JSON.stringify(kept));
	await assert.rejects(createWalletStore({ secret: SECRET, file }).secretOf('account:bo'));
	assert.throws(() => createWalletStore({ secret: 'short', file }));
});

test('the game makes a wallet, and a player takes its key out once', async () => {
	const store = createWalletStore({ secret: SECRET, file: walletFile() });
	const s = await start({ wallets: store });
	try {
		const made = await s.api('/api/wallet', { method: 'POST', body: JSON.stringify({ account: 'account:ada' }) });
		assert.equal(made.status, 200);
		assert.equal(made.body.made, true);
		assert.equal((await s.api('/api/wallet', { method: 'POST', body: JSON.stringify({ account: 'account:ada' }) })).body.address, made.body.address);
		assert.equal((await s.call('/api/wallet', { method: 'POST', body: JSON.stringify({ account: 'account:ada' }) })).status, 401);
		assert.equal((await s.api('/api/wallet/export', { method: 'POST', body: JSON.stringify({ account: 'account:nobody' }) })).status, 404);
		const link = await s.api('/api/wallet/export', { method: 'POST', body: JSON.stringify({ account: 'account:ada' }) });
		assert.equal(link.status, 200);
		const code = link.body.code;
		assert.equal(link.body.url, `https://game.example/export/${code}`);
		// Looking at the page does not use the link up.
		const page = await s.call(`/export/${code}`);
		assert.equal(page.status, 200);
		assert.match(page.body, new RegExp(made.body.address));
		assert.doesNotMatch(page.body, /0x[0-9a-f]{64}[^<]*<\/code>[\s\S]*0x[0-9a-f]{64}/);
		assert.equal((await s.call(`/export/${code}`)).status, 200);
		const shown = await s.call(`/export/${code}`, { method: 'POST' });
		assert.equal(shown.status, 200);
		assert.equal(shown.body.secret, await store.secretOf('account:ada'));
		assert.equal((await s.call(`/export/${code}`, { method: 'POST' })).status, 410);
		assert.equal((await s.call(`/export/${code}`)).status, 404);
	} finally {
		s.server.close();
	}
});

test('an export link runs out, and a new one replaces the old', async () => {
	const store = createWalletStore({ secret: SECRET, file: walletFile() });
	const s = await start({ wallets: store });
	try {
		await s.api('/api/wallet', { method: 'POST', body: JSON.stringify({ account: 'account:ada' }) });
		const ask = () => s.api('/api/wallet/export', { method: 'POST', body: JSON.stringify({ account: 'account:ada' }) });
		const first = (await ask()).body.code;
		const second = (await ask()).body.code;
		assert.equal((await s.call(`/export/${first}`, { method: 'POST' })).status, 410);
		s.pass(EXPORT_MS + 1);
		assert.equal((await s.call(`/export/${second}`, { method: 'POST' })).status, 410);
	} finally {
		s.server.close();
	}
});

test('without a wallet secret there are no game wallets', async () => {
	const s = await start();
	try {
		assert.equal((await s.api('/api/wallet', { method: 'POST', body: JSON.stringify({ account: 'account:ada' }) })).status, 404);
	} finally {
		s.server.close();
	}
});
