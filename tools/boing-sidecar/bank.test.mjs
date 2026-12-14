// Run with: npm test (node --test). The chain is a stand-in; nothing reaches BOING.
import { test } from 'node:test';
import assert from 'node:assert/strict';
import http from 'node:http';
import { mkdtempSync, readFileSync } from 'node:fs';
import { tmpdir } from 'node:os';
import path from 'node:path';
import { createBank, DAY_MS, MOST_GAS_A_DAY, TITLES } from './bank.mjs';
import { createWalletStore } from './wallets.mjs';
import { createSidecar } from './server.mjs';
import { createWorlds } from './worlds.mjs';

const TREASURY = '0x' + '77'.repeat(32);
const PLAYER = '0x' + 'ab'.repeat(32);
const TOKEN = 'test-token-0123456789';

/** A chain in memory: token and BOING balances, sends that land when told. */
function fakeChain(opts = {}) {
	const coins = new Map([[TREASURY, 1_000_000n]]);
	const gas = new Map();
	const receipts = new Map();
	const sent = [];
	let n = 0;
	// NFTs for rare finds: token id -> owner. Soulbound titles: address -> Set of ids.
	const nfts = new Map();
	const titleHeld = new Map();
	const chain = {
		treasury: TREASURY,
		token: '0x' + '70'.repeat(32),
		items: '0x' + '71'.repeat(32),
		titles: '0x' + '72'.repeat(32),
		nfts,
		titleHeld,
		coins,
		gas,
		sent,
		receipts,
		// Set to make the next send fail before it is signed, or after.
		failBeforeSign: false,
		failAfterSign: false,
		// Set to make sends wait (no receipt) until land() is called.
		hold: !!opts.hold,
		held: [],
		lost: new Map(),
		land(hash, ok = true) {
			const tx = sent.find((s) => s.hash === hash);
			if (ok) {
				tx.apply();
			}
			receipts.set(hash, { success: ok, block_height: 10 + n, error: ok ? null : 'reverted' });
		},
		async payToken(to, amount, o) {
			if (chain.failBeforeSign) {
				chain.failBeforeSign = false;
				throw new Error('node down');
			}
			const hash = '0x' + (++n).toString(16).padStart(64, '0');
			await o.onSigned({ signedHex: 'signed-' + hash, tx_hash: hash });
			const tx = { hash, kind: 'token', from: TREASURY, to, amount, apply: () => move(TREASURY, to, amount) };
			if (chain.failAfterSign) {
				// Signed, then lost on the way: the node never had it.
				chain.failAfterSign = false;
				chain.lost.set(hash, tx);
				throw new Error('connection reset');
			}
			sent.push(tx);
			if (!chain.hold) {
				chain.land(hash);
			}
			return { tx_hash: hash };
		},
		async payGas(to, amount) {
			const hash = '0x' + (++n).toString(16).padStart(64, '0');
			sent.push({ hash, kind: 'gas', to, amount, apply: () => gas.set(to, (gas.get(to) || 0n) + amount) });
			chain.land(hash);
			return { tx_hash: hash };
		},
		async signTokenFrom(secretHex, to, amount) {
			const hash = '0x' + (++n).toString(16).padStart(64, '0');
			chain.lastSecret = secretHex;
			chain.pendingSign = { hash, to, amount };
			return { signedHex: 'signed-' + hash, tx_hash: hash };
		},
		async submit(signedHex) {
			const hash = signedHex.slice('signed-'.length);
			if (chain.staleOn === hash) {
				throw Object.assign(new Error('stale nonce: account nonce is 5, tx nonce is 4'), { stale: true });
			}
			if (sent.some((s) => s.hash === hash)) {
				return 'already_pending';
			}
			if (chain.lost.has(hash)) {
				sent.push(chain.lost.get(hash));
				chain.lost.delete(hash);
				if (!chain.hold) {
					chain.land(hash);
				}
				return 'submitted';
			}
			const p = chain.pendingSign;
			if (p && p.hash === hash) {
				const from = chain.depositFrom;
				sent.push({ hash, kind: 'token', from, to: p.to, amount: p.amount, apply: () => move(from, p.to, p.amount) });
				if (!chain.hold) {
					chain.land(hash);
				}
			}
			return 'submitted';
		},
		async mintItem(to, tokenId, hash, o) {
			const h = '0x' + (++n).toString(16).padStart(64, '0');
			await o.onSigned({ signedHex: 'signed-' + h, tx_hash: h });
			chain.lastHash = hash;
			sent.push({ hash: h, kind: 'mint', to, tokenId, apply: () => nfts.set(tokenId, to) });
			chain.land(h);
			return { tx_hash: h };
		},
		async itemOwner(tokenId) {
			return nfts.get(tokenId) || '0x' + '0'.repeat(64);
		},
		async sendItemFrom(secretHex, to, tokenId, o) {
			const h = '0x' + (++n).toString(16).padStart(64, '0');
			chain.lastSecret = secretHex;
			await o.onSigned({ signedHex: 'signed-' + h, tx_hash: h });
			sent.push({ hash: h, kind: 'nft', to, tokenId, apply: () => nfts.set(tokenId, to) });
			chain.land(h);
			return { tx_hash: h };
		},
		async mintTitle(to, titleId, o) {
			const h = '0x' + (++n).toString(16).padStart(64, '0');
			await o.onSigned({ signedHex: 'signed-' + h, tx_hash: h });
			sent.push({ hash: h, kind: 'title', to, titleId, apply: () => titleHeld.set(to, new Set([...(titleHeld.get(to) || []), titleId])) });
			chain.land(h);
			return { tx_hash: h };
		},
		// The scribe: blobs, and names in three steps, with a chain height.
		height: 100,
		blobs: [],
		names: new Map(),
		scribeLog: [],
		async publish(text, o) {
			const h = '0x' + (++n).toString(16).padStart(64, '0');
			await o.onSigned({ signedHex: 'signed-' + h, tx_hash: h });
			chain.blobs.push(text);
			receipts.set(h, { success: true, block_height: chain.height });
			return { tx_hash: h };
		},
		async nameInfo(label) {
			return { valid: true, available: !chain.names.has(label), minAge: 2, head: chain.height };
		},
		async chainHeight() {
			return chain.height;
		},
		scribeStep(step) {
			return async (...args) => {
				const o = args[args.length - 1];
				const h = '0x' + (++n).toString(16).padStart(64, '0');
				await o.onSigned({ signedHex: 'signed-' + h, tx_hash: h });
				if (chain.failStep === step) {
					// Signed, then lost on the way: sent again later, it lands.
					chain.failStep = null;
					chain.lost.set(h, { hash: h, kind: step, apply: () => chain.scribeLog.push([step, ...args.slice(0, -1)]) });
					throw new Error('node down');
				}
				chain.scribeLog.push([step, ...args.slice(0, -1)]);
				receipts.set(h, { success: true, block_height: chain.height });
				sent.push({ hash: h, kind: step, apply: () => {} });
				return { tx_hash: h };
			};
		},
		async tokenBalance(address) {
			return coins.get(address) || 0n;
		},
		async nativeBalance(address) {
			return gas.get(address) || 0n;
		},
		async receipt(hash) {
			return receipts.get(hash) || null;
		},
		async waitForReceipt(hash) {
			const r = receipts.get(hash);
			if (!r) {
				throw new Error('timeout');
			}
			return r;
		},
		isStaleNonce(err) {
			return !!err?.stale;
		},
	};
	chain.nameCommit = chain.scribeStep('commit');
	chain.nameRegister = chain.scribeStep('register');
	chain.nameTransfer = chain.scribeStep('transfer');
	function move(from, to, amount) {
		coins.set(from, (coins.get(from) || 0n) - amount);
		coins.set(to, (coins.get(to) || 0n) + amount);
	}
	return chain;
}

