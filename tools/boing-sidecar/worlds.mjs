// More worlds (phase 5 of the plan): one sidecar, one token, one treasury,
// for every official world.
//
// The treasury key signs every payment, and a key's transactions must go out
// in nonce order. Two sidecars signing with the same treasury key would hand
// out the same nonce twice, and one of each pair of payments would be lost.
// So the sidecar that holds the treasury (the home sidecar) is the one every
// world talks to, each world's game server with its own token:
//
//   - The home world uses BOING_SIDECAR_TOKEN, as before, and its accounts,
//     wallets and payments are named as they always were.
//   - Each other world is listed in the worlds file (BOING_WORLDS_FILE), with
//     its own token. Its accounts are kept apart from every other world's
//     ("north:ada" is not the home world's "ada"), and so are its payment ids,
//     wallets, titles and charters.
//   - Each other world has a daily cap: the most coins its players can take
//     out of the treasury in a day, all together. A world server whose token
//     leaks can lose no more than that.
//   - What is on the chain is the same for every world. Coins taken out in one
//     world can be brought into another, and so can rare finds.
//
// The worlds file is JSON, kept beside the sidecar and never committed:
//
//   {
//     "north": { "token": "a long random token", "label": "The North", "dailyCap": 50000 },
//     "isles": { "token": "another one", "label": "The Isles" }
//   }
//
// A world's name is 1 to 24 lowercase letters, digits or hyphens. Its label is
// what players see (in the message they sign, and in chronicle titles).

import { readFileSync, existsSync } from 'node:fs';

/** A world's name in the worlds file. */
const WORLD = /^[a-z0-9-]{1,24}$/;
/** A world's daily cap when the worlds file gives none. */
export const DEFAULT_DAILY_CAP = 50_000;

/** The home world: the one whose token is BOING_SIDECAR_TOKEN. */
export const HOME = '';

/** An account as the sidecar keeps it: bare in the home world, "world:account" in another. */
export function scoped(world, account) {
	return world ? `${world}:${account}` : account;
}

/** A payment's key in the record: the game's id in the home world, "world/id" in another. */
export function paymentKey(world, id) {
	return world ? `${world}/${id}` : id;
}

/**
 * The worlds, from `list` (the parsed worlds file) and the home world's
 * token. Gives {byToken(token) -> world or null, label(world), cap(world),
 * names()}. Throws if the list is not right, so that a bad file stops the
 * sidecar at start rather than letting a world in under the wrong name.
 */
export function createWorlds({ homeToken, homeLabel = '', list = {} }) {
	const worlds = new Map();
	worlds.set(HOME, { token: homeToken, label: homeLabel, dailyCap: null });
	const tokens = new Set([homeToken]);
	for (const [name, w] of Object.entries(list || {})) {
		if (!WORLD.test(name)) {
			throw new Error(`world "${name}": a name is 1 to 24 lowercase letters, digits or hyphens`);
		}
		const token = String(w?.token ?? '');
		if (token.length < 16) {
			throw new Error(`world "${name}": its token must be 16 characters or more`);
		}
		if (tokens.has(token)) {
			throw new Error(`world "${name}": its token is another world's too`);
		}
		tokens.add(token);
		const cap = w?.dailyCap ?? DEFAULT_DAILY_CAP;
		if (!Number.isInteger(cap) || cap < 0) {
			throw new Error(`world "${name}": dailyCap is a whole number of coins`);
		}
		const label = String(w?.label ?? name).replace(/[\r\n]/g, ' ').trim().slice(0, 40) || name;
		worlds.set(name, { token, label, dailyCap: cap });
	}
	return {
		/** Every world's token, with its world, for checking a request's token against each. */
		tokens() {
			return [...worlds].map(([name, w]) => [w.token, name]);
		},
		label(world) {
			return worlds.get(world)?.label ?? '';
		},
		/** Most coins the world's players take out in a day, all together; null for no cap. */
		cap(world) {
			return worlds.get(world)?.dailyCap ?? null;
		},
		names() {
			return [...worlds.keys()];
		},
	};
}

/** The worlds file, read; {} if there is none. */
export function readWorldsFile(file) {
	if (!file || !existsSync(file)) {
		return {};
	}
	return JSON.parse(readFileSync(file, 'utf8'));
}
