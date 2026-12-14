// What the bank (bank.mjs) needs from BOING, on the real chain.
//
// The treasury key holds the game coin's whole supply and pays every
// withdrawal. A second key, the scribe, is worked out from it: it publishes
// each season's chronicle as a media blob and registers .boing names, sends
// the payout queue cannot make. The treasury tops it up with BOING when it
// runs low. Its sends go through the SDK's payout queue, which hands out
// nonces in order, keeps within the node's limit of pending sends per key,
// and calls `onSigned` with the signed bytes before it sends them, so the
// bank can keep them and never pay twice after a crash.

import {
	createPayoutQueue,
	encodeReferenceTransferCalldata,
	getBoingTokenBalance,
	transferBoingToken,
	senderHexFromSecretKey,
	submitSignedTransactionIdempotent,
	waitForReceipt,
	isStaleNonceError,
	hexToBytes,
	encodeReferenceMintBatchCalldata,
	encodeReferenceTransferNftCalldata,
	fetchReferenceNftV4Token,
	encodeMultiTokenMintCalldata,
	fetchMultiTokenBalance,
	fetchNextNonce,
	hexToAccountId,
	signTransactionInputForClient,
	transactionIdFromSignedTransactionHex,
	putBlobPayload,
	blobIdOf,
	blobIdHex,
	mediaBlobUri,
	buildNameCommitTransaction,
	buildNameRegisterTransaction,
	buildNameTransferTransaction,
	boingNameRent,
	rpcTransactionJsonToTransactionInput,
	transactionIdFromUnsignedRpcTransaction,
	accountIdToHex,
} from '@boing-network/boing-sdk';
import { planetToken } from './planets.mjs';
import { blake3 } from '@noble/hashes/blake3.js';

/** BOING base units in one BOING. */
const ONE = 10n ** 18n;

/** How long to wait for a send to be in a block before looking again later. */
export const RECEIPT_MS = 90 * 1000;

/**
 * `options`:
 *   client          a BOING client (createClient)
 *   treasurySecret  the treasury's 32-byte secret key, as 0x and 64 hex digits
 *   token           the game coin's token address
 *   items           the rare finds' NFT collection (Reference NFT v4), or none
 *   titles          the titles' soulbound items contract, or none
 *   planets         the mini planets' NFT collection (Reference NFT v4), or none
 */