function setup(extra = {}) {
	let clock = 5_000_000;
	const dir = mkdtempSync(path.join(tmpdir(), 'bank-'));
	const file = path.join(dir, 'payments.json');
	const chain = fakeChain(extra);
	const wallets = createWalletStore({ secret: 'a-wallet-secret-for-tests-0123456789' });
	// Each wait for the chain lets two blocks go by.
	const sleep = async () => {
		chain.height += 2;
	};
	const make = (more = {}) => createBank({ chain, wallets, file, dailyLimit: 1000, now: () => clock, log: () => {}, sleep, ...more });
	return { chain, wallets, file, make, bank: make(), pass: (ms) => (clock += ms) };
}

test('a withdrawal sends tokens from the treasury, once for one id', async () => {
	const s = setup();
	const [status, said] = s.bank.withdraw({ id: 'pay-00000001', account: 'acct', to: PLAYER, amount: 250 });
	assert.equal(status, 200);
	assert.equal(said.kind, 'withdraw');
	await s.bank.idle();
	assert.equal(s.bank.payment('pay-00000001')[1].state, 'done');
	assert.equal(s.chain.coins.get(PLAYER), 250n);
	// Asked again with the same id: the same payment, nothing sent again.
	assert.equal(s.bank.withdraw({ id: 'pay-00000001', account: 'acct', to: PLAYER, amount: 250 })[1].state, 'done');
	await s.bank.idle();
	assert.equal(s.chain.sent.length, 1);
	// Kept in the file.
	assert.equal(JSON.parse(readFileSync(s.file, 'utf8'))['pay-00000001'].state, 'done');
});

