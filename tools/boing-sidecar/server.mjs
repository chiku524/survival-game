// Links players' BOING wallets to their characters, for the game server.
//
// The game server (Godot) cannot check an Ed25519 signature over BLAKE3, and a
// desktop game cannot talk to a browser wallet, so this small service sits
// beside it:
//
//   1. The game server asks for a challenge for a character (POST /api/challenge)
//      and shows the player the link it gets back.
//   2. The player opens the link in a browser with Boing Express. The page asks
//      the wallet for its address, then has it sign a message naming the
//      character and a one-off nonce (boing_signMessage).
//   3. This service checks the signature (Ed25519 over BLAKE3 of the message,
//      the address being the public key) and marks the challenge linked.
//   4. The game server asks how the challenge went (GET /api/link/CODE) and,
//      once it is linked, keeps the address with the character.
//
// It also reads an address's BOING balance for the game (GET /api/balance/ADDR).
//
// And it keeps a game wallet for each account (wallets.mjs): a key made when
// the account is made (POST /api/wallet), sealed, and never sent to the game.
// A player can take the key out through a one-off page (POST
// /api/wallet/export gives the link) to hold the wallet in Boing Express.
//
// And, given a treasury key and the game coin's token (BOING_TREASURY_SECRET
// and BOING_TOKEN; see deploy-token.mjs), it moves coins between the game and
// BOING at the town bank (bank.mjs): POST /api/withdraw and /api/deposit start
// a payment, GET /api/payment/ID says how it is going, and GET /api/bank says
// whether coins move here at all and how many an account can still take out
// today. Rare finds go out as NFTs and come back in (POST /api/item/out and
// /api/item/in, GET /api/items/ADDRESS lists those an address holds), and
// titles are minted as soulbound items (POST /api/title), where the sidecar
// has their contracts (deploy-collections.mjs). And for the world: a charter
// for each civilization founded (POST /api/charter), each season's chronicle
// as a media blob (POST /api/chronicle), and civilizations' .boing names
// (POST /api/name).
//
// Everything under /api needs the shared token: `Authorization: Bearer TOKEN`.
// The /link pages are for players and need nothing.
//
// One sidecar serves every official world (worlds.mjs): the one that holds
// the treasury, since only one thing may sign with its key. Each other world's
// game server has a token of its own, listed in the worlds file, and its
// accounts, wallets and payments are kept apart from every other world's.
//
// Settings, from the environment:
//   BOING_SIDECAR_TOKEN   the shared token (required)
//   BOING_SIDECAR_PORT    port to listen on (8787)
//   BOING_SIDECAR_HOST    address to listen on (0.0.0.0)
//   BOING_PUBLIC_URL      the address players open, as they reach this service
//                         (http://localhost:PORT)
//   BOING_RPC_URL         the BOING JSON-RPC node (https://testnet-rpc.boing.network/)
//   BOING_GAME_NAME       the name the signed message gives the game (Survival Game)
//   BOING_WALLET_SECRET   what game wallets are sealed under, 32 characters or
//                         more (required for game wallets; without it there are none)
//   BOING_WALLET_FILE     where game wallets are kept (wallets.json, beside this)
//   BOING_TREASURY_SECRET the treasury key, which holds the game coin (none:
//                         coins do not move)
//   BOING_TOKEN           the game coin's token address
//   BOING_PAYMENT_FILE    where payments are recorded (payments.json, beside this)
//   BOING_DAILY_LIMIT     most coins an account takes out in a day (5000)
//   BOING_ITEMS_NFT       the rare finds' NFT collection (none: they stay in the game)
//   BOING_TITLES          the titles' soulbound items contract (none: titles stay in the game)
//   BOING_WORLDS_FILE     the other official worlds and their tokens (worlds.json,
//                         beside this; none there: only the home world)
//   BOING_PLANETS         the mini planets' NFT collection (none: no planets)
//   BOING_PLANET_PRICE    what a planet costs on the mint page, in BOING (25);
//                         the sale needs BOING_PLANETS and the treasury
//   BOING_SALE_FILE       where sales are kept (sales.json, beside this)
//   BOING_MINT_ORIGIN     the site the mint page is on, let call /mint (*)

