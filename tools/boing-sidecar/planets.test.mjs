// Mini planets: their traits agree with the game's, and who holds which is
// read from (a stand-in for) the chain and served at /api/planets.

import { test } from 'node:test';
import assert from 'node:assert/strict';
import http from 'node:http';
import { createSidecar } from './server.mjs';
import { createPlanets, planetTraits, planetRarity, planetLook, planetName, planetToken, planetMetadataHash, planetRoll, PLANETS, OWNERS_MS } from './planets.mjs';

const TOKEN = 'test-token-0123456789';
const ADA = '0x' + 'ab'.repeat(32);
const BEN = '0x' + 'cd'.repeat(32);
const ZERO = '0x' + '00'.repeat(32);

test("a planet's traits are the game's", () => {
	// The game's --test-planets prints the same counts and planet 7 (src/realms.gd).
	const rarities = [0, 0, 0, 0, 0];
	const looks = [0, 0, 0];
	const names = new Set();
	for (let n = 1; n <= PLANETS; n++) {
		rarities[planetRarity(n)] += 1;
		looks[planetLook(n) - 1] += 1;
		names.add(planetName(n));
	}
	assert.deepEqual(rarities, [111, 79, 41, 19, 6]);
	assert.deepEqual(looks, [90, 86, 80]);
	assert.equal(names.size, PLANETS);
	assert.deepEqual(planetTraits(7), { number: 7, name: 'Thalane', rarity: 'Legendary', look: 'rime' });
	assert.deepEqual(planetTraits(1), { number: 1, name: 'Eoora', rarity: 'Common', look: 'ember' });
	assert.equal(planetRoll(1, 104729), 85297);
	assert.throws(() => planetTraits(0));
	assert.throws(() => planetTraits(PLANETS + 1));
});

test("a planet's token is its number, and its metadata hash says what it is", () => {
	assert.equal(planetToken(7), '0x' + '0'.repeat(63) + '7');
	assert.equal(planetToken(256), '0x' + '0'.repeat(61) + '100');
	assert.match(planetMetadataHash('Survival Game', 7), /^0x[0-9a-f]{64}$/);
	assert.notEqual(planetMetadataHash('Survival Game', 7), planetMetadataHash('Survival Game', 8));
});

/** A stand-in for the collection on the chain: owners of planets 1, 2, 3... */
function fakeChain(owners) {
	const chain = {
		owners,
		reads: 0,
		async planetOwner(n) {
			chain.reads += 1;
			return chain.owners[n - 1] ?? ZERO;
		},
	};
	return chain;
}

test('who holds which planet is read from the chain, at most once a minute', async () => {
	let clock = 0;
	const chain = fakeChain([ADA, BEN, ADA.toUpperCase().replace('0X', '0x')]);
	const planets = createPlanets({ chain, now: () => clock });
	assert.deepEqual(await planets.of(ADA), [1, 3]);
	assert.deepEqual(await planets.of(BEN), [2]);
	assert.equal(chain.reads, PLANETS);
	assert.equal((await planets.unminted()).length, PLANETS - 3);
	// Ben sells planet 2 to Ada; nothing changes until the minute is up.
	chain.owners[1] = ADA;
	assert.deepEqual(await planets.of(BEN), [2]);
	// Once it is, the last owners answer at once while the chain is read again.
	clock += OWNERS_MS;
	assert.deepEqual(await planets.of(BEN), [2]);
	await new Promise((ok) => setTimeout(ok, 20));
	assert.deepEqual(await planets.of(BEN), []);
	assert.deepEqual(await planets.of(ADA), [1, 2, 3]);
	assert.equal(chain.reads, 2 * PLANETS);
	// Asked at once by two, the chain is read once.
	clock += OWNERS_MS;
	await Promise.all([planets.of(ADA), planets.of(BEN)]);
	await new Promise((ok) => setTimeout(ok, 20));
	assert.equal(chain.reads, 3 * PLANETS);
});

test('a slow or failed read of the owners never holds up an answer', async () => {
	let clock = 0;
	const chain = fakeChain([ADA]);
	const planets = createPlanets({ chain, now: () => clock });
	planets.warm();
	assert.deepEqual(await planets.of(ADA), [1]);
	assert.equal(chain.reads, PLANETS);
	// The node stops answering: the last owners still answer, straight away.
	let release;
	chain.planetOwner = () => new Promise((ok, no) => (release = no));
	clock += OWNERS_MS;
	assert.deepEqual(await planets.of(ADA), [1]);
	release(new Error('node down'));
	await new Promise((ok) => setTimeout(ok, 20));
	assert.deepEqual(await planets.of(ADA), [1]);
});

async function start(planets) {
	const server = http.createServer(createSidecar({ token: TOKEN, balanceOf: async () => '0', planets }));
	await new Promise((ok) => server.listen(0, '127.0.0.1', ok));
	const base = `http://127.0.0.1:${server.address().port}`;
	const api = async (path) => {
		const res = await fetch(base + path, { headers: { authorization: `Bearer ${TOKEN}` } });
		return { status: res.status, body: await res.json() };
	};
	return { server, api };
}

test('the game asks which planets an address holds', async () => {
	const s = await start(createPlanets({ chain: fakeChain([BEN, ADA]) }));
	try {
		assert.deepEqual((await s.api(`/api/planets/${ADA}`)).body, { planets: [2] });
		assert.deepEqual((await s.api(`/api/planets/${'0x' + 'EF'.repeat(32)}`)).body, { planets: [] });
		assert.equal((await s.api('/api/bank')).body.planets, true);
		assert.equal((await s.api('/api/planets/0x12')).status, 404);
	} finally {
		s.server.close();
	}
	const none = await start(null);
	try {
		assert.deepEqual((await none.api(`/api/planets/${ADA}`)).body, { planets: [] });
		assert.equal((await none.api('/api/bank')).body.planets, false);
	} finally {
		none.server.close();
	}
	const down = await start(createPlanets({ chain: { planetOwner: async () => { throw new Error('offline'); } } }));
	try {
		assert.equal((await down.api(`/api/planets/${ADA}`)).status, 502);
	} finally {
		down.server.close();
	}
});