test('the daily limit counts what was taken out in the last day', async () => {
	const s = setup();
	s.bank.withdraw({ id: 'pay-00000001', account: 'acct', to: PLAYER, amount: 700 });
	await s.bank.idle();
	const [status, said] = s.bank.withdraw({ id: 'pay-00000002', account: 'acct', to: PLAYER, amount: 400 });
	assert.equal(status, 409);
	assert.equal(said.error, 'limit');
	assert.equal(said.left, 300);
	assert.equal(s.bank.leftToday('acct'), 300);
	// Another account has its own limit.
	assert.equal(s.bank.withdraw({ id: 'pay-00000003', account: 'other', to: PLAYER, amount: 400 })[0], 200);
	s.pass(DAY_MS + 1);
	assert.equal(s.bank.withdraw({ id: 'pay-00000004', account: 'acct', to: PLAYER, amount: 400 })[0], 200);
	await s.bank.idle();
});

test('bad asks are refused', () => {
	const s = setup();
	assert.equal(s.bank.withdraw({ id: 'short', account: 'acct', to: PLAYER, amount: 5 })[0], 400);
	assert.equal(s.bank.withdraw({ id: 'pay-00000001', account: 'acct', to: 'nowhere', amount: 5 })[0], 400);
	assert.equal(s.bank.withdraw({ id: 'pay-00000001', account: 'acct', to: PLAYER, amount: 0 })[0], 400);
	assert.equal(s.bank.withdraw({ id: 'pay-00000001', account: 'acct', to: PLAYER, amount: 2.5 })[0], 400);
	assert.equal(s.bank.deposit({ id: 'pay-00000001', account: 'no-wallet', amount: 5 })[0], 404);
	assert.equal(s.bank.payment('pay-00000009')[0], 404);
});

test('one payment at a time for an account', async () => {
	const s = setup({ hold: true });
	assert.equal(s.bank.withdraw({ id: 'pay-00000001', account: 'acct', to: PLAYER, amount: 10 })[0], 200);
	await new Promise((ok) => setTimeout(ok, 10));
	const [status, said] = s.bank.withdraw({ id: 'pay-00000002', account: 'acct', to: PLAYER, amount: 10 });
	assert.equal(status, 409);
	assert.equal(said.error, 'busy');
	await s.bank.idle();
});

test('a send that fails before it is signed fails, and nothing was paid', async () => {
	const s = setup();
	s.chain.failBeforeSign = true;
	s.bank.withdraw({ id: 'pay-00000001', account: 'acct', to: PLAYER, amount: 10 });
	await s.bank.idle();
	const said = s.bank.payment('pay-00000001')[1];
	assert.equal(said.state, 'failed');
	assert.match(said.error, /node down/);
	assert.equal(s.chain.coins.get(PLAYER), undefined);
	// A failed withdrawal does not count against the day.
	assert.equal(s.bank.leftToday('acct'), 1000);
});

test('a send that fails after it is signed waits, and is seen through later without paying twice', async () => {
	const s = setup();
	s.chain.failAfterSign = true;
	s.bank.withdraw({ id: 'pay-00000001', account: 'acct', to: PLAYER, amount: 10 });
	await s.bank.idle();
	assert.equal(s.bank.payment('pay-00000001')[1].state, 'submitted');
	// The sidecar stops and starts again: the same bytes go out again, once.
	const again = s.make();
	again.settleAll();
	await again.idle();
	assert.equal(again.payment('pay-00000001')[1].state, 'done');
	assert.equal(s.chain.coins.get(PLAYER), 10n);
	assert.equal(s.chain.sent.filter((t) => t.kind === 'token').length, 1);
});