import http from 'node:http';
import { randomBytes, timingSafeEqual } from 'node:crypto';
import { readFile } from 'node:fs/promises';
import { fileURLToPath } from 'node:url';
import path from 'node:path';
import * as ed from '@noble/ed25519';
import { blake3 } from '@noble/hashes/blake3.js';
import { createClient, formatBoing, parseBoing, hexToBytes } from '@boing-network/boing-sdk';
import { createWalletStore } from './wallets.mjs';
import { createBank, SETTLE_MS } from './bank.mjs';
import { createChain } from './chain.mjs';
import { createWorlds, readWorldsFile, scoped, HOME } from './worlds.mjs';
import { createPlanets, planetsOnChain, PLANETS, RARITY } from './planets.mjs';
import { createSale } from './sale.mjs';

/** How long a player has to sign, from when the game asked. */
export const CHALLENGE_MS = 10 * 60 * 1000;
/** How long a signed challenge waits for the game server to collect it. */
export const COLLECT_MS = 30 * 60 * 1000;
/** Most challenges held at once; the oldest go first past this. */
export const MOST_CHALLENGES = 2000;
/** Wrong signatures a challenge takes before it is thrown away. */
export const MOST_TRIES = 5;
/** How long an export link lasts. It also works only once. */
export const EXPORT_MS = 10 * 60 * 1000;
/** Testnet 6913. */
export const CHAIN_ID = 6913;

const ADDRESS = /^0x[0-9a-f]{64}$/;
const SIGNATURE = /^0x[0-9a-f]{128}$/;
const CODE = /^[A-Z2-9]{8}$/;
// No 0/O or 1/I, which are read wrong when typed.
const CODE_LETTERS = 'ABCDEFGHJKLMNPQRSTUVWXYZ23456789';
const SDK_FILES = new Set(['boingWebWallet.js', 'walletProvider.js']);
const HERE = path.dirname(fileURLToPath(import.meta.url));

/** The exact words a player signs. Built the same way when it is checked. */
export function linkMessage(game, label, address, nonce) {
	return `Link this BOING wallet to ${label} in ${game}\nAddress: ${address}\nNonce: ${nonce}\nChain: ${CHAIN_ID}`;
}

/** True if `signature` is `address` signing `message` (Ed25519 over BLAKE3 of the UTF-8 bytes). */
export async function verifySignIn(address, message, signature) {
	if (!ADDRESS.test(address) || !SIGNATURE.test(signature)) {
		return false;
	}
	try {
		const digest = blake3(new TextEncoder().encode(message));
		return await ed.verifyAsync(hexToBytes(signature), digest, hexToBytes(address));
	} catch {
		return false;
	}
}

function newCode() {
	const bytes = randomBytes(8);
	let code = '';
	for (const b of bytes) {
		code += CODE_LETTERS[b % CODE_LETTERS.length];
	}
	return code;
}

function sameToken(given, token) {
	const a = Buffer.from(given || '');
	const b = Buffer.from(token);
	return a.length === b.length && timingSafeEqual(a, b);
}

/**
 * The service, as a request handler. `options`:
 *   token      the shared token for /api (required)
 *   publicUrl  the address players open
 *   game       the game's name in the signed message
 *   balanceOf  async (address) => base units as a decimal string
 *   wallets    the game wallets (createWalletStore), or none
 *   bank       coins in and out (createBank), or none
 *   coinsOf    async (address) => coins (token units) held, as a bigint, or none
 *   worlds     the other official worlds (worlds.mjs), each with its own
 *              token; none: only the home world, whose token is `token`
 *   planets    who holds which mini planet (planets.mjs), or none
 *   sale       the mini planets' sale (sale.mjs), or none
 *   mintOrigin the site the mint page is on, let call /mint from a browser (*)
 *   now        () => milliseconds, for tests
 */