export async function createChain(options) {
	const { client, token } = options;
	const items = options.items ? options.items.toLowerCase() : null;
	const titles = options.titles ? options.titles.toLowerCase() : null;
	const planets = options.planets ? options.planets.toLowerCase() : null;
	for (const [name, address] of [['BOING_ITEMS_NFT', items], ['BOING_TITLES', titles], ['BOING_PLANETS', planets]]) {
		if (address && !/^0x[0-9a-f]{64}$/.test(address)) {
			throw new Error(`${name} must be 0x and 64 hex digits`);
		}
	}
	if (!/^0x[0-9a-fA-F]{64}$/.test(options.treasurySecret || '')) {
		throw new Error('BOING_TREASURY_SECRET must be 0x and 64 hex digits');
	}
	if (!/^0x[0-9a-fA-F]{64}$/.test(token || '')) {
		throw new Error('BOING_TOKEN must be the game coin token address, 0x and 64 hex digits');
	}
	const secret = hexToBytes(options.treasurySecret);
	const treasury = (await senderHexFromSecretKey(secret)).toLowerCase();
	// Each job's onSigned is passed through by id.
	const onSignedById = new Map();
	const queue = createPayoutQueue({
		client,
		secretKey32: secret,
		onSigned: async (s) => {
			const hook = onSignedById.get(s.id);
			if (hook) {
				await hook({ signedHex: s.signedHex, tx_hash: s.tx_hash, nonce: s.nonce });
			}
		},
	});

	async function queued(job, opts) {
		onSignedById.set(opts.id, opts.onSigned);
		try {
			return await job();
		} finally {
			onSignedById.delete(opts.id);
		}
	}

	// A queue for each game wallet that sends something (an NFT back to the
	// treasury), made when first needed. One queue per key in this process.
	const walletQueues = new Map();
	function walletQueue(secretHex) {
		if (!walletQueues.has(secretHex)) {
			const hooks = new Map();
			const q = createPayoutQueue({
				client,
				secretKey32: hexToBytes(secretHex),
				onSigned: async (s) => {
					const hook = hooks.get(s.id);
					if (hook) {
						await hook({ signedHex: s.signedHex, tx_hash: s.tx_hash, nonce: s.nonce });
					}
				},
			});
			walletQueues.set(secretHex, { q, hooks });
		}
		return walletQueues.get(secretHex);
	}

	// The scribe: its own key, so that its sends never fight the payout
	// queue for the treasury's nonces. One send at a time, each waited for.
	const scribeSecret = blake3(new Uint8Array([...secret, ...new TextEncoder().encode('survival-game scribe v1')]));
	const scribe = (await senderHexFromSecretKey(scribeSecret)).toLowerCase();
	let scribeLock = Promise.resolve();

	/** Make sure the scribe holds at least `need` BOING base units, from the treasury. */
	async function fundScribe(need) {
		const has = BigInt((await client.getBalance(scribe)).balance);
		if (has >= need) {
			return;
		}
		const sent = await queue.transfer(scribe, need - has + ONE / 2n, { id: `scribe-${Date.now()}` });
		const r = await waitForReceipt(client, sent.tx_hash, { timeoutMs: RECEIPT_MS });
		if (!r.success) {
			throw new Error('the treasury could not top up the scribe');
		}
	}

	/** One send from the scribe: built with the next nonce, kept (onSigned), sent, and waited for. */
	function scribeSend(build, need, opts = {}) {
		const job = scribeLock.then(async () => {
			await fundScribe(need);
			const nonce = await fetchNextNonce(client, scribe);
			const signedHex = await signTransactionInputForClient(client, build(nonce), scribeSecret);
			const tx_hash = transactionIdFromSignedTransactionHex(signedHex).toLowerCase();
			if (opts.onSigned) {
				await opts.onSigned({ signedHex, tx_hash, nonce });
			}
			await submitSignedTransactionIdempotent(client, signedHex);
			await waitForReceipt(client, tx_hash, { timeoutMs: RECEIPT_MS });
			return { tx_hash };
		});
		scribeLock = job.catch(() => {});
		return job;
	}

	function selfTx(nonce, payload) {
		const id = hexToAccountId(scribe);
		return { nonce, sender: id, payload, accessList: { read: [id], write: [id] } };
	}

	return {
		treasury,
		scribe,
		token: token.toLowerCase(),

		/** Publish `text` as a media blob kept for good. Gives {tx_hash, blob, uri}. */
		async publish(text, opts = {}) {
			const data = new TextEncoder().encode(text);
			const id = blobIdOf(data);
			const sent = await scribeSend((nonce) => selfTx(nonce, putBlobPayload({ retention: { kind: 'forever' }, contentType: 'text/markdown; charset=utf-8', data })), ONE, opts);
			return { ...sent, blob: blobIdHex(id), uri: mediaBlobUri(id) };
		},

		/** Step 1 of a .boing name: commit to it, with a salt. */
		nameCommit(label, salt, opts = {}) {
			return scribeSend((nonce) => buildNameCommitTransaction({ nonce, senderHex: scribe, name: label, salt }), ONE / 10n, opts);
		},

		/** Step 2: register it (the rent is burned), pointing at `target`. */
		nameRegister(label, salt, target, opts = {}) {
			return scribeSend((nonce) => buildNameRegisterTransaction({ nonce, senderHex: scribe, name: label, salt, targetHex: target, years: 1 }), boingNameRent(label, 1) * ONE + ONE / 10n, opts);
		},

		/** Step 3: hand it to `owner`. */
		nameTransfer(label, owner, opts = {}) {
			return scribeSend((nonce) => buildNameTransferTransaction({ nonce, senderHex: scribe, name: label, newOwnerHex: owner }), ONE / 10n, opts);
		},

		/** What the chain says of a name, and how long a commit must wait. */
		async nameInfo(label) {
			const info = await client.getNameInfo(label);
			return { available: !!info.available, valid: !!info.valid, error: info.error, minAge: Number(info.registry?.commit_min_age ?? 2), head: Number(info.head_height), owner: info.record?.owner ? String(info.record.owner).toLowerCase() : null };
		},

		chainHeight() {
			return client.chainHeight();
		},

		/** Treasury -> `to`: `amount` coins (token units). */
		payToken(to, amount, opts = {}) {
			return queued(() => queue.contractCall(token, encodeReferenceTransferCalldata(to, amount), { id: opts.id }), opts);
		},

		/** Treasury -> `to`: `amount` BOING base units, for fees. */
		payGas(to, amount, opts = {}) {
			return queued(() => queue.transfer(to, amount, { id: opts.id }), opts);
		},

		/** A token send from a game wallet, signed and not sent: {signedHex, tx_hash}. */
		async signTokenFrom(secretHex, to, amount) {
			const s = await transferBoingToken(client, hexToBytes(secretHex), { tokenHex: token, toHex: to, amount, dryRun: true });
			return { signedHex: s.signedHex, tx_hash: s.txId };
		},

		/** Send signed bytes. The same bytes twice is not an error. */
		submit(signedHex) {
			return submitSignedTransactionIdempotent(client, signedHex);
		},

		tokenBalance(address) {
			return getBoingTokenBalance(client, token, address);
		},

		async nativeBalance(address) {
			return BigInt((await client.getBalance(address)).balance);
		},

		receipt(txHash) {
			return client.getTransactionReceipt(txHash);
		},

		waitForReceipt(txHash) {
			return waitForReceipt(client, txHash, { timeoutMs: RECEIPT_MS });
		},

		items,
		titles,

		/** Treasury (the collection's admin) mints NFT `tokenId` to `to`, with a metadata hash. */
		mintItem(to, tokenId, metadataHash, opts = {}) {
			return queued(() => queue.contractCall(items, encodeReferenceMintBatchCalldata(to, [tokenId], [metadataHash]), { id: opts.id }), opts);
		},

		/** Who holds NFT `tokenId` (the zero account if it was never minted). */
		async itemOwner(tokenId) {
			return String((await fetchReferenceNftV4Token(client, items, tokenId)).owner).toLowerCase();
		},

		/** A game wallet sends NFT `tokenId` to `to`. */
		async sendItemFrom(secretHex, to, tokenId, opts = {}) {
			const { q, hooks } = walletQueue(secretHex);
			hooks.set(opts.id, opts.onSigned);
			try {
				return await q.contractCall(items, encodeReferenceTransferNftCalldata(to, tokenId), { id: opts.id });
			} finally {
				hooks.delete(opts.id);
			}
		},

		/** Treasury (the contract's admin) mints one of soulbound title `titleId` to `to`. */
		mintTitle(to, titleId, opts = {}) {
			return queued(() => queue.contractCall(titles, encodeMultiTokenMintCalldata(to, titleId, 1n), { id: opts.id }), opts);
		},

		/** How many of title `titleId` an address holds. */
		titleBalance(address, titleId) {
			return fetchMultiTokenBalance(client, titles, address, titleId);
		},

		planets,

		/** Treasury (the collection's admin) mints planet `n` to `to`, with a metadata hash. */
		mintPlanet(to, n, metadataHash, opts = {}) {
			return queued(() => queue.contractCall(planets, encodeReferenceMintBatchCalldata(to, [planetToken(n)], [metadataHash]), { id: opts.id }), opts);
		},

		/** Who holds planet `n` (the zero account if it was never minted). */
		async planetOwner(n) {
			return String((await fetchReferenceNftV4Token(client, planets, planetToken(n))).owner).toLowerCase();
		},

		/**
		 * A plain BOING send that is in a block, as {from, to, amount} (amount in
		 * base units, a bigint), or null if `txId` is no such send, is not in a
		 * block yet, or failed.
		 */
		async paymentOf(txId) {
			const r = await client.getTransactionReceipt(txId);
			if (!r || !r.success) {
				return null;
			}
			const block = await client.getBlockByHeight(Number(r.block_height));
			const tx = block?.transactions?.[r.tx_index];
			if (!tx || transactionIdFromUnsignedRpcTransaction(tx).toLowerCase() !== txId.toLowerCase()) {
				return null;
			}
			const input = rpcTransactionJsonToTransactionInput(tx);
			if (input.payload.kind !== 'transfer') {
				return null;
			}
			return { from: accountIdToHex(input.sender).toLowerCase(), to: accountIdToHex(input.payload.to).toLowerCase(), amount: BigInt(input.payload.amount) };
		},

		isStaleNonce(err) {
			return isStaleNonceError(err);
		},
	};
}
