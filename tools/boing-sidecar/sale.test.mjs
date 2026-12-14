// The mini planets' sale, against a stand-in for the chain: a payment is
// checked, a random free planet minted to whoever paid, once; a bad or
// missing payment fails; a payment when all are gone is sent back; a
// restart carries on; and the mint page's routes answer.

import { test } from 'node:test';
import assert from 'node:assert/strict';
import http from 'node:http';
import { mkdtempSync } from 'node:fs';
import { tmpdir } from 'node:os';
import { join } from 'node:path';
import { createSale, PAYMENT_WAIT_MS } from './sale.mjs';
import { createPlanets, PLANETS } from './planets.mjs';
import { createSidecar } from './server.mjs';

const TREASURY = '0x' + '77'.repeat(32);
const ADA = '0x' + 'ab'.repeat(32);
const BEN = '0x' + 'cd'.repeat(32);
const ZERO = '0x' + '00'.repeat(32);
const ONE = 10n ** 18n;
const PRICE = 25n * ONE;
const tx = (n) => '0x' + n.toString(16).padStart(64, '0');

function fakeChain() {
	const chain = {
		treasury: TREASURY,
		owners: new Array(PLANETS).fill(ZERO),
		payments: new Map(),
		mints: [],
		refunds: [],
		failNextMint: false,
		async paymentOf(id) {
			return chain.payments.get(id) || null;
		},
		async planetOwner(n) {
			return chain.owners[n - 1];
		},
		async mintPlanet(to, n, hash, opts) {
			const tx_hash = '0x' + 'e0'.repeat(31) + n.toString(16).padStart(2, '0');
			await opts.onSigned({ signedHex: '0xsigned' + n, tx_hash, nonce: 1 });
			chain.mints.push({ to, n, hash });
			if (chain.failNextMint) {
				chain.failNextMint = false;
				throw new Error('node went away');
			}
			chain.owners[n - 1] = to;
			return { tx_hash };
		},
		async submit() {},
		async waitForReceipt() {
			return { success: true };
		},
		async payGas(to, amount, opts) {
			chain.refunds.push({ to, amount, id: opts.id });
			return { tx_hash: '0x' + 'fe'.repeat(32) };
		},
		isStaleNonce() {
			return false;
		},
	};
	return chain;
}

function make(chain, extra = {}) {
	let clock = 1_000_000;
	const planets = createPlanets({ chain, now: () => clock });
	const sale = createSale({ chain, planets, price: PRICE, now: () => clock, log: () => {}, pick: (list) => list[0], ...extra });
	return { sale, planets, pass: (ms) => (clock += ms) };
}

test('a payment is checked and a free planet minted to whoever paid, once', async () => {
	const chain = fakeChain();
	chain.owners[0] = BEN; // planet 1 is out already
	const { sale } = make(chain);
	chain.payments.set(tx(1), { from: ADA, to: TREASURY, amount: PRICE });
	const [status, first] = sale.claim({ tx: tx(1) });
	assert.equal(status, 200);
	assert.equal(first.state, 'checking');
	await sale.idle();
	const [, done] = sale.status(tx(1));
	assert.equal(done.state, 'done');
	assert.equal(done.wallet, ADA);
	assert.equal(done.planet.number, 2);
	assert.equal(done.planet.name, 'Velmere');
	assert.equal(chain.owners[1], ADA);
	// Claimed again, nothing more is minted.
	sale.claim({ tx: tx(1).toUpperCase().replace('0X', '0x') });
	await sale.idle();
	assert.equal(chain.mints.length, 1);
	assert.equal((await sale.info()).left, PLANETS - 2);
});

test('a payment not yet in a block is waited for, then given up on', async () => {
	const chain = fakeChain();
	const { sale, pass } = make(chain);
	sale.claim({ tx: tx(2) });
	await sale.idle();
	assert.equal(sale.status(tx(2))[1].state, 'checking');
	// It lands: the next settle sees it.
	chain.payments.set(tx(2), { from: ADA, to: TREASURY, amount: PRICE * 2n });
	sale.settleAll();
	await sale.idle();
	assert.equal(sale.status(tx(2))[1].state, 'done');
	// One that never lands fails after ten minutes.
	sale.claim({ tx: tx(3) });
	await sale.idle();
	pass(PAYMENT_WAIT_MS + 1);
	sale.settleAll();
	await sale.idle();
	assert.equal(sale.status(tx(3))[1].state, 'failed');
});

test('too little, or to someone else, is refused', async () => {
	const chain = fakeChain();
	const { sale } = make(chain);
	chain.payments.set(tx(4), { from: ADA, to: TREASURY, amount: PRICE - 1n });
	chain.payments.set(tx(5), { from: ADA, to: BEN, amount: PRICE });
	sale.claim({ tx: tx(4) });
	sale.claim({ tx: tx(5) });
	await sale.idle();
	assert.equal(sale.status(tx(4))[1].state, 'failed');
	assert.equal(sale.status(tx(5))[1].state, 'failed');
	assert.equal(chain.mints.length, 0);
	assert.equal(sale.claim({ tx: 'nonsense' })[0], 400);
	assert.equal(sale.status(tx(99))[0], 404);
});