export function createSidecar(options) {
	if (!options.token || options.token.length < 16) {
		throw new Error('BOING_SIDECAR_TOKEN must be set, 16 characters or more');
	}
	const worlds = options.worlds || createWorlds({ homeToken: options.token });
	const publicUrl = (options.publicUrl || 'http://localhost:8787').replace(/\/+$/, '');
	const game = options.game || 'Survival Game';
	const now = options.now || Date.now;
	const balanceOf = options.balanceOf;
	// code -> {character, label, nonce, made, tries, address?, linked?}
	const challenges = new Map();
	const wallets = options.wallets || null;
	const bank = options.bank || null;
	const coinsOf = options.coinsOf || null;
	const planets = options.planets || null;
	const sale = options.sale || null;
	const mintOrigin = options.mintOrigin || '*';
	// code -> {account, made}: export links not yet used.
	const exports = new Map();

	function tidy() {
		const at = now();
		for (const [code, c] of challenges) {
			if (at - c.made > (c.linked ? CHALLENGE_MS + COLLECT_MS : CHALLENGE_MS)) {
				challenges.delete(code);
			}
		}
		// A Map keeps the order things were put in, so the first are the oldest.
		while (challenges.size >= MOST_CHALLENGES) {
			challenges.delete(challenges.keys().next().value);
		}
		for (const [code, e] of exports) {
			if (at - e.made > EXPORT_MS) {
				exports.delete(code);
			}
		}
	}

	function freshCode() {
		let code = newCode();
		while (challenges.has(code) || exports.has(code)) {
			code = newCode();
		}
		return code;
	}

	/** The world a token is for, or null. Every world's token is checked, so how long this takes says nothing about which. */
	function worldOf(given) {
		let found = null;
		for (const [t, name] of worlds.tokens()) {
			if (sameToken(given, t) && found === null) {
				found = name;
			}
		}
		return found;
	}

	/** The game's name as a world's players see it: "Survival Game (The North)". */
	function gameIn(world) {
		return world === HOME ? game : `${game} (${worlds.label(world)})`;
	}

	async function api(req, res, url) {
		const auth = req.headers.authorization || '';
		const world = worldOf(auth.replace(/^Bearer\s+/i, ''));
		if (world === null) {
			return send(res, 401, { error: 'unauthorized' });
		}
		// What a world's game server sends is that world's: its accounts and
		// payments are kept apart from every other world's.
		const readBody = async (most) => ({ ...(await readJson(req, most)), world });
		if (req.method === 'POST' && url.pathname === '/api/challenge') {
			const body = await readJson(req);
			const character = String(body?.character ?? '').slice(0, 64);
			const label = String(body?.label ?? '').replace(/[\r\n]/g, ' ').trim().slice(0, 40);
			if (!character || !label) {
				return send(res, 400, { error: 'character and label are needed' });
			}
			tidy();
			const code = freshCode();
			challenges.set(code, { world, character, label, nonce: randomBytes(16).toString('hex'), made: now(), tries: 0 });
			return send(res, 200, { code, url: `${publicUrl}/link/${code}`, seconds: CHALLENGE_MS / 1000 });
		}
		let m = url.pathname.match(/^\/api\/link\/([A-Z2-9]{8})$/);
		if (req.method === 'GET' && m) {
			tidy();
			const c = challenges.get(m[1]);
			if (!c || c.world !== world) {
				return send(res, 200, { state: 'gone' });
			}
			if (!c.linked) {
				return send(res, 200, { state: 'waiting' });
			}
			// Told once: a challenge links one character, one time.
			challenges.delete(m[1]);
			return send(res, 200, { state: 'linked', character: c.character, address: c.address });
		}
		if (req.method === 'POST' && (url.pathname === '/api/wallet' || url.pathname === '/api/wallet/export')) {
			if (!wallets) {
				return send(res, 404, { error: 'this service keeps no game wallets' });
			}
			const body = await readJson(req);
			const raw = String(body?.account ?? '');
			if (!raw || raw.length > 64) {
				return send(res, 400, { error: 'account is needed' });
			}
			const account = scoped(world, raw);
			if (url.pathname === '/api/wallet') {
				return send(res, 200, await wallets.make(account));
			}
			if (!wallets.addressOf(account)) {
				return send(res, 404, { error: 'that account has no game wallet' });
			}
			tidy();
			// One export link at a time for an account.
			for (const [old, e] of exports) {
				if (e.account === account) {
					exports.delete(old);
				}
			}
			const code = freshCode();
			exports.set(code, { account, made: now() });
			return send(res, 200, { code, url: `${publicUrl}/export/${code}`, seconds: EXPORT_MS / 1000 });
		}
		m = url.pathname.match(/^\/api\/balance\/(0x[0-9a-fA-F]{64})$/);
		if (req.method === 'GET' && m) {
			try {
				const address = m[1].toLowerCase();
				const [base, coins] = await Promise.all([balanceOf(address), coinsOf ? coinsOf(address) : null]);
				const said = { balance: String(base), boing: formatBoing(BigInt(base), { maxFractionDigits: 4 }) };
				if (coins !== null) {
					said.coins = String(coins);
				}
				return send(res, 200, said);
			} catch (err) {
				return send(res, 502, { error: 'the BOING node did not answer', detail: String(err?.message ?? err).slice(0, 200) });
			}
		}
		if (req.method === 'GET' && url.pathname === '/api/bank') {
			const account = String(url.searchParams.get('account') || '');
			const said = bank ? { ...bank.kinds(), left: account ? bank.leftToday(account, world) : null } : { coins: false, items: false, titles: false, chronicles: false, names: false };
			return send(res, 200, { ...said, planets: !!planets, world: world === HOME ? '' : worlds.label(world) });
		}
		if (req.method === 'GET' && url.pathname === '/api/worlds') {
			// Only the home world's game server (whoever runs the treasury) sees every world.
			if (world !== HOME) {
				return send(res, 403, { error: 'only the home world sees every world' });
			}
			return send(res, 200, { worlds: bank ? bank.worldsToday() : {} });
		}
		if (req.method === 'POST' && (url.pathname === '/api/withdraw' || url.pathname === '/api/deposit')) {
			if (!bank) {
				return send(res, 404, { error: 'coins do not move here' });
			}
			const body = await readBody();
			const [status, said] = url.pathname === '/api/withdraw' ? bank.withdraw(body) : bank.deposit(body);
			return send(res, status, said);
		}
		const kinds = { '/api/item/out': 'itemOut', '/api/item/in': 'itemIn', '/api/title': 'title', '/api/charter': 'charter', '/api/chronicle': 'chronicle', '/api/name': 'name' };
		if (req.method === 'POST' && kinds[url.pathname]) {
			if (!bank) {
				return send(res, 404, { error: 'nothing goes on the chain here' });
			}
			// A season's chronicle is longer than anything else sent here.
			const [status, said] = bank[kinds[url.pathname]](await readBody(url.pathname === '/api/chronicle' ? 256 * 1024 : 4096));
			return send(res, status, said);
		}
		m = url.pathname.match(/^\/api\/items\/(0x[0-9a-fA-F]{64})$/);
		if (req.method === 'GET' && m) {
			if (!bank) {
				return send(res, 200, { items: [] });
			}
			try {
				return send(res, 200, { items: await bank.itemsOf(m[1].toLowerCase(), world) });
			} catch (err) {
				return send(res, 502, { error: 'the BOING node did not answer', detail: String(err?.message ?? err).slice(0, 200) });
			}
		}
		if (req.method === 'POST' && url.pathname === '/api/planet/gift') {
			if (!sale) {
				return send(res, 404, { error: 'planets are not sold or given here' });
			}
			const [status, said] = sale.gift(await readBody());
			return send(res, status, said);
		}
		m = url.pathname.match(/^\/api\/planets\/(0x[0-9a-fA-F]{64})$/);
		if (req.method === 'GET' && m) {
			if (!planets) {
				return send(res, 200, { planets: [] });
			}
			try {
				return send(res, 200, { planets: await planets.of(m[1].toLowerCase()) });
			} catch (err) {
				return send(res, 502, { error: 'the BOING node did not answer', detail: String(err?.message ?? err).slice(0, 200) });
			}
		}
		m = url.pathname.match(/^\/api\/payment\/([A-Za-z0-9_-]{8,64})$/);
		if (req.method === 'GET' && m) {
			if (!bank) {
				return send(res, 404, { error: 'coins do not move here' });
			}
			const [status, said] = bank.payment(m[1], world);
			return send(res, status, said);
		}
		return send(res, 404, { error: 'not found' });
	}

	async function link(req, res, url) {
		const m = url.pathname.match(/^\/link\/([A-Za-z2-9]{8})(\/message)?$/);
		if (!m) {
			return send(res, 404, { error: 'not found' });
		}
		const code = m[1].toUpperCase();
		tidy();
		const c = CODE.test(code) ? challenges.get(code) : undefined;
		if (req.method === 'GET' && !m[2]) {
			return page(res, c ? 200 : 404, c ? linkPage(c.label, gameIn(c.world)) : gonePage('Links last ten minutes and work once. Ask for a new one at the bank in the game.'));
		}
		if (!c) {
			return send(res, 410, { error: 'This link has run out. Ask for a new one at the bank.' });
		}
		if (c.linked) {
			return send(res, 409, { error: 'This link has been used already.' });
		}
		if (req.method === 'GET' && m[2]) {
			const address = String(url.searchParams.get('address') || '').toLowerCase();
			if (!ADDRESS.test(address)) {
				return send(res, 400, { error: 'That is not a BOING address.' });
			}
			return send(res, 200, { message: linkMessage(gameIn(c.world), c.label, address, c.nonce) });
		}
		if (req.method === 'POST' && !m[2]) {
			const body = await readJson(req);
			const address = String(body?.address ?? '').toLowerCase();
			const signature = String(body?.signature ?? '').toLowerCase();
			const good = await verifySignIn(address, linkMessage(gameIn(c.world), c.label, address, c.nonce), signature);
			if (!good) {
				c.tries += 1;
				if (c.tries >= MOST_TRIES) {
					challenges.delete(code);
				}
				return send(res, 400, { error: 'The signature did not match. Try again.' });
			}
			c.linked = true;
			c.address = address;
			return send(res, 200, { linked: true, label: c.label });
		}
		return send(res, 405, { error: 'not allowed' });
	}

	async function exportKey(req, res, url) {
		const m = url.pathname.match(/^\/export\/([A-Za-z2-9]{8})$/);
		if (!m || !wallets) {
			return send(res, 404, { error: 'not found' });
		}
		const code = m[1].toUpperCase();
		tidy();
		const e = exports.get(code);
		if (req.method === 'GET') {
			// The page only offers to show the key, so that something that
			// fetches links to preview them does not use the link up.
			return page(res, e ? 200 : 404, e ? exportPage(wallets.addressOf(e.account)) : gonePage('Export links last ten minutes and work once. Ask for a new one at the bank in the game.'));
		}
		if (req.method === 'POST') {
			if (!e) {
				return send(res, 410, { error: 'This link has run out, or has been used. Ask for a new one at the bank.' });
			}
			exports.delete(code);
			return send(res, 200, { address: wallets.addressOf(e.account), secret: await wallets.secretOf(e.account) });
		}
		return send(res, 405, { error: 'not allowed' });
	}

	/** The mint page's calls, from the game's site: public, and let in from `mintOrigin`. */
	async function mint(req, res, url) {
		const cors = { 'access-control-allow-origin': mintOrigin, 'access-control-allow-methods': 'GET, POST', 'access-control-allow-headers': 'content-type', vary: 'origin' };
		if (req.method === 'OPTIONS') {
			res.writeHead(204, cors);
			return res.end();
		}
		if (!sale) {
			return send(res, 404, { error: 'planets are not on sale here' }, cors);
		}
		if (req.method === 'GET' && url.pathname === '/mint/info') {
			try {
				const info = await sale.info();
				const odds = RARITY.map((rarity, r) => ({ rarity, of_1000: [400, 300, 180, 90, 30][r] }));
				return send(res, 200, { ...info, price_boing: formatBoing(sale.price, { maxFractionDigits: 4 }), total: PLANETS, chain_id: CHAIN_ID, game, odds }, cors);
			} catch (err) {
				return send(res, 502, { error: 'the BOING node did not answer' }, cors);
			}
		}
		if (req.method === 'POST' && url.pathname === '/mint/claim') {
			const [status, said] = sale.claim(await readJson(req));
			return send(res, status, said, cors);
		}
		const m = url.pathname.match(/^\/mint\/claim\/(0x[0-9a-fA-F]{64})$/);
		if (req.method === 'GET' && m) {
			const [status, said] = sale.status(m[1]);
			return send(res, status, said, cors);
		}
		return send(res, 404, { error: 'not found' }, cors);
	}

	async function sdk(res, name) {
		if (!SDK_FILES.has(name)) {
			return send(res, 404, { error: 'not found' });
		}
		const file = path.join(HERE, 'node_modules', '@boing-network', 'boing-sdk', 'dist', name);
		// The mint page, on the game's site, imports the web wallet from here too.
		res.writeHead(200, { 'content-type': 'text/javascript; charset=utf-8', 'cache-control': 'max-age=3600', 'access-control-allow-origin': mintOrigin });
		res.end(await readFile(file));
	}

	return async function handle(req, res) {
		try {
			const url = new URL(req.url, 'http://sidecar');
			if (url.pathname === '/health') {
				return send(res, 200, { ok: true });
			}
			if (url.pathname.startsWith('/api/')) {
				return await api(req, res, url);
			}
			if (url.pathname.startsWith('/mint/')) {
				return await mint(req, res, url);
			}
			if (url.pathname.startsWith('/link/')) {
				return await link(req, res, url);
			}
			if (url.pathname.startsWith('/export/')) {
				return await exportKey(req, res, url);
			}
			if (req.method === 'GET' && url.pathname.startsWith('/sdk/')) {
				return await sdk(res, url.pathname.slice(5));
			}
			return send(res, 404, { error: 'not found' });
		} catch (err) {
			if (err?.status) {
				return send(res, err.status, { error: err.message });
			}
			console.error(err);
			return send(res, 500, { error: 'something went wrong' });
		}
	};
}

