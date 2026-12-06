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
// What talks to the chain is given as `chain` (chain.mjs), so that the tests
// can stand in for it.

import { readFileSync, writeFileSync, renameSync, existsSync } from 'node:fs';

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

/**
 * The bank. `options`:
 *   chain        what reaches BOING (chain.mjs, or a stand-in)
 *   wallets      the game wallets (wallets.mjs)
 *   file         where the payment record is kept (none: in memory only)
 *   dailyLimit   most coins an account withdraws in a day (5000)
 *   gasDrip      BOING base units sent to a game wallet that has too little
 *                to pay for a deposit (0.01 BOING)
 *   gasLeast     a game wallet with less than this gets the drip (0.005 BOING)
 *   now          () => milliseconds, for tests
 */
export function createBank(options) {
	const chain = options.chain;
	const wallets = options.wallets || null;
	const file = options.file || '';
	const dailyLimit = Number(options.dailyLimit ?? 5000);
	const gasDrip = BigInt(options.gasDrip ?? 10_000_000_000_000_000n);
	const gasLeast = BigInt(options.gasLeast ?? 5_000_000_000_000_000n);
	const now = options.now || Date.now;
	const log = options.log || ((...words) => console.log(...words));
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
		const said = { id: p.id, kind: p.kind, state: p.state, amount: Number(p.amount) };
		if (p.tx_hash) {
			said.tx_hash = p.tx_hash;
		}
		if (p.to) {
			said.to = p.to;
		}
		if (p.error) {
			said.error = p.error;
		}
		return said;
	}

	function open(account) {
		return Object.values(payments).find((p) => p.account === account && (p.state === 'pending' || p.state === 'submitted'));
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

	function check(body) {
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
		return { id, account, amount };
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
		// Every sender pays its own fee on BOING, so a game wallet with too
		// little gets a little from the treasury, a few times a day at most.
		if ((await chain.nativeBalance(from)) < gasLeast) {
			const drips = Object.values(payments).filter((q) => q.account === p.account && q.gasAt && now() - q.gasAt < DAY_MS).length;
			if (drips >= MOST_GAS_A_DAY) {
				return fail(p, 'the game wallet has no BOING left to pay the fee, and has had all its top-ups today');
			}
			p.gasAt = now();
			save();
			const gas = await chain.payGas(from, gasDrip, { id: `${p.id}-gas` });
			p.gasTx = gas.tx_hash;
			save();
			const r = await chain.waitForReceipt(gas.tx_hash);
			if (!r.success) {
				return fail(p, 'the fee could not be sent to the game wallet');
			}
		}
		const secret = await wallets.secretOf(p.account);
		const s = await chain.signTokenFrom(secret, chain.treasury, BigInt(p.amount));
		signed(p)(s);
		await chain.submit(s.signedHex);
		p.state = 'submitted';
		save();
		finish(p, await chain.waitForReceipt(s.tx_hash));
	}

	/** Work a payment through to the chain, once at a time. */
	async function run(p) {
		if (running.has(p.id)) {
			return;
		}
		running.add(p.id);
		try {
			if (p.state === 'pending' && !p.signedHex) {
				await (p.kind === 'withdraw' ? runWithdraw(p) : runDeposit(p));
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
			running.delete(p.id);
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
			if (payments[got.id]) {
				return [200, view(payments[got.id])];
			}
			const to = String(body?.to ?? '').toLowerCase();
			if (!ADDRESS.test(to)) {
				return [400, { error: 'to is a BOING address' }];
			}
			if (open(got.account)) {
				return [409, { error: 'busy', words: 'A payment of yours is still on its way. Wait for it first.' }];
			}
			const left = dailyLimit - withdrawnToday(got.account);
			if (got.amount > left) {
				return [409, { error: 'limit', left: Math.max(0, left), words: `You can take out ${Math.max(0, left)} more coins today.` }];
			}
			const p = { id: got.id, kind: 'withdraw', account: got.account, to, amount: String(got.amount), state: 'pending', at: now() };
			payments[p.id] = p;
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
			if (payments[got.id]) {
				return [200, view(payments[got.id])];
			}
			if (!wallets?.addressOf(got.account)) {
				return [404, { error: 'that account has no game wallet' }];
			}
			if (open(got.account)) {
				return [409, { error: 'busy', words: 'A payment of yours is still on its way. Wait for it first.' }];
			}
			const p = { id: got.id, kind: 'deposit', account: got.account, from: wallets.addressOf(got.account), amount: String(got.amount), state: 'pending', at: now() };
			payments[p.id] = p;
			save();
			run(p);
			return [200, view(p)];
		},

		/** `GET /api/payment/ID`. Gives [status, body]; 404 if there was never such a payment. */
		payment(id) {
			const p = payments[id];
			return p ? [200, view(p)] : [404, { error: 'no such payment', state: 'unknown' }];
		},

		/** How many coins an account can still withdraw today. */
		leftToday(account) {
			return Math.max(0, dailyLimit - withdrawnToday(account));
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
			return Object.values(payments).map(view);
		},
	};
}