test('a send whose nonce went to something else fails', async () => {
	const s = setup({ hold: true });
	s.bank.withdraw({ id: 'pay-00000001', account: 'acct', to: PLAYER, amount: 10 });
	await s.bank.idle();
	const hash = s.bank.payment('pay-00000001')[1].tx_hash;
	s.chain.staleOn = hash;
	s.bank.settleAll();
	await s.bank.idle();
	assert.equal(s.bank.payment('pay-00000001')[1].state, 'failed');
});

test('a payment recorded but never signed when the sidecar stopped is tried again', async () => {
	const s = setup({ hold: true });
	s.chain.payToken = async () => new Promise(() => {}); // stops forever before signing
	s.bank.withdraw({ id: 'pay-00000001', account: 'acct', to: PLAYER, amount: 10 });
	const kept = JSON.parse(readFileSync(s.file, 'utf8'));
	assert.equal(kept['pay-00000001'].state, 'pending');
	// A new process, with a working chain.
	const chain = fakeChain();
	const again = createBank({ chain, wallets: s.wallets, file: s.file, now: () => 0, log: () => {} });
	again.settleAll();
	await again.idle();
	assert.equal(again.payment('pay-00000001')[1].state, 'done');
	assert.equal(chain.coins.get(PLAYER), 10n);
});

test('a deposit sends tokens from the game wallet to the treasury, topping up its fee first', async () => {
	const s = setup();
	const { address } = await s.wallets.make('acct');
	s.chain.coins.set(address, 300n);
	s.chain.depositFrom = address;
	const [status] = s.bank.deposit({ id: 'dep-00000001', account: 'acct', amount: 120 });
	assert.equal(status, 200);
	await s.bank.idle();
	const said = s.bank.payment('dep-00000001')[1];
	assert.equal(said.state, 'done', said.error);
	assert.equal(s.chain.coins.get(address), 180n);
	assert.equal(s.chain.coins.get(TREASURY), 1_000_120n);
	assert.equal(s.chain.sent.filter((t) => t.kind === 'gas').length, 1);
	// It was signed with the game wallet's own key.
	assert.equal(s.chain.lastSecret, await s.wallets.secretOf('acct'));
	// With the fee there now, the next one needs no top-up.
	s.bank.deposit({ id: 'dep-00000002', account: 'acct', amount: 80 });
	await s.bank.idle();
	assert.equal(s.chain.sent.filter((t) => t.kind === 'gas').length, 1);
	assert.equal(s.chain.coins.get(address), 100n);
});

test('a deposit of more than the game wallet holds fails, and sends nothing', async () => {
	const s = setup();
	const { address } = await s.wallets.make('acct');
	s.chain.coins.set(address, 50n);
	s.bank.deposit({ id: 'dep-00000001', account: 'acct', amount: 120 });
	await s.bank.idle();
	const said = s.bank.payment('dep-00000001')[1];
	assert.equal(said.state, 'failed');
	assert.match(said.error, /holds 50 coins/);
	assert.equal(s.chain.sent.length, 0);
});

test('a game wallet gets only a few fee top-ups a day', async () => {
	const s = setup();
	const { address } = await s.wallets.make('acct');
	s.chain.coins.set(address, 1000n);
	s.chain.depositFrom = address;
	for (let i = 0; i < MOST_GAS_A_DAY + 1; i += 1) {
		// The fee is spent each time.
		s.chain.gas.set(address, 0n);
		s.bank.deposit({ id: `dep-0000000${i}`, account: 'acct', amount: 1 });
		await s.bank.idle();
	}
	const last = s.bank.payment(`dep-0000000${MOST_GAS_A_DAY}`)[1];
	assert.equal(last.state, 'failed');
	assert.match(last.error, /top-ups today/);
});

