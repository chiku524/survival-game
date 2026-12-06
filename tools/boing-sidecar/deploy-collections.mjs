// Deploys the two collections the sidecar mints into, once, with the
// treasury as their admin:
//
//   - rare finds: a Reference NFT v4 collection, one NFT for each find sent out
//   - titles: soulbound items (they can never be passed on), one item id for
//     each title, with its name and words set as the item's metadata hash
//
//   BOING_TREASURY_SECRET=0x... node deploy-collections.mjs
//
// The treasury pays the fees, so it needs some testnet BOING. It prints the
// BOING_ITEMS_NFT and BOING_TITLES lines for the sidecar.
//
// Settings, from the environment:
//   BOING_TREASURY_SECRET  the treasury key, 0x and 64 hex digits (see deploy-token.mjs)
//   BOING_RPC_URL          the BOING node (https://testnet-rpc.boing.network/)
//   BOING_GAME_NAME        the game's name, in the collections' names (Survival Game)

import { blake3 } from '@noble/hashes/blake3.js';
import {
	createClient,
	senderHexFromSecretKey,
	fetchNextNonce,
	hexToBytes,
	hexToAccountId,
	signTransactionInputForClient,
	submitSignedTransactionIdempotent,
	transactionIdFromSignedTransactionHex,
	predictNonceDerivedContractAddress,
	waitForReceipt,
	buildReferenceNftV4DeployMetaTx,
	buildReferenceSoulboundItemsDeployMetaTx,
	createPayoutQueue,
	encodeMultiTokenSetItemMetadataCalldata,
	formatBoing,
} from '@boing-network/boing-sdk';
import { TITLES } from './bank.mjs';

if (!process.env.BOING_TREASURY_SECRET) {
	console.error('Set BOING_TREASURY_SECRET first (deploy-token.mjs makes one).');
	process.exit(1);
}
const client = createClient({ baseUrl: process.env.BOING_RPC_URL || 'https://testnet-rpc.boing.network/', maxRetries: 3 });
const secret = hexToBytes(process.env.BOING_TREASURY_SECRET);
const treasury = await senderHexFromSecretKey(secret);
const game = process.env.BOING_GAME_NAME || 'Survival Game';
console.log(`Treasury ${treasury} holds ${formatBoing(BigInt((await client.getBalance(treasury)).balance))} BOING`);

/** Deploy one pinned template from its deploy meta, and wait for it. Gives its address. */
async function deploy(meta) {
	const nonce = await fetchNextNonce(client, treasury);
	const sender = hexToAccountId(treasury);
	const tx = {
		nonce,
		sender,
		payload: {
			kind: 'contractDeployWithPurposeAndMetadata',
			bytecode: hexToBytes(meta.bytecode),
			purposeCategory: meta.purpose_category,
			descriptionHash: meta.description_hash ? hexToBytes(meta.description_hash) : null,
			assetName: meta.asset_name,
			assetSymbol: meta.asset_symbol,
			create2Salt: null,
		},
		accessList: { read: [sender], write: [sender] },
	};
	// The Quality Gate checks a deploy before it costs anything.
	const qa = await client.qaCheck(meta.bytecode, meta.purpose_category, undefined, meta.asset_name, meta.asset_symbol);
	if (qa.result === 'reject') {
		throw new Error(`the Quality Gate refused ${meta.asset_name}: ${qa.message || qa.rule_id}`);
	}
	const signedHex = await signTransactionInputForClient(client, tx, secret);
	await submitSignedTransactionIdempotent(client, signedHex);
	const txId = transactionIdFromSignedTransactionHex(signedHex);
	const address = predictNonceDerivedContractAddress(treasury, nonce);
	console.log(`Deploying ${meta.asset_name} at ${address} (tx ${txId})`);
	const r = await waitForReceipt(client, txId, { timeoutMs: 120000 });
	if (!r.success) {
		throw new Error(`the deploy of ${meta.asset_name} failed: ${r.error}`);
	}
	return address;
}

const items = await deploy(buildReferenceNftV4DeployMetaTx({ name: `${game} Rare Finds`, symbol: 'SGFIND' }));
const titles = await deploy(buildReferenceSoulboundItemsDeployMetaTx({ name: `${game} Titles`, symbol: 'SGTITLE' }));

// Each title's name and words, as its metadata hash.
const queue = createPayoutQueue({ client, secretKey32: secret });
for (const [key, t] of Object.entries(TITLES)) {
	const hash = '0x' + Buffer.from(blake3(new TextEncoder().encode(JSON.stringify({ game, title: t.name, words: t.words })))).toString('hex');
	const { tx_hash } = await queue.contractCall(titles, encodeMultiTokenSetItemMetadataCalldata(t.id, hash), { id: `title-${key}` });
	await queue.waitForReceipt(tx_hash, 120000);
	console.log(`Title ${t.id} is ${t.name}`);
}

console.log('Give the sidecar these two:');
console.log(`BOING_ITEMS_NFT=${items}`);
console.log(`BOING_TITLES=${titles}`);
