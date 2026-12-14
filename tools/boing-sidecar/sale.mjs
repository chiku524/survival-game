// The mini planets' sale: the mint page on the game's site (site/mint.html).
//
// A buyer sends the price in BOING from their own wallet to the treasury,
// with Boing Express, and gives this the send's transaction id. Once the
// send is in a block and checked (a plain send of at least the price, to the
// treasury), a planet not yet minted is drawn at random and minted to the
// wallet that paid. So a planet's rarity is a surprise until it is minted.
//
// Whoever runs the world can also give a planet away (`gift`), to any wallet,
// as a sale with nothing paid: the token-guarded /api/planet/gift.
//
// Every sale is written to the sale file before anything is signed, and the
// signed mint before it is sent, so that a restart sees each one through and
// never mints twice for one payment. A payment made when every planet is
// gone is sent back.

import { existsSync, readFileSync, writeFileSync, renameSync } from 'node:fs';
import { randomInt } from 'node:crypto';
import { planetMetadataHash, planetTraits } from './planets.mjs';

/** How long a payment not yet in a block is waited for before the claim fails. */
export const PAYMENT_WAIT_MS = 10 * 60 * 1000;
const TX = /^0x[0-9a-f]{64}$/;
const ADDRESS = /^0x[0-9a-f]{64}$/;
const ID = /^[A-Za-z0-9_-]{8,64}$/;

/**
 * `options`:
 *   chain    chain.mjs (treasury, planets, paymentOf, mintPlanet, planetOwner,
 *            payGas, submit, waitForReceipt, isStaleNonce), or a stand-in
 *   planets  who holds which planet (planets.mjs)
 *   price    what a planet costs, in BOING base units (a bigint)
 *   file     where sales are kept (none: in memory only)
 *   game     the game's name, in each planet's metadata
 *   now, pick(list) -> one of it, log    for tests
 */