test('the sidecar serves the bank to the game server', async () => {
	const s = setup();
	const { address } = await s.wallets.make('acct');
	const handle = createSidecar({ token: TOKEN, balanceOf: async () => '0', coinsOf: async (a) => s.chain.coins.get(a) || 0n, wallets: s.wallets, bank: s.bank });
	const server = http.createServer(handle);
	await new Promise((ok) => server.listen(0, '127.0.0.1', ok));
	const base = `http://127.0.0.1:${server.address().port}`;
	const api = async (p, init = {}) => {
		const res = await fetch(base + p, { ...init, headers: { authorization: `Bearer ${TOKEN}`, 'content-type': 'application/json' } });
		return { status: res.status, body: await res.json() };
	};
	try {
		assert.deepEqual((await api('/api/bank?account=acct')).body, { coins: true, items: true, titles: true, chronicles: true, names: true, left: 1000, planets: false, world: '' });
		const made = await api('/api/withdraw', { method: 'POST', body: JSON.stringify({ id: 'pay-00000001', account: 'acct', to: address, amount: 40 }) });
		assert.equal(made.status, 200);
		await s.bank.idle();
		assert.equal((await api('/api/payment/pay-00000001')).body.state, 'done');
		assert.equal((await api('/api/payment/pay-00000009')).status, 404);
		assert.equal((await api(`/api/balance/${address}`)).body.coins, '40');
		assert.equal((await api('/api/bank?account=acct')).body.left, 960);
	} finally {
		server.close();
	}
	// Without a bank, coins do not move.
	const bare = http.createServer(createSidecar({ token: TOKEN, balanceOf: async () => '0' }));
	await new Promise((ok) => bare.listen(0, '127.0.0.1', ok));
	try {
		const res = await fetch(`http://127.0.0.1:${bare.address().port}/api/bank`, { headers: { authorization: `Bearer ${TOKEN}` } });
		assert.deepEqual(await res.json(), { coins: false, items: false, titles: false, chronicles: false, names: false, planets: false, world: '' });
		const w = await fetch(`http://127.0.0.1:${bare.address().port}/api/withdraw`, { method: 'POST', headers: { authorization: `Bearer ${TOKEN}` }, body: '{}' });
		assert.equal(w.status, 404);
	} finally {
		bare.close();
	}
});

test('a rare find goes out as an NFT, and comes back in from the game wallet', async () => {
	const s = setup();
	const { address } = await s.wallets.make('acct');
	const [status, said] = s.bank.itemOut({ id: 'out-00000001', account: 'acct', to: address, item: 'Star Shard' });
	assert.equal(status, 200);
	assert.match(said.token, /^0x[0-9a-f]{64}$/);
	await s.bank.idle();
	const out = s.bank.payment('out-00000001')[1];
	assert.equal(out.state, 'done');
	assert.equal(s.chain.nfts.get(out.token), address);
	assert.match(s.chain.lastHash, /^0x[0-9a-f]{64}$/);
	assert.deepEqual(await s.bank.itemsOf(address), [{ token: out.token, item: 'Star Shard' }]);
	// Back in: the game wallet sends it to the treasury, signed with its own key.
	s.chain.gas.set(address, 10n ** 17n);
	const [inStatus, inSaid] = s.bank.itemIn({ id: 'in-000000001', account: 'acct', token: out.token });
	assert.equal(inStatus, 200, JSON.stringify(inSaid));
	await s.bank.idle();
	const back = s.bank.payment('in-000000001')[1];
	assert.equal(back.state, 'done');
	assert.equal(back.item, 'Star Shard');
	assert.equal(s.chain.nfts.get(out.token), TREASURY);
	assert.equal(s.chain.lastSecret, await s.wallets.secretOf('acct'));
	// It is in, so it is no longer listed, and cannot come in twice.
	assert.deepEqual(await s.bank.itemsOf(address), []);
	assert.equal(s.bank.itemIn({ id: 'in-000000002', account: 'acct', token: out.token })[0], 404);
});

test('an NFT that is not the game wallet\'s, or not this world\'s, does not come in', async () => {
	const s = setup();
	const { address } = await s.wallets.make('acct');
	await s.wallets.make('other');
	s.bank.itemOut({ id: 'out-00000001', account: 'acct', to: PLAYER, item: 'Pearl' });
	await s.bank.idle();
	const token = s.bank.payment('out-00000001')[1].token;
	// Minted to the player's own wallet, not the game wallet: it has to be sent there first.
	s.bank.itemIn({ id: 'in-000000001', account: 'acct', token });
	await s.bank.idle();
	assert.match(s.bank.payment('in-000000001')[1].error, /does not hold it/);
	assert.equal(s.bank.itemIn({ id: 'in-000000002', account: 'acct', token: '0x' + '99'.repeat(32) })[0], 404);
	// Once it is in the game wallet, it comes in, whoever had it first.
	s.chain.nfts.set(token, address);
	s.chain.gas.set(address, 10n ** 17n);
	s.bank.itemIn({ id: 'in-000000003', account: 'acct', token });
	await s.bank.idle();
	assert.equal(s.bank.payment('in-000000003')[1].state, 'done');
});

