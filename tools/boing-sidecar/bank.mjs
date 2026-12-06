// Coins in and out: the game coin as a BOING token, moved at the town bank.
//
// The game coin is a reference fungible token on BOING with a fixed supply,
// all of it minted once to the treasury (deploy-token.mjs). Coins only ever
// move between the treasury and players:
//
//   Withdraw  the game server has already taken the coins from the character;
//             the treasury sends the same number of tokens to the player's
//             wallet (their own linked one, or their game wallet).
//   Deposit   the player's game wallet sends tokens back to the treasury; once
//             that is on the chain, the game server gives them the coins.
//
// Every payment is kept in a record file (BOING_PAYMENT_FILE) before anything
// is signed, and the signed bytes are kept before they are sent, so that a
// crash or a restart picks each payment up where it was and never pays twice.
// The game server names each payment (its id) and asks about it until it is
// `done` or `failed`; asking again with the same id gives the same payment.
//
// A payment's state:
//   pending    recorded, not signed yet
//   submitted  signed and sent, waiting for the chain
//   done       on the chain
//   failed     will never be on the chain (its `error` says why)
//
// Rare finds and titles go the same way, where the chain has the contracts
// for them (deploy-collections.mjs):
//
//   item_out  the game server has already taken a rare find from the
//             character; the treasury mints an NFT for it to their wallet.
//             Each NFT is one find, named in its record here.
//   item_in   the player's game wallet sends one of those NFTs back to the
//             treasury; once that is on the chain, the game gives the find.
//   title     the treasury mints a soulbound title (it can never be passed
//             on) to the player's wallet, once for each account and title.
//   charter   the treasury mints a civilization's charter, an NFT in the same
//             collection, to its founder's wallet, once for each civilization.
//
// And the world's own (phase 4 of the plan), sent by the scribe (chain.mjs):
//
//   chronicle each season's history, published as a media blob kept for good.
//   name      a civilization's name claimed as a .boing name: committed,
//             registered once the commit is old enough, and handed to the
//             leader's wallet. The game takes coins for it; BOING's rent is
//             paid from the treasury.
//
// What talks to the chain is given as `chain` (chain.mjs), so that the tests
// can stand in for it.

import { readFileSync, writeFileSync, renameSync, existsSync } from 'node:fs';
import { randomBytes } from 'node:crypto';
import { blake3 } from '@noble/hashes/blake3.js';
import { normalizeBoingName, hexToBytes } from '@boing-network/boing-sdk';
import { scoped, paymentKey } from './worlds.mjs';

/** A day, for the daily limits. */
export const DAY_MS = 24 * 60 * 60 * 1000;
/** Most coins moved in one payment. */
export const MOST_AT_ONCE = 1_000_000;
/** How often payments still waiting are looked at again. */
export const SETTLE_MS = 15 * 1000;
/** Most gas top-ups a game wallet gets in a day. */
export const MOST_GAS_A_DAY = 3;

const ID = /^[A-Za-z0-9_-]{8,64}$/;
const ADDRESS = /^0x[0-9a-f]{64}$/;
const TOKEN_ID = /^0x[0-9a-f]{64}$/;
/** The kinds that are one at a time for an account; titles, charters and names go beside them. */
const BLOCKING = new Set(['withdraw', 'deposit', 'item_out', 'item_in']);
/** How long a name's commit is waited on before giving up. */
export const NAME_WAIT_MS = 10 * 60 * 1000;

/** The titles, by the name the game gives them, with their item id in the soulbound contract. */
export const TITLES = {
	founder: { id: 1, name: 'Founder', words: 'Founded a civilization.' },
	slayer: { id: 2, name: 'Beast Slayer', words: 'Had a hand in felling a great beast.' },
	master: { id: 3, name: 'Master', words: 'Took a skill as far as it goes.' },
	relic: { id: 4, name: 'Relic Finder', words: 'Found a relic in a strongbox.' },
};

