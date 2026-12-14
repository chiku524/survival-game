// Mini planets: the world's own NFT collection, one NFT for each planet.
//
// Planet N is the NFT whose token id is N (as a 32-byte word), from 1 to
// PLANETS. Whoever holds it, in their game wallet or a wallet linked at the
// bank, can fly a star skiff to it in the game (src/realms.gd, src/voyage.gd).
//
// Everything about a planet is worked out from its number alone, here and in
// the game alike: its rarity, which moon it looks like, and its name. The
// game draws the same numbers (Realms.planet_roll); a test below checks that
// the two agree. Each NFT carries a metadata hash of what its planet is, so
// that anyone can check it on the chain.
//
// They are minted by the treasury (the collection's admin): sold on the mint
// page (sale.mjs), or handed out with mint-planets.mjs, each time a planet
// not yet minted, drawn at random. The owner of every planet is read from
// the chain; one never minted is held by the zero account.

import { blake3 } from '@noble/hashes/blake3.js';
import { fetchReferenceNftV4Token } from '@boing-network/boing-sdk';

/** How many planets there are: the most the collection will ever hold. */
export const PLANETS = 256;
/** The rarities, and how many planets of every thousand are of each. */
export const RARITY = ['Common', 'Uncommon', 'Rare', 'Epic', 'Legendary'];
const RARITY_ODDS = [400, 300, 180, 90, 30];
/** Which moon each look is. */
export const LOOK = ['', 'ember', 'glimmer', 'rime'];
const NAME_START = ['Vel', 'Or', 'Sel', 'Thal', 'Ny', 'Ar', 'Ish', 'Mor', 'Zan', 'Eo', 'Lu', 'Kae', 'Ser', 'Ul', 'Tor', 'Ves'];
const NAME_END = ['mere', 'dis', 'vos', 'ith', 'ane', 'ora', 'yx', 'ell', 'una', 'ost', 'ari', 'en', 'oth', 'ia', 'ux', 'ae'];
/** How long what an address holds is trusted before the chain is read again. */
export const OWNERS_MS = 60 * 1000;

/** A number drawn from a planet's number and a salt, 0 to 99999: Realms.planet_roll in the game. */
export function planetRoll(n, salt) {
	let x = (n * 40503 + salt) >>> 0;
	for (let i = 0; i < 2; i++) {
		x = Math.imul((x >>> 16) ^ x, 0x45d9f3b) >>> 0;
	}
	return (((x >>> 16) ^ x) >>> 0) % 100000;
}

/** A planet's rarity, 0 (Common) to 4 (Legendary). */
export function planetRarity(n) {
	let roll = planetRoll(n, 104729) % 1000;
	for (let r = 0; r < RARITY_ODDS.length; r++) {
		roll -= RARITY_ODDS[r];
		if (roll < 0) {
			return r;
		}
	}
	return 0;
}

/** Which moon a planet looks like: 1 (ember), 2 (glimmer), 3 (rime). */
export function planetLook(n) {
	return 1 + (Math.floor(planetRoll(n, 52361) / 7) % 3);
}

/** A planet's name; every planet's is its own. */
export function planetName(n) {
	const deal = ((n - 1) * 167 + 89) % 256;
	return NAME_START[deal % 16] + NAME_END[Math.floor(deal / 16)];
}

/** Everything about planet `n`, as its NFT describes it. */
export function planetTraits(n) {
	if (!Number.isInteger(n) || n < 1 || n > PLANETS) {
		throw new Error(`a planet's number is 1 to ${PLANETS}`);
	}
	return { number: n, name: planetName(n), rarity: RARITY[planetRarity(n)], look: LOOK[planetLook(n)] };
}

/** Planet `n`'s token id: the number as a 32-byte word. */
export function planetToken(n) {
	return '0x' + BigInt(n).toString(16).padStart(64, '0');
}

/** The metadata hash planet `n`'s NFT carries: BLAKE3 of what it is. */
export function planetMetadataHash(game, n) {
	return '0x' + Buffer.from(blake3(new TextEncoder().encode(JSON.stringify({ game, planet: planetTraits(n) })))).toString('hex');
}

const ZERO = '0x' + '00'.repeat(32);

/**
 * Who holds which planet, read from the chain. `chain` gives
 * `planetOwner(n)`. Every owner is read again at most once a minute, all at
 * once, whoever asks.
 */
export function createPlanets({ chain, now = Date.now }) {
	let owners = null; // [owner of 1, owner of 2, ...]
	let at = 0;
	let reading = null;

	async function readAll() {
		const out = [];
		// A few at a time, so as not to flood the node.
		for (let first = 1; first <= PLANETS; first += 16) {
			const batch = [];
			for (let n = first; n < first + 16 && n <= PLANETS; n++) {
				batch.push(chain.planetOwner(n));
			}
			out.push(...(await Promise.all(batch)));
		}
		owners = out.map((o) => String(o).toLowerCase());
		at = now();
	}

	// Reads every owner again, at most one read at a time. A failed read keeps
	// the last owners and is tried again on the next ask.
	function refresh() {
		if (!reading) {
			reading = readAll().finally(() => {
				reading = null;
			});
			reading.catch((e) => console.error(`planets: owners not read: ${e.message || e}`));
		}
		return reading;
	}

	// Only the very first read is waited for. After that, a stale read is
	// refreshed in the background and the last owners answer at once, so no
	// buyer waits for 256 reads.
	async function fresh() {
		if (!owners) {
			await refresh();
		} else if (now() - at >= OWNERS_MS) {
			refresh();
		}
	}

	return {
		/** Starts the first read, so the first visitor need not wait for it. */
		warm() {
			refresh();
		},

		/** The planets `address` holds, by number, lowest first. */
		async of(address) {
			await fresh();
			const out = [];
			owners.forEach((owner, i) => {
				if (owner === address) {
					out.push(i + 1);
				}
			});
			return out;
		},

		/** The planets never minted, by number, as last read. */
		async unminted() {
			await fresh();
			const out = [];
			owners.forEach((owner, i) => {
				if (owner === ZERO) {
					out.push(i + 1);
				}
			});
			return out;
		},

		/** Note a planet just minted, before the next read sees it. */
		note(n, owner) {
			if (owners) {
				owners[n - 1] = String(owner).toLowerCase();
			}
		},
	};
}

/** What createPlanets needs, read from the collection at `address` on the real chain. */
export function planetsOnChain(client, address) {
	const collection = String(address || '').toLowerCase();
	if (!/^0x[0-9a-f]{64}$/.test(collection)) {
		throw new Error('BOING_PLANETS must be 0x and 64 hex digits');
	}
	return {
		collection,
		async planetOwner(n) {
			return (await fetchReferenceNftV4Token(client, collection, planetToken(n))).owner;
		},
	};
}