test('a title is minted once for each account, soulbound to its wallet', async () => {
	const s = setup();
	const [status, said] = s.bank.title({ id: 'ttl-00000001', account: 'acct', to: PLAYER, title: 'founder' });
	assert.equal(status, 200, JSON.stringify(said));
	await s.bank.idle();
	assert.equal(s.bank.payment('ttl-00000001')[1].state, 'done');
	assert.ok(s.chain.titleHeld.get(PLAYER).has(TITLES.founder.id));
	// Asked again with a new id: the one already there.
	const again = s.bank.title({ id: 'ttl-00000002', account: 'acct', to: PLAYER, title: 'founder' })[1];
	assert.equal(again.id, 'ttl-00000001');
	assert.equal(s.chain.sent.filter((t) => t.kind === 'title').length, 1);
	// A title never holds up coins, and coins never hold up a title.
	assert.equal(s.bank.withdraw({ id: 'pay-00000001', account: 'acct', to: PLAYER, amount: 5 })[0], 200);
	assert.equal(s.bank.title({ id: 'ttl-00000003', account: 'acct', to: PLAYER, title: 'slayer' })[0], 200);
	assert.equal(s.bank.title({ id: 'ttl-00000004', account: 'acct', to: PLAYER, title: 'nobody' })[0], 400);
	await s.bank.idle();
});

test('a civilization gets one charter, minted to its founder', async () => {
	const s = setup();
	assert.equal(s.bank.charter({ id: 'chr-00000001', account: 'acct', to: PLAYER, civ: "Ada's Hold" })[0], 200);
	await s.bank.idle();
	const said = s.bank.payment('chr-00000001')[1];
	assert.equal(said.state, 'done');
	assert.equal(s.chain.nfts.get(said.token), PLAYER);
	assert.equal(s.bank.charter({ id: 'chr-00000002', account: 'acct', to: PLAYER, civ: "Ada's Hold" })[1].id, 'chr-00000001');
	// A charter is not a rare find: it never comes into the game.
	assert.deepEqual(await s.bank.itemsOf(PLAYER), []);
});

test('a season\'s chronicle is published once, as a blob named by its words', async () => {
	const s = setup();
	const text = '# Spring of year 1\n\n- Day 2: Ada founded Ada\'s Hold\n';
	const [status, said] = s.bank.chronicle({ id: 'season-0001', title: 'Spring of year 1', text });
	assert.equal(status, 200);
	assert.match(said.uri, /^boing:\/\/blob\/0x[0-9a-f]{64}$/);
	await s.bank.idle();
	assert.equal(s.bank.payment('season-0001')[1].state, 'done');
	s.bank.chronicle({ id: 'season-0001', title: 'Spring of year 1', text });
	await s.bank.idle();
	assert.deepEqual(s.chain.blobs, [text]);
});

test('a .boing name is committed, registered once the commit is old enough, and handed over', async () => {
	const s = setup();
	const [status, said] = s.bank.name({ id: 'name-0000001', account: 'acct', name: 'Adas-Hold', to: PLAYER });
	assert.equal(status, 200, JSON.stringify(said));
	assert.equal(said.name, 'adas-hold');
	await s.bank.idle();
	const done = s.bank.payment('name-0000001')[1];
	assert.equal(done.state, 'done', done.error);
	assert.deepEqual(s.chain.scribeLog.map((l) => l[0]), ['commit', 'register', 'transfer']);
	assert.equal(s.chain.scribeLog[2][2], PLAYER);
	// Claimed: not again.
	assert.equal(s.bank.name({ id: 'name-0000002', account: 'other', name: 'adas-hold', to: PLAYER })[0], 409);
	assert.equal(s.bank.name({ id: 'name-0000003', account: 'acct', name: "Ada's Hold", to: PLAYER })[0], 400);
});

test('a name stopped part way carries on from its step, without committing again', async () => {
	const s = setup();
	s.chain.failStep = 'register';
	s.bank.name({ id: 'name-0000001', account: 'acct', name: 'northwatch', to: PLAYER });
	await s.bank.idle();
	const half = s.bank.payment('name-0000001')[1];
	assert.equal(half.state, 'submitted');
	assert.equal(half.step, 'register');
	const again = s.make();
	again.settleAll();
	await again.idle();
	assert.equal(again.payment('name-0000001')[1].state, 'done');
	assert.deepEqual(s.chain.scribeLog.map((l) => l[0]), ['commit', 'register', 'transfer']);
});

// More worlds: one sidecar and one treasury, each world with its own token.
const NORTH = 'north-token-0123456789';
const ISLES = 'isles-token-0123456789';
const WORLDS = { north: { token: NORTH, label: 'The North', dailyCap: 1500 }, isles: { token: ISLES, label: 'The Isles' } };