export function createSale(options) {
	const { chain, planets } = options;
	const price = BigInt(options.price);
	const file = options.file || '';
	const game = options.game || 'Survival Game';
	const now = options.now || Date.now;
	const pick = options.pick || ((list) => list[randomInt(list.length)]);
	const log = options.log || ((...words) => console.log(...words));
	const sales = file && existsSync(file) ? JSON.parse(readFileSync(file, 'utf8')) : {};
	const running = new Set();

	function save() {
		if (!file) {
			return;
		}
		writeFileSync(`${file}.new`, JSON.stringify(sales, null, '\t'), { mode: 0o600 });
		renameSync(`${file}.new`, file);
	}

	function open(s) {
		return s.state === 'checking' || s.state === 'minting';
	}

	/** What the page (or the game server) is told. */
	function view(s) {
		const said = { tx: s.tx, kind: s.kind, state: s.state };
		if (s.buyer) {
			said.wallet = s.buyer;
		}
		if (s.planet) {
			said.planet = planetTraits(s.planet);
		}
		if (s.mint_tx) {
			said.mint_tx = s.mint_tx;
		}
		if (s.refund_tx) {
			said.refund_tx = s.refund_tx;
		}
		if (s.error) {
			said.error = s.error;
		}
		return said;
	}

	/** A planet for this sale: one not yet minted and not promised to another sale. */
	async function choose(s) {
		const promised = new Set(Object.values(sales).filter((o) => o !== s && open(o) && o.planet).map((o) => o.planet));
		const free = (await planets.unminted()).filter((n) => !promised.has(n));
		if (s.wanted && free.includes(s.wanted)) {
			return s.wanted;
		}
		return free.length > 0 ? pick(free) : 0;
	}

	async function step(s) {
		if (s.state === 'checking') {
			const paid = await chain.paymentOf(s.tx);
			if (!paid) {
				if (now() - s.at > PAYMENT_WAIT_MS) {
					s.state = 'failed';
					s.error = 'No payment with that transaction id reached the chain.';
					save();
				}
				return;
			}
			if (paid.to !== chain.treasury || paid.amount < price) {
				s.state = 'failed';
				s.buyer = paid.from;
				s.error = 'That transaction is not a payment of the price to the treasury.';
				save();
				return;
			}
			s.buyer = paid.from;
			s.paid = String(paid.amount);
			s.planet = await choose(s);
			s.state = s.planet ? 'minting' : 'refunding';
			save();
		}
		if (s.state === 'refunding') {
			const sent = await chain.payGas(s.buyer, BigInt(s.paid), { id: `refund-${s.tx.slice(2, 34)}` });
			s.refund_tx = sent.tx_hash;
			s.state = 'refunded';
			s.error = 'Every planet has been minted. Your payment was sent back.';
			save();
			log(`Sale ${s.tx}: sold out, ${s.paid} sent back to ${s.buyer}`);
			return;
		}
		if (s.state === 'minting') {
			const owner = await chain.planetOwner(s.planet);
			if (owner === s.buyer) {
				return finish(s);
			}
			if (!/^0x0+$/.test(owner)) {
				// Minted to someone else in between (by hand, say): another one.
				s.planet = await choose(s);
				delete s.signedHex;
				delete s.mint_tx;
				s.state = s.planet ? 'minting' : (s.kind === 'sale' ? 'refunding' : 'failed');
				if (s.state === 'failed') {
					s.error = 'Every planet has been minted.';
				}
				save();
				return;
			}
			if (s.signedHex) {
				// Signed and perhaps sent before a restart: the same bytes again.
				try {
					await chain.submit(s.signedHex);
				} catch (err) {
					if (chain.isStaleNonce(err)) {
						delete s.signedHex;
						delete s.mint_tx;
						save();
					}
					throw err;
				}
			} else {
				const id = `planet-${s.tx.slice(2, 34)}-${s.planet}`;
				await chain.mintPlanet(s.buyer, s.planet, planetMetadataHash(game, s.planet), {
					id,
					onSigned: async ({ signedHex, tx_hash }) => {
						s.signedHex = signedHex;
						s.mint_tx = tx_hash;
						save();
					},
				});
			}
			const r = await chain.waitForReceipt(s.mint_tx);
			if (r && r.success === false) {
				delete s.signedHex;
				delete s.mint_tx;
				save();
				return;
			}
			if ((await chain.planetOwner(s.planet)) === s.buyer) {
				finish(s);
			}
		}
	}

	function finish(s) {
		s.state = 'done';
		delete s.signedHex;
		planets.note(s.planet, s.buyer);
		save();
		log(`Planet ${s.planet} (${planetTraits(s.planet).name}) minted to ${s.buyer}`);
	}

	/** Work on a sale until it needs to wait; never two at once for one sale. */
	async function run(s) {
		if (running.has(s.tx)) {
			return;
		}
		running.add(s.tx);
		try {
			for (let i = 0; i < 4 && (open(s) || s.state === 'refunding'); i++) {
				const before = JSON.stringify(s);
				await step(s);
				if (JSON.stringify(s) === before) {
					break;
				}
			}
		} catch (err) {
			log(`Sale ${s.tx}: ${String(err?.message ?? err).slice(0, 200)} (tried again soon)`);
		} finally {
			running.delete(s.tx);
		}
	}

	return {
		price,

		/** `POST /mint/claim {tx}`: a buyer says they have paid. Gives [status, body]. Asked again, the same sale. */
		claim(body) {
			const tx = String(body?.tx || '').toLowerCase();
			if (!TX.test(tx)) {
				return [400, { error: 'tx is the payment transaction id, 0x and 64 hex digits' }];
			}
			let s = sales[tx];
			if (!s) {
				s = { tx, kind: 'sale', state: 'checking', at: now() };
				sales[tx] = s;
				save();
			}
			run(s);
			return [200, view(s)];
		},

		/** `GET /mint/claim/TX`. */
		status(tx) {
			const s = sales[String(tx).toLowerCase()];
			return s ? [200, view(s)] : [404, { error: 'no such claim', state: 'unknown' }];
		},

		/** `POST /api/planet/gift {id, to, planet?}`: whoever runs the world gives a planet away. */
		gift(body) {
			const id = String(body?.id || '');
			const to = String(body?.to || '').toLowerCase();
			const wanted = body?.planet === undefined ? 0 : Number(body.planet);
			if (!ID.test(id) || !ADDRESS.test(to) || !Number.isInteger(wanted)) {
				return [400, { error: 'id (8 to 64 letters, digits, - or _), to (a wallet) and, if you like, planet (a number) are needed' }];
			}
			const key = 'gift:' + id;
			let s = sales[key];
			if (!s) {
				s = { tx: key, kind: 'gift', buyer: to, wanted, state: 'minting', at: now() };
				sales[key] = s;
				save();
			}
			const go = async () => {
				if (!s.planet) {
					s.planet = await choose(s);
					if (!s.planet) {
						s.state = 'failed';
						s.error = 'Every planet has been minted.';
					}
					save();
				}
				await run(s);
			};
			go().catch((err) => log(`Gift ${id}: ${err?.message ?? err}`));
			return [200, view(s)];
		},

		/** What the page shows before anyone pays. */
		async info() {
			const left = (await planets.unminted()).length - Object.values(sales).filter((s) => open(s) && s.planet).length;
			return { price: price.toString(), treasury: chain.treasury, left: Math.max(0, left) };
		},

		/** Every sale still on its way, tried again. Called now and then. */
		settleAll() {
			for (const s of Object.values(sales)) {
				if (open(s) || s.state === 'refunding') {
					if (s.kind === 'gift' && !s.planet) {
						continue;
					}
					run(s);
				}
			}
		},

		/** For tests: every sale has been worked on as far as it can go now. */
		async idle() {
			while (running.size > 0) {
				await new Promise((ok) => setTimeout(ok, 5));
			}
		},

		all() {
			return Object.values(sales).map(view);
		},
	};
}