/** The metadata hash an NFT for a rare find carries: BLAKE3 of what it is. */
export function itemMetadataHash(game, item, tokenId) {
	return '0x' + Buffer.from(blake3(new TextEncoder().encode(JSON.stringify({ game, item, token: tokenId })))).toString('hex');
}

/**
 * The bank. `options`:
 *   chain        what reaches BOING (chain.mjs, or a stand-in)
 *   wallets      the game wallets (wallets.mjs)
 *   file         where the payment record is kept (none: in memory only)
 *   dailyLimit   most coins an account withdraws in a day (5000)
 *   gasDrip      BOING base units sent to a game wallet that has too little
 *                to pay for a deposit (0.01 BOING)
 *   gasLeast     a game wallet with less than this gets the drip (0.005 BOING)
 *   worlds       the worlds (worlds.mjs), for each world's label and daily
 *                cap; none: only the home world
 *   now          () => milliseconds, for tests
 *
 * Each call's body may carry `world` (the server sets it from the token the
 * call came with; see worlds.mjs). An account and a payment id are the
 * world's own: the same ones in two worlds are two different ones.
 */
export function createBank(options) {
	const chain = options.chain;
	const wallets = options.wallets || null;
	const file = options.file || '';
	const dailyLimit = Number(options.dailyLimit ?? 5000);
	const gasDrip = BigInt(options.gasDrip ?? 10_000_000_000_000_000n);
	const gasLeast = BigInt(options.gasLeast ?? 5_000_000_000_000_000n);
	const now = options.now || Date.now;
	const game = options.game || 'Survival Game';
	const log = options.log || ((...words) => console.log(...words));
	const sleep = options.sleep || ((ms) => new Promise((ok) => setTimeout(ok, ms)));
	const worlds = options.worlds || null;
	// id -> payment
	const payments = file && existsSync(file) ? JSON.parse(readFileSync(file, 'utf8')) : {};
	// Payments being worked on in this process, so that one is never run twice at once.
	const running = new Set();

	function save() {
		if (!file) {
			return;
		}
		const next = `${file}.new`;
		writeFileSync(next, JSON.stringify(payments, null, '\t'), { mode: 0o600 });
		renameSync(next, file);
	}

	/** What the game server is told about a payment. */
	function view(p) {
		const said = { id: p.id, kind: p.kind, state: p.state, amount: Number(p.amount || 0) };
		if (p.tx_hash) {
			said.tx_hash = p.tx_hash;
		}
		if (p.to) {
			said.to = p.to;
		}
		for (const key of ['item', 'token', 'title', 'civ', 'name', 'blob', 'uri', 'step']) {
			if (p[key]) {
				said[key] = p[key];
			}
		}
		if (p.error) {
			said.error = p.error;
		}
		return said;
	}

	/** A house deed is for pieces in the world it went out from, so it comes in only there. Any other find comes in anywhere. */
	function comesIn(found, world) {
		return !!found && (!found.item.startsWith('Deed ') || found.world === world);
	}

	function onItsWay(p) {
		return p.state === 'pending' || p.state === 'submitted';
	}

	/** A payment of the account's still on its way. Titles are minted beside the rest and never hold them up. */
	function open(account) {
		return Object.values(payments).find((p) => p.account === account && BLOCKING.has(p.kind) && onItsWay(p));
	}

	/** The NFTs for rare finds that are out on the chain (minted, not brought back in), by token id: {item, world}. */
	function itemsOut() {
		const out = new Map();
		for (const p of Object.values(payments)) {
			if (p.kind === 'item_out' && p.state === 'done') {
				out.set(p.token, { item: p.item, world: p.world || '' });
			}
		}
		for (const p of Object.values(payments)) {
			if (p.kind === 'item_in' && p.state === 'done') {
				out.delete(p.token);
			}
		}
		return out;
	}

	/** Coins an account has withdrawn in the last day, counting any still on the way. */
	function withdrawnToday(account) {
		let sum = 0;
		for (const p of Object.values(payments)) {
			if (p.kind === 'withdraw' && p.account === account && p.state !== 'failed' && now() - p.at < DAY_MS) {
				sum += Number(p.amount);
			}
		}
		return sum;
	}

	/** Coins all of a world's players have withdrawn in the last day, counting any still on the way. */
	function worldOutToday(world) {
		let sum = 0;
		for (const p of Object.values(payments)) {
			if (p.kind === 'withdraw' && (p.world || '') === world && p.state !== 'failed' && now() - p.at < DAY_MS) {
				sum += Number(p.amount);
			}
		}
		return sum;
	}

	/** Coins an account can still withdraw today: its own limit, and its world's cap. */
	function left(world, account) {
		let most = dailyLimit - withdrawnToday(account);
		const cap = worlds ? worlds.cap(world) : null;
		if (cap !== null) {
			most = Math.min(most, cap - worldOutToday(world));
		}
		return Math.max(0, most);
	}

	/** The world a call is for, and what it calls its payment and account, as kept here. */
	function where(body) {
		const world = String(body?.world ?? '');
		return { world, key: (id) => paymentKey(world, id), who: (account) => scoped(world, account) };
	}

	function check(body) {
		const { world, key, who } = where(body);
		const id = String(body?.id ?? '');
		const account = String(body?.account ?? '');
		const amount = Number(body?.amount);
		if (!ID.test(id)) {
			return { error: 'id is needed: 8 to 64 letters, digits, - or _' };
		}
		if (!account || account.length > 64) {
			return { error: 'account is needed' };
		}
		if (!Number.isInteger(amount) || amount < 1 || amount > MOST_AT_ONCE) {
			return { error: `amount is a whole number of coins, 1 to ${MOST_AT_ONCE}` };
		}
		return { id, key: key(id), world, account: who(account), amount };
	}

	function fail(p, why) {
		p.state = 'failed';
		p.error = why;
		p.ended = now();
		save();
		log(`payment ${p.id} (${p.kind} ${p.amount} for ${p.account}) failed: ${why}`);
	}

	function finish(p, receipt) {
		if (receipt.success) {
			p.state = 'done';
			p.ended = now();
			p.block = receipt.block_height;
			save();
			log(`payment ${p.id} (${p.kind} ${p.amount} for ${p.account}) done at block ${receipt.block_height}`);
		} else {
			fail(p, `the chain refused it: ${String(receipt.error || 'no reason given').slice(0, 200)}`);
		}
	}

	/** Keep the signed bytes before they are sent, so that a restart sends the same ones. */
	function signed(p) {
		return (s) => {
			p.signedHex = s.signedHex;
			p.tx_hash = s.tx_hash;
			save();
		};
	}

	async function runWithdraw(p) {
		const sent = await chain.payToken(p.to, BigInt(p.amount), { id: p.id, onSigned: signed(p) });
		p.tx_hash = sent.tx_hash;
		p.state = 'submitted';
		save();
		finish(p, await chain.waitForReceipt(sent.tx_hash));
	}

	async function runDeposit(p) {
		const from = wallets?.addressOf(p.account);
		if (!from) {
			return fail(p, 'this account has no game wallet');
		}
		const held = await chain.tokenBalance(from);
		if (held < BigInt(p.amount)) {
			return fail(p, `the game wallet holds ${held} coins, not ${p.amount}`);
		}
		if (!(await topUp(p, from))) {
			return;
		}
		const secret = await wallets.secretOf(p.account);
		const s = await chain.signTokenFrom(secret, chain.treasury, BigInt(p.amount));
		signed(p)(s);
		await chain.submit(s.signedHex);
		p.state = 'submitted';
		save();
		finish(p, await chain.waitForReceipt(s.tx_hash));
	}

	/**
	 * Every sender pays its own fee on BOING, so a game wallet with too
	 * little gets a little from the treasury, a few times a day at most.
	 * False (and the payment failed) if it could not.
	 */
	async function topUp(p, from) {
		if ((await chain.nativeBalance(from)) >= gasLeast) {
			return true;
		}
		const drips = Object.values(payments).filter((q) => q.account === p.account && q.gasAt && now() - q.gasAt < DAY_MS).length;
		if (drips >= MOST_GAS_A_DAY) {
			fail(p, 'the game wallet has no BOING left to pay the fee, and has had all its top-ups today');
			return false;
		}
		p.gasAt = now();
		save();
		const gas = await chain.payGas(from, gasDrip, { id: `${p.id}-gas` });
		p.gasTx = gas.tx_hash;
		save();
		const r = await chain.waitForReceipt(gas.tx_hash);
		if (!r.success) {
			fail(p, 'the fee could not be sent to the game wallet');
			return false;
		}
		return true;
	}

	async function runItemOut(p) {
		const sent = await chain.mintItem(p.to, p.token, itemMetadataHash(game, p.item, p.token), { id: p.id, onSigned: signed(p) });
		p.tx_hash = sent.tx_hash;
		p.state = 'submitted';
		save();
		finish(p, await chain.waitForReceipt(sent.tx_hash));
	}

	async function runItemIn(p) {
		const from = wallets?.addressOf(p.account);
		if (!from) {
			return fail(p, 'this account has no game wallet');
		}
		if ((await chain.itemOwner(p.token)) !== from) {
			return fail(p, 'the game wallet does not hold it');
		}
		if (!(await topUp(p, from))) {
			return;
		}
		const secret = await wallets.secretOf(p.account);
		const sent = await chain.sendItemFrom(secret, chain.treasury, p.token, { id: p.id, onSigned: signed(p) });
		p.tx_hash = sent.tx_hash;
		p.state = 'submitted';
		save();
		finish(p, await chain.waitForReceipt(sent.tx_hash));
	}

	async function runTitle(p) {
		const sent = await chain.mintTitle(p.to, TITLES[p.title].id, { id: p.id, onSigned: signed(p) });
		p.tx_hash = sent.tx_hash;
		p.state = 'submitted';
		save();
		finish(p, await chain.waitForReceipt(sent.tx_hash));
	}

	async function runCharter(p) {
		const label = p.world && worlds ? worlds.label(p.world) : '';
		const what = label ? `Charter of ${p.civ}, in ${label}` : `Charter of ${p.civ}`;
		const sent = await chain.mintItem(p.to, p.token, itemMetadataHash(game, what, p.token), { id: p.id, onSigned: signed(p) });
		p.tx_hash = sent.tx_hash;
		p.state = 'submitted';
		save();
		finish(p, await chain.waitForReceipt(sent.tx_hash));
	}

	async function runChronicle(p) {
		const sent = await chain.publish(p.text, { onSigned: signed(p) });
		p.tx_hash = sent.tx_hash;
		p.state = 'submitted';
		save();
		finish(p, await chain.waitForReceipt(sent.tx_hash));
	}

	/**
	 * A .boing name, in three sends, each kept as it is signed, so that a
	 * restart carries on from the step it was at: commit, then (once the
	 * commit is old enough) register, then hand it to the leader.
	 */
	async function runName(p) {
		p.steps = p.steps || {};
		const stepDone = async (step) => {
			const had = p.steps[step];
			if (!had) {
				return false;
			}
			const r = await chain.receipt(had.tx_hash);
			if (r) {
				if (!r.success) {
					throw Object.assign(new Error(`the ${step} was refused: ${r.error || 'no reason given'}`), { refused: true });
				}
				return true;
			}
			try {
				await chain.submit(had.signedHex);
			} catch (err) {
				if (!chain.isStaleNonce(err)) {
					throw err;
				}
				// Its nonce went to something else: sign the step again.
				delete p.steps[step];
				save();
				return false;
			}
			const late = await chain.waitForReceipt(had.tx_hash);
			if (!late.success) {
				throw Object.assign(new Error(`the ${step} was refused: ${late.error || 'no reason given'}`), { refused: true });
			}
			return true;
		};
		const keep = (step) => (s) => {
			p.steps[step] = { signedHex: s.signedHex, tx_hash: s.tx_hash };
			p.signedHex = s.signedHex;
			p.tx_hash = s.tx_hash;
			save();
		};
		try {
			if (!p.salt) {
				const info = await chain.nameInfo(p.name);
				if (!info.valid || !info.available) {
					return fail(p, info.valid ? `${p.name}.boing is taken` : `${p.name}.boing cannot be a name: ${info.error || 'not allowed'}`);
				}
				p.salt = '0x' + randomBytes(32).toString('hex');
				p.minAge = info.minAge;
				p.step = 'commit';
				save();
			}
			const salt = hexToBytes(p.salt);
			if (!(await stepDone('commit'))) {
				await chain.nameCommit(p.name, salt, { onSigned: keep('commit') });
			}
			if (!p.committedAt) {
				p.committedAt = await chain.chainHeight();
				p.step = 'register';
				p.state = 'submitted';
				save();
			}
			const waitUntil = now() + NAME_WAIT_MS;
			while ((await chain.chainHeight()) < p.committedAt + p.minAge) {
				if (now() > waitUntil) {
					throw new Error('the commit has not grown old enough yet');
				}
				await sleep(2000);
			}
			if (!(await stepDone('register'))) {
				await chain.nameRegister(p.name, salt, p.to, { onSigned: keep('register') });
			}
			p.step = 'transfer';
			save();
			if (!(await stepDone('transfer'))) {
				await chain.nameTransfer(p.name, p.to, { onSigned: keep('transfer') });
			}
			p.step = 'done';
			finish(p, { success: true, block_height: await chain.chainHeight() });
		} catch (err) {
			if (err?.refused || !p.salt) {
				return fail(p, String(err.message).slice(0, 200));
			}
			// Part way: looked at again later, from the step it was at.
			p.state = 'submitted';
			p.note = String(err?.message ?? err).slice(0, 200);
			save();
		}
	}

	const RUN = { withdraw: runWithdraw, deposit: runDeposit, item_out: runItemOut, item_in: runItemIn, title: runTitle, charter: runCharter, chronicle: runChronicle, name: runName };

	/** Work a payment through to the chain, once at a time. */
	async function run(p) {
		const k = p.key || p.id;
		if (running.has(k)) {
			return;
		}
		running.add(k);
		try {
			if (p.kind === 'name') {
				await runName(p);
			} else if (p.state === 'pending' && !p.signedHex) {
				await RUN[p.kind](p);
			} else {
				await settle(p);
			}
		} catch (err) {
			const why = String(err?.message ?? err).slice(0, 200);
			if (p.signedHex) {
				// Signed, and perhaps sent: it may still land, so it is looked
				// at again later rather than called failed.
				p.state = 'submitted';
				p.note = why;
				save();
				log(`payment ${p.id} is waiting on the chain: ${why}`);
			} else if (p.state === 'pending') {
				fail(p, why);
			}
		} finally {
			running.delete(k);
		}
	}

	/**
	 * A payment that was signed but not seen through: is it on the chain? If
	 * not, send the same bytes again. If the chain says their nonce has been
	 * used by something else, they can never land, and the payment failed.
	 */
	async function settle(p) {
		if (!p.signedHex) {
			// Never signed (the sidecar stopped before), so nothing was sent.
			return fail(p, 'the sidecar stopped before it was sent');
		}
		const had = await chain.receipt(p.tx_hash);
		if (had) {
			return finish(p, had);
		}
		try {
			await chain.submit(p.signedHex);
		} catch (err) {
			if (chain.isStaleNonce(err)) {
				const late = await chain.receipt(p.tx_hash);
				return late ? finish(p, late) : fail(p, 'it was replaced on the chain and will never land');
			}
			throw err;
		}
		p.state = 'submitted';
		save();
		finish(p, await chain.waitForReceipt(p.tx_hash));
	}

	/** Look again at every payment still on its way. */
	function settleAll() {
		for (const p of Object.values(payments)) {
			if (p.state === 'pending' || p.state === 'submitted') {
				run(p);
			}
		}
	}

	return {
		/** `POST /api/withdraw {id, account, to, amount}`. Gives [status, body]. */
		withdraw(body) {
			const got = check(body);
			if (got.error) {
				return [400, { error: got.error }];
			}
			if (payments[got.key]) {
				return [200, view(payments[got.key])];
			}
			const to = String(body?.to ?? '').toLowerCase();
			if (!ADDRESS.test(to)) {
				return [400, { error: 'to is a BOING address' }];
			}
			if (open(got.account)) {
				return [409, { error: 'busy', words: 'A payment of yours is still on its way. Wait for it first.' }];
			}
			const most = left(got.world, got.account);
			if (got.amount > most) {
				return [409, { error: 'limit', left: most, words: `You can take out ${most} more coins today.` }];
			}
			const p = { id: got.id, key: got.key, world: got.world, kind: 'withdraw', account: got.account, to, amount: String(got.amount), state: 'pending', at: now() };
			payments[p.key] = p;
			save();
			run(p);
			return [200, view(p)];
		},

		/** `POST /api/deposit {id, account, amount}`. Gives [status, body]. */
		deposit(body) {
			const got = check(body);
			if (got.error) {
				return [400, { error: got.error }];
			}
			if (payments[got.key]) {
				return [200, view(payments[got.key])];
			}
			if (!wallets?.addressOf(got.account)) {
				return [404, { error: 'that account has no game wallet' }];
			}
			if (open(got.account)) {
				return [409, { error: 'busy', words: 'A payment of yours is still on its way. Wait for it first.' }];
			}
			const p = { id: got.id, key: got.key, world: got.world, kind: 'deposit', account: got.account, from: wallets.addressOf(got.account), amount: String(got.amount), state: 'pending', at: now() };
			payments[p.key] = p;
			save();
			run(p);
			return [200, view(p)];
		},

		/** `POST /api/item/out {id, account, to, item}`: a rare find out as an NFT. */
		itemOut(body) {
			if (!chain.items) {
				return [404, { error: 'rare finds do not go out here' }];
			}
			const { world, key, who } = where(body);
			const id = String(body?.id ?? '');
			const raw = String(body?.account ?? '');
			const account = who(raw);
			const item = String(body?.item ?? '');
			const to = String(body?.to ?? '').toLowerCase();
			if (!ID.test(id) || !raw || raw.length > 64 || !item || item.length > 80 || !ADDRESS.test(to)) {
				return [400, { error: 'id, account, to and item are needed' }];
			}
			if (payments[key(id)]) {
				return [200, view(payments[key(id)])];
			}
			if (open(account)) {
				return [409, { error: 'busy', words: 'Something of yours is still on its way. Wait for it first.' }];
			}
			const p = { id, key: key(id), world, kind: 'item_out', account, to, item, token: '0x' + randomBytes(32).toString('hex'), state: 'pending', at: now() };
			payments[p.key] = p;
			save();
			run(p);
			return [200, view(p)];
		},

		/** `POST /api/item/in {id, account, token}`: an NFT for a rare find back from the game wallet. */
		itemIn(body) {
			if (!chain.items) {
				return [404, { error: 'rare finds do not go out here' }];
			}
			const { world, key, who } = where(body);
			const id = String(body?.id ?? '');
			const raw = String(body?.account ?? '');
			const account = who(raw);
			const token = String(body?.token ?? '').toLowerCase();
			if (!ID.test(id) || !raw || raw.length > 64 || !TOKEN_ID.test(token)) {
				return [400, { error: 'id, account and token are needed' }];
			}
			if (payments[key(id)]) {
				return [200, view(payments[key(id)])];
			}
			const found = itemsOut().get(token);
			if (!found) {
				return [404, { error: 'not one of the game\'s rare finds, or it is back in already' }];
			}
			if (!comesIn(found, world)) {
				return [404, { error: 'a house deed comes in only in the world its house is in' }];
			}
			const item = found.item;
			if (!wallets?.addressOf(account)) {
				return [404, { error: 'that account has no game wallet' }];
			}
			if (open(account)) {
				return [409, { error: 'busy', words: 'Something of yours is still on its way. Wait for it first.' }];
			}
			if (Object.values(payments).some((q) => q.kind === 'item_in' && q.token === token && onItsWay(q))) {
				return [409, { error: 'busy', words: 'It is on its way in already.' }];
			}
			const p = { id, key: key(id), world, kind: 'item_in', account, token, item, state: 'pending', at: now() };
			payments[p.key] = p;
			save();
			run(p);
			return [200, view(p)];
		},

		/** `POST /api/title {id, account, to, title}`: a soulbound title, once for each account and title. */
		title(body) {
			if (!chain.titles) {
				return [404, { error: 'titles are not kept on BOING here' }];
			}
			const { world, key, who } = where(body);
			const id = String(body?.id ?? '');
			const raw = String(body?.account ?? '');
			const account = who(raw);
			const title = String(body?.title ?? '');
			const to = String(body?.to ?? '').toLowerCase();
			if (!ID.test(id) || !raw || raw.length > 64 || !TITLES[title] || !ADDRESS.test(to)) {
				return [400, { error: `id, account, to and title (${Object.keys(TITLES).join(', ')}) are needed` }];
			}
			if (payments[key(id)]) {
				return [200, view(payments[key(id)])];
			}
			// Once for each account and title: asked again, the one there is.
			const had = Object.values(payments).find((q) => q.kind === 'title' && q.account === account && q.title === title && q.state !== 'failed');
			if (had) {
				return [200, view(had)];
			}
			const p = { id, key: key(id), world, kind: 'title', account, to, title, state: 'pending', at: now() };
			payments[p.key] = p;
			save();
			run(p);
			return [200, view(p)];
		},

		/** `POST /api/charter {id, account, to, civ}`: a civilization's charter, once for each civilization. */
		charter(body) {
			if (!chain.items) {
				return [404, { error: 'charters are not kept on BOING here' }];
			}
			const { world, key, who } = where(body);
			const id = String(body?.id ?? '');
			const raw = String(body?.account ?? '');
			const account = who(raw);
			const civ = String(body?.civ ?? '').slice(0, 60);
			const to = String(body?.to ?? '').toLowerCase();
			if (!ID.test(id) || !raw || raw.length > 64 || !civ || !ADDRESS.test(to)) {
				return [400, { error: 'id, account, to and civ are needed' }];
			}
			if (payments[key(id)]) {
				return [200, view(payments[key(id)])];
			}
			const had = Object.values(payments).find((q) => q.kind === 'charter' && (q.world || '') === world && q.civ === civ && q.state !== 'failed');
			if (had) {
				return [200, view(had)];
			}
			const p = { id, key: key(id), world, kind: 'charter', account, to, civ, token: '0x' + randomBytes(32).toString('hex'), state: 'pending', at: now() };
			payments[p.key] = p;
			save();
			run(p);
			return [200, view(p)];
		},

		/** `POST /api/chronicle {id, title, text}`: a season's history, published for good. */
		chronicle(body) {
			if (!chain.publish) {
				return [404, { error: 'chronicles are not published here' }];
			}
			const { world, key, who } = where(body);
			const id = String(body?.id ?? '');
			// Another world's chronicles say which world they are of.
			const label = world && worlds ? worlds.label(world) : '';
			const title = (label ? `${label}: ` : '') + String(body?.title ?? '').slice(0, 120);
			const text = String(body?.text ?? '');
			if (!ID.test(id) || !String(body?.title ?? '') || !text || text.length > 60000) {
				return [400, { error: 'id, title and text (up to 60,000 characters) are needed' }];
			}
			if (payments[key(id)]) {
				return [200, view(payments[key(id)])];
			}
			const data = new TextEncoder().encode(text);
			const blob = '0x' + Buffer.from(blake3(data)).toString('hex');
			const p = { id, key: key(id), world, kind: 'chronicle', account: '', title, text, blob, uri: `boing://blob/${blob}`, state: 'pending', at: now() };
			payments[p.key] = p;
			save();
			run(p);
			return [200, view(p)];
		},

		/** `POST /api/name {id, account, name, to}`: claim name.boing for `to`. */
		name(body) {
			if (!chain.nameCommit) {
				return [404, { error: 'names are not claimed here' }];
			}
			const { world, key, who } = where(body);
			const id = String(body?.id ?? '');
			const raw = String(body?.account ?? '');
			const account = who(raw);
			const to = String(body?.to ?? '').toLowerCase();
			const checked = normalizeBoingName(String(body?.name ?? ''));
			if (!ID.test(id) || !raw || raw.length > 64 || !ADDRESS.test(to)) {
				return [400, { error: 'id, account, name and to are needed' }];
			}
			if (!checked.ok) {
				return [400, { error: checked.error, words: `That cannot be a .boing name: ${checked.error}` }];
			}
			if (payments[key(id)]) {
				return [200, view(payments[key(id)])];
			}
			if (Object.values(payments).some((q) => q.kind === 'name' && q.name === checked.label && q.state !== 'failed')) {
				return [409, { error: 'taken', words: `${checked.label}.boing is claimed already.` }];
			}
			const p = { id, key: key(id), world, kind: 'name', account, to, name: checked.label, state: 'pending', at: now() };
			payments[p.key] = p;
			save();
			run(p);
			return [200, view(p)];
		},

		/** `GET /api/items/ADDRESS`: the game's rare finds the address holds that can come into `world`, as [{token, item}]. */
		async itemsOf(address, world = '') {
			const out = itemsOut();
			const held = [];
			for (const [token, found] of out) {
				if (comesIn(found, world) && (await chain.itemOwner(token)) === address) {
					held.push({ token, item: found.item });
				}
			}
			return held;
		},

		/** What this sidecar can put on the chain. */
		kinds() {
			return { coins: !!chain.token, items: !!chain.items, titles: !!chain.titles, chronicles: !!chain.publish, names: !!chain.nameCommit };
		},

		/** `GET /api/payment/ID`, for `world`'s payments only. Gives [status, body]; 404 if there was never such a payment. */
		payment(id, world = '') {
			const p = payments[paymentKey(world, id)];
			return p ? [200, view(p)] : [404, { error: 'no such payment', state: 'unknown' }];
		},

		/** How many coins an account of `world`'s can still withdraw today. */
		leftToday(account, world = '') {
			return left(world, scoped(world, account));
		},

		/** Each world's coins out today, and payments still on their way, for whoever runs the worlds. */
		worldsToday() {
			const out = {};
			for (const name of worlds ? worlds.names() : ['']) {
				const cap = worlds ? worlds.cap(name) : null;
				const today = worldOutToday(name);
				out[name || 'home'] = { label: worlds ? worlds.label(name) : '', out_today: today, cap, left: cap === null ? null : Math.max(0, cap - today), on_its_way: Object.values(payments).filter((p) => (p.world || '') === name && onItsWay(p)).length };
			}
			return out;
		},

		settleAll,

		/** Every payment still on its way has been seen through (for tests). */
		async idle() {
			while (running.size > 0) {
				await new Promise((ok) => setTimeout(ok, 5));
			}
		},

		/** Every payment, for tests and for whoever runs the world. */
		all() {
			return Object.values(payments).map((p) => ({ ...view(p), world: p.world || '' }));
		},
	};
}