test('the worlds file is checked before anything starts', () => {
	assert.throws(() => createWorlds({ homeToken: TOKEN, list: { North: { token: NORTH } } }), /lowercase/);
	assert.throws(() => createWorlds({ homeToken: TOKEN, list: { north: { token: 'short' } } }), /16 characters/);
	assert.throws(() => createWorlds({ homeToken: TOKEN, list: { north: { token: TOKEN } } }), /another world/);
	assert.throws(() => createWorlds({ homeToken: TOKEN, list: { north: { token: NORTH, dailyCap: -1 } } }), /dailyCap/);
	const worlds = createWorlds({ homeToken: TOKEN, list: WORLDS });
	assert.deepEqual(worlds.names(), ['', 'north', 'isles']);
	assert.equal(worlds.cap(''), null);
	assert.equal(worlds.cap('isles'), 50_000);
	assert.equal(worlds.label('north'), 'The North');
});

test('each world\'s accounts and payment ids are its own', async () => {
	const s = setup();
	const worlds = createWorlds({ homeToken: TOKEN, list: WORLDS });
	const bank = s.make({ worlds });
	// The same id and account in two worlds are two payments.
	bank.withdraw({ id: 'pay-00000001', account: 'ada', to: PLAYER, amount: 600 });
	bank.withdraw({ id: 'pay-00000001', account: 'ada', to: PLAYER, amount: 700, world: 'north' });
	await bank.idle();
	assert.equal(bank.payment('pay-00000001')[1].amount, 600);
	assert.equal(bank.payment('pay-00000001', 'north')[1].amount, 700);
	assert.equal(bank.payment('pay-00000001', 'isles')[0], 404);
	assert.equal(s.chain.coins.get(PLAYER), 1300n);
	// Each account has its own daily limit (1000 here).
	assert.equal(bank.leftToday('ada'), 400);
	assert.equal(bank.leftToday('ada', 'north'), 300);
	assert.equal(bank.leftToday('ada', 'isles'), 1000);
	// Titles are once for each account, so once in each world.
	bank.title({ id: 'ttl-00000001', account: 'ada', to: PLAYER, title: 'founder' });
	bank.title({ id: 'ttl-00000002', account: 'ada', to: PLAYER, title: 'founder', world: 'north' });
	bank.title({ id: 'ttl-00000003', account: 'ada', to: PLAYER, title: 'founder', world: 'north' });
	await bank.idle();
	assert.equal(bank.all().filter((p) => p.kind === 'title').length, 2);
	// Charters are once for each civilization in a world.
	bank.charter({ id: 'chr-00000001', account: 'ada', to: PLAYER, civ: 'Rivermark' });
	bank.charter({ id: 'chr-00000002', account: 'bo', to: PLAYER, civ: 'Rivermark', world: 'isles' });
	await bank.idle();
	assert.equal(bank.all().filter((p) => p.kind === 'charter' && p.state === 'done').length, 2);
	// Another world's chronicle says which world it is of.
	bank.chronicle({ id: 'season-0001', title: 'Spring of year 1', text: 'Snow melts.', world: 'north' });
	await bank.idle();
	assert.equal(bank.payment('season-0001', 'north')[1].title, 'The North: Spring of year 1');
});

test('a world\'s players together take out no more than its daily cap', async () => {
	const s = setup();
	const bank = s.make({ worlds: createWorlds({ homeToken: TOKEN, list: WORLDS }) });
	bank.withdraw({ id: 'pay-00000001', account: 'ada', to: PLAYER, amount: 1000, world: 'north' });
	await bank.idle();
	// 1500 a day for the North: Bo has 1000 of their own, but the world has 500 left.
	assert.equal(bank.leftToday('bo', 'north'), 500);
	const [status, said] = bank.withdraw({ id: 'pay-00000002', account: 'bo', to: PLAYER, amount: 600, world: 'north' });
	assert.equal(status, 409);
	assert.equal(said.left, 500);
	// The home world has no cap, and the Isles' is their own.
	assert.equal(bank.withdraw({ id: 'pay-00000003', account: 'bo', to: PLAYER, amount: 600 })[0], 200);
	assert.equal(bank.withdraw({ id: 'pay-00000004', account: 'bo', to: PLAYER, amount: 600, world: 'isles' })[0], 200);
	await bank.idle();
	assert.equal(bank.worldsToday().north.left, 500);
	assert.equal(bank.worldsToday().isles.out_today, 600);
	s.pass(DAY_MS);
	assert.equal(bank.leftToday('bo', 'north'), 1000);
});