function send(res, status, body, extra = {}) {
	res.writeHead(status, { 'content-type': 'application/json; charset=utf-8', 'cache-control': 'no-store', ...extra });
	res.end(JSON.stringify(body));
}

function page(res, status, html) {
	res.writeHead(status, {
		'content-type': 'text/html; charset=utf-8',
		'cache-control': 'no-store',
		// Scripts only from here; the web wallet opens in its own window.
		'content-security-policy': "default-src 'self'; script-src 'self' 'unsafe-inline'; style-src 'unsafe-inline'; frame-ancestors 'none'",
		'referrer-policy': 'no-referrer',
	});
	res.end(html);
}

async function readJson(req, most = 4096) {
	let size = 0;
	const parts = [];
	for await (const part of req) {
		size += part.length;
		if (size > most) {
			throw Object.assign(new Error('too large'), { status: 413 });
		}
		parts.push(part);
	}
	try {
		return JSON.parse(Buffer.concat(parts).toString('utf8') || '{}');
	} catch {
		throw Object.assign(new Error('not JSON'), { status: 400 });
	}
}

function escape(text) {
	return String(text).replace(/[&<>"']/g, (ch) => ({ '&': '&amp;', '<': '&lt;', '>': '&gt;', '"': '&quot;', "'": '&#39;' })[ch]);
}

const STYLE = `
	:root { color-scheme: light dark; --ink: #1d1b18; --quiet: #6b655c; --line: #d9d3c7; --paper: #faf7f1; --accent: #b5762a; }
	@media (prefers-color-scheme: dark) { :root { --ink: #eee8dc; --quiet: #a8a092; --line: #3c3830; --paper: #191714; --accent: #e0a04f; } }
	body { margin: 0; background: var(--paper); color: var(--ink); font: 16px/1.5 system-ui, sans-serif; }
	main { max-width: 34rem; margin: 12vh auto; padding: 0 16px; }
	h1 { font-size: 1.5rem; margin: 0 0 .5rem; }
	p { color: var(--quiet); }
	button { font: inherit; padding: .7rem 1.4rem; border-radius: 8px; border: 0; background: var(--accent); color: #fff; cursor: pointer; }
	button:disabled { opacity: .5; cursor: default; }
	#said { margin-top: 1.2rem; color: var(--ink); min-height: 3em; white-space: pre-line; }
	code { font-size: .85em; word-break: break-all; }
`;

function linkPage(label, game) {
	return `<!doctype html>
<html lang="en"><head><meta charset="utf-8"><meta name="viewport" content="width=device-width, initial-scale=1">
<title>Link a BOING wallet</title><style>${STYLE}</style></head>
<body><main>
<h1>Link a BOING wallet to ${escape(label)}</h1>
<p>${escape(game)} will know this wallet's address, so coins can move between the game and BOING later. Signing costs nothing and sends nothing.</p>
<button id="go">Link with Boing Express</button>
<div id="said"></div>
</main>
<script type="module">
import { createBoingWebWalletProvider } from '/sdk/boingWebWallet.js';
import { mapInjectedProviderErrorToUiMessage } from '/sdk/walletProvider.js';
const go = document.getElementById('go');
const said = document.getElementById('said');
const here = location.pathname;
go.addEventListener('click', async () => {
	go.disabled = true;
	said.textContent = 'Waiting for the wallet…';
	try {
		// The Boing Express extension if it is there, else the web wallet in a popup.
		const wallet = globalThis.boing?.request ? globalThis.boing : createBoingWebWalletProvider({ chainId: '0x1b01' });
		const accounts = await wallet.request({ method: 'boing_requestAccounts', params: [] });
		const address = String(accounts?.[0] ?? '').toLowerCase();
		if (!address) throw new Error('The wallet gave no address.');
		const asked = await fetch(here + '/message?address=' + encodeURIComponent(address));
		const words = await asked.json();
		if (!asked.ok) throw new Error(words.error);
		const signature = await wallet.request({ method: 'boing_signMessage', params: [words.message, address] });
		const told = await fetch(here, { method: 'POST', headers: { 'content-type': 'application/json' }, body: JSON.stringify({ address, signature }) });
		const answer = await told.json();
		if (!told.ok) throw new Error(answer.error);
		go.remove();
		said.innerHTML = 'Linked. You can close this page and go back to the game.<br><code></code>';
		said.querySelector('code').textContent = address;
	} catch (err) {
		go.disabled = false;
		said.textContent = mapInjectedProviderErrorToUiMessage(err);
	}
});
</script>
</body></html>`;
}

function gonePage(words) {
	return `<!doctype html>
<html lang="en"><head><meta charset="utf-8"><meta name="viewport" content="width=device-width, initial-scale=1">
<title>Link has run out</title><style>${STYLE}</style></head>
<body><main><h1>This link has run out</h1><p>${escape(words)}</p></main></body></html>`;
}

function exportPage(address) {
	return `<!doctype html>
<html lang="en"><head><meta charset="utf-8"><meta name="viewport" content="width=device-width, initial-scale=1">
<title>Your game wallet's key</title><style>${STYLE}</style></head>
<body><main>
<h1>Your game wallet's key</h1>
<p>Wallet <code>${escape(address)}</code></p>
<p>This is the secret key of the wallet the game made for you. Whoever has it controls the wallet. Put it into Boing Express to hold the wallet yourself, and never share it. This link shows it once.</p>
<button id="go">Show my key</button>
<div id="said"></div>
</main>
<script type="module">
const go = document.getElementById('go');
const said = document.getElementById('said');
go.addEventListener('click', async () => {
	go.disabled = true;
	const got = await fetch(location.pathname, { method: 'POST' });
	const answer = await got.json();
	if (!got.ok) {
		said.textContent = answer.error;
		return;
	}
	go.remove();
	said.innerHTML = 'Secret key:<br><code></code><br><br>Copy it now. Closing this page hides it for good.';
	said.querySelector('code').textContent = answer.secret;
});
</script>
</body></html>`;
}

// Run as a program: listen, with the settings from the environment.
if (process.argv[1] && fileURLToPath(import.meta.url) === path.resolve(process.argv[1])) {
	const port = Number(process.env.BOING_SIDECAR_PORT || 8787);
	const host = process.env.BOING_SIDECAR_HOST || '0.0.0.0';
	const client = createClient({ baseUrl: process.env.BOING_RPC_URL || 'https://testnet-rpc.boing.network/', maxRetries: 3 });
	const worlds = createWorlds({
		homeToken: process.env.BOING_SIDECAR_TOKEN || '',
		list: readWorldsFile(process.env.BOING_WORLDS_FILE || path.join(HERE, 'worlds.json')),
	});
	const wallets = process.env.BOING_WALLET_SECRET ? createWalletStore({ secret: process.env.BOING_WALLET_SECRET, file: process.env.BOING_WALLET_FILE || path.join(HERE, 'wallets.json') }) : null;
	let bank = null;
	let chain = null;
	if (process.env.BOING_TREASURY_SECRET || process.env.BOING_TOKEN) {
		chain = await createChain({ client, treasurySecret: process.env.BOING_TREASURY_SECRET, token: process.env.BOING_TOKEN, items: process.env.BOING_ITEMS_NFT, titles: process.env.BOING_TITLES, planets: process.env.BOING_PLANETS });
		bank = createBank({
			chain,
			wallets,
			file: process.env.BOING_PAYMENT_FILE || path.join(HERE, 'payments.json'),
			dailyLimit: process.env.BOING_DAILY_LIMIT || 5000,
			game: process.env.BOING_GAME_NAME,
			worlds,
		});
		// Payments a stop left on their way are seen through, and looked at again now and then.
		bank.settleAll();
		setInterval(bank.settleAll, SETTLE_MS).unref();
	}
	const planets = process.env.BOING_PLANETS ? createPlanets({ chain: planetsOnChain(client, process.env.BOING_PLANETS) }) : null;
	planets?.warm();
	let sale = null;
	if (planets && chain) {
		sale = createSale({
			chain,
			planets,
			price: parseBoing(process.env.BOING_PLANET_PRICE || '25'),
			file: process.env.BOING_SALE_FILE || path.join(HERE, 'sales.json'),
			game: process.env.BOING_GAME_NAME,
		});
		sale.settleAll();
		setInterval(sale.settleAll, SETTLE_MS).unref();
	}
	const handle = createSidecar({
		token: process.env.BOING_SIDECAR_TOKEN,
		publicUrl: process.env.BOING_PUBLIC_URL || `http://localhost:${port}`,
		game: process.env.BOING_GAME_NAME,
		balanceOf: async (address) => (await client.getBalance(address)).balance,
		coinsOf: chain ? (address) => chain.tokenBalance(address) : null,
		wallets,
		bank,
		worlds,
		planets,
		sale,
		mintOrigin: process.env.BOING_MINT_ORIGIN,
	});
	http.createServer(handle).listen(port, host, () => {
		console.log(`BOING sidecar listening on ${host}:${port}`);
		const others = worlds.names().filter((name) => name !== HOME);
		if (others.length > 0) {
			console.log(`Other worlds: ${others.map((name) => `${name} (${worlds.label(name)}, up to ${worlds.cap(name)} coins out a day)`).join(', ')}`);
		}
		if (chain) {
			console.log(`Coins move at the bank: token ${chain.token}, treasury ${chain.treasury}`);
			console.log(`Rare finds and charters: ${chain.items || 'not on BOING'}. Titles: ${chain.titles || 'not on BOING'}. Scribe (chronicles and names): ${chain.scribe}`);
		}
		console.log(`Mini planets: ${process.env.BOING_PLANETS ? process.env.BOING_PLANETS.toLowerCase() : 'none'}${sale ? `, on sale at ${process.env.BOING_PLANET_PRICE || '25'} BOING each` : ''}`);
	});
}
