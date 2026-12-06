// What the bank (bank.mjs) needs from BOING, on the real chain.
//
// The treasury key holds the game coin's whole supply and pays every
// withdrawal. Its sends go through the SDK's payout queue, which hands out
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
} from '@boing-network/boing-sdk';

/** How long to wait for a send to be in a block before looking again later. */
export const RECEIPT_MS = 90 * 1000;

/**
 * `options`:
 *   client          a BOING client (createClient)
 *   treasurySecret  the treasury's 32-byte secret key, as 0x and 64 hex digits
 *   token           the game coin's token address
 *   items           the rare finds' NFT collection (Reference NFT v4), or none
 *   titles          the titles' soulbound items contract, or none
 */
export async function createChain(options) {
	const { client, token } = options;
	const items = options.items ? options.items.toLowerCase() : null;
	const titles = options.titles ? options.titles.toLowerCase() : null;
	for (const [name, address] of [['BOING_ITEMS_NFT', items], ['BOING_TITLES', titles]]) {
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

	return {
		treasury,
		token: token.toLowerCase(),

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

		isStaleNonce(err) {
			return isStaleNonceError(err);
		},
	};
}