test('a rare find taken out in one world comes into another', async () => {
	const s = setup();
	const bank = s.make({ worlds: createWorlds({ homeToken: TOKEN, list: WORLDS }) });
	const { address } = await s.wallets.make('isles:bo');
	bank.itemOut({ id: 'out-00000001', account: 'ada', to: address, item: 'Star Shard' });
	await bank.idle();
	const token = bank.payment('out-00000001')[1].token;
	s.chain.gas.set(address, 10n ** 17n);
	const [status, said] = bank.itemIn({ id: 'in-000000001', account: 'bo', token, world: 'isles' });
	assert.equal(status, 200, JSON.stringify(said));
	await bank.idle();
	assert.equal(bank.payment('in-000000001', 'isles')[1].state, 'done');
	assert.equal(s.chain.nfts.get(token), TREASURY);
	// A house deed is for pieces in its own world: it comes in only there, and is listed only there.
	bank.itemOut({ id: 'out-00000002', account: 'ada', to: address, item: 'Deed of a house of 6 pieces' });
	await bank.idle();
	const deed = bank.payment('out-00000002')[1].token;
	assert.deepEqual(await bank.itemsOf(address, 'isles'), []);
	assert.deepEqual(await bank.itemsOf(address), [{ token: deed, item: 'Deed of a house of 6 pieces' }]);
	const [no, why] = bank.itemIn({ id: 'in-000000002', account: 'bo', token: deed, world: 'isles' });
	assert.equal(no, 404);
	assert.match(why.error, /house deed/);
});

test('the sidecar tells each world\'s game server apart by its token', async () => {
	const s = setup();
	const worlds = createWorlds({ homeToken: TOKEN, list: WORLDS });
	const bank = s.make({ worlds });
	const handle = createSidecar({ token: TOKEN, game: 'Survival Game', balanceOf: async () => '0', wallets: s.wallets, bank, worlds });
	const server = http.createServer(handle);
	await new Promise((ok) => server.listen(0, '127.0.0.1', ok));
	const base = `http://127.0.0.1:${server.address().port}`;
	const api = async (token, p, init = {}) => {
		const res = await fetch(base + p, { ...init, headers: { authorization: `Bearer ${token}`, 'content-type': 'application/json' } });
		return { status: res.status, body: await res.json() };
	};
	try {
		assert.equal((await api('wrong-token-0123456789', '/api/bank')).status, 401);
		assert.equal((await api(NORTH, '/api/bank?account=ada')).body.world, 'The North');
		// Wallets: the North's "ada" is not the home world's.
		const home = (await api(TOKEN, '/api/wallet', { method: 'POST', body: JSON.stringify({ account: 'ada' }) })).body.address;
		const north = (await api(NORTH, '/api/wallet', { method: 'POST', body: JSON.stringify({ account: 'ada' }) })).body.address;
		assert.notEqual(home, north);
		assert.equal(s.wallets.addressOf('north:ada'), north);
		// A world cannot name another in what it sends.
		await api(NORTH, '/api/withdraw', { method: 'POST', body: JSON.stringify({ id: 'pay-00000001', account: 'ada', to: PLAYER, amount: 5, world: '' }) });
		await bank.idle();
		assert.equal((await api(NORTH, '/api/payment/pay-00000001')).body.state, 'done');
		assert.equal((await api(TOKEN, '/api/payment/pay-00000001')).status, 404);
		// A world's link challenge is its own, and its players sign for that world.
		const made = (await api(NORTH, '/api/challenge', { method: 'POST', body: JSON.stringify({ character: 'k', label: 'Ada' }) })).body;
		assert.equal((await api(TOKEN, `/api/link/${made.code}`)).body.state, 'gone');
		assert.equal((await api(NORTH, `/api/link/${made.code}`)).body.state, 'waiting');
		const words = await (await fetch(`${base}/link/${made.code}/message?address=${PLAYER}`)).json();
		assert.match(words.message, /in Survival Game \(The North\)\n/);
		// Only the home world sees every world.
		assert.equal((await api(NORTH, '/api/worlds')).status, 403);
		assert.equal((await api(TOKEN, '/api/worlds')).body.worlds.north.out_today, 5);
	} finally {
		server.close();
	}
});