test('when every planet is out, the payment is sent back', async () => {
	const chain = fakeChain();
	chain.owners.fill(BEN);
	const { sale } = make(chain);
	chain.payments.set(tx(6), { from: ADA, to: TREASURY, amount: PRICE });
	sale.claim({ tx: tx(6) });
	await sale.idle();
	const [, said] = sale.status(tx(6));
	assert.equal(said.state, 'refunded');
	assert.deepEqual(chain.refunds.map((r) => [r.to, r.amount]), [[ADA, PRICE]]);
	assert.equal((await sale.info()).left, 0);
});

test('two buyers at once never get the same planet', async () => {
	const chain = fakeChain();
	const { sale } = make(chain);
	chain.payments.set(tx(7), { from: ADA, to: TREASURY, amount: PRICE });
	chain.payments.set(tx(8), { from: BEN, to: TREASURY, amount: PRICE });
	sale.claim({ tx: tx(7) });
	sale.claim({ tx: tx(8) });
	await sale.idle();
	const a = sale.status(tx(7))[1].planet.number;
	const b = sale.status(tx(8))[1].planet.number;
	assert.notEqual(a, b);
});

test('a restart carries on from the sale file, and a failed send is tried again', async () => {
	const dir = mkdtempSync(join(tmpdir(), 'sale-'));
	const file = join(dir, 'sales.json');
	const chain = fakeChain();
	chain.failNextMint = true;
	const one = make(chain, { file });
	chain.payments.set(tx(9), { from: ADA, to: TREASURY, amount: PRICE });
	one.sale.claim({ tx: tx(9) });
	await one.sale.idle();
	assert.equal(one.sale.status(tx(9))[1].state, 'minting');
	// A new sidecar, from the same file: the signed mint is sent again and seen through.
	chain.owners[0] = ADA; // it did reach the chain after all
	const two = make(chain, { file });
	two.sale.settleAll();
	await two.sale.idle();
	assert.equal(two.sale.status(tx(9))[1].state, 'done');
	assert.equal(chain.mints.length, 1);
});

test('whoever runs the world can give a planet away', async () => {
	const chain = fakeChain();
	const { sale } = make(chain);
	const [status] = sale.gift({ id: 'gift-0001', to: BEN, planet: 7 });
	assert.equal(status, 200);
	await new Promise((ok) => setTimeout(ok, 20));
	await sale.idle();
	assert.equal(chain.owners[6], BEN);
	assert.equal(sale.gift({ id: 'x', to: BEN })[0], 400);
});

test('the mint page reads the price and claims through the sidecar', async () => {
	const chain = fakeChain();
	const { sale } = make(chain);
	const server = http.createServer(createSidecar({ token: 'test-token-0123456789', balanceOf: async () => '0', sale, mintOrigin: 'https://site.example' }));
	await new Promise((ok) => server.listen(0, '127.0.0.1', ok));
	const base = `http://127.0.0.1:${server.address().port}`;
	try {
		const info = await fetch(base + '/mint/info');
		assert.equal(info.headers.get('access-control-allow-origin'), 'https://site.example');
		const said = await info.json();
		assert.equal(said.price, PRICE.toString());
		assert.equal(said.price_boing, '25');
		assert.equal(said.treasury, TREASURY);
		assert.equal(said.left, PLANETS);
		assert.equal(said.total, PLANETS);
		assert.deepEqual(said.odds.map((o) => o.rarity), ['Common', 'Uncommon', 'Rare', 'Epic', 'Legendary']);
		chain.payments.set(tx(10), { from: ADA, to: TREASURY, amount: PRICE });
		const claimed = await fetch(base + '/mint/claim', { method: 'POST', headers: { 'content-type': 'application/json' }, body: JSON.stringify({ tx: tx(10) }) });
		assert.equal(claimed.status, 200);
		await sale.idle();
		const now = await (await fetch(`${base}/mint/claim/${tx(10)}`)).json();
		assert.equal(now.state, 'done');
		const pre = await fetch(base + '/mint/claim', { method: 'OPTIONS' });
		assert.equal(pre.status, 204);
	} finally {
		server.close();
	}
	const closed = http.createServer(createSidecar({ token: 'test-token-0123456789', balanceOf: async () => '0' }));
	await new Promise((ok) => closed.listen(0, '127.0.0.1', ok));
	try {
		assert.equal((await fetch(`http://127.0.0.1:${closed.address().port}/mint/info`)).status, 404);
	} finally {
		closed.close();
	}
});
