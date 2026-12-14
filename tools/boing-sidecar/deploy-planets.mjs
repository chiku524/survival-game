// Deploys the mini planets' collection, once, with the treasury as its admin:
// a Reference NFT v4 collection in which planet N is token N (see planets.mjs).
//
//   BOING_TREASURY_SECRET=0x... node deploy-planets.mjs
//
// The treasury pays the fee, so it needs some testnet BOING. It prints the
// BOING_PLANETS line for the sidecar. Nothing is minted: mint-planets.mjs
// does that, a few at a time, as planets are handed out.
//
// Settings, from the environment:
//   BOING_TREASURY_SECRET  the treasury key, 0x and 64 hex digits (see deploy-token.mjs)
//   BOING_RPC_URL          the BOING node (https://testnet-rpc.boing.network/)
//   BOING_GAME_NAME        the game's name, in the collection's name (Survival Game)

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
	formatBoing,
} from '@boing-network/boing-sdk';
import { PLANETS } from './planets.mjs';

if (!process.env.BOING_TREASURY_SECRET) {
	console.error('Set BOING_TREASURY_SECRET first (deploy-token.mjs makes one).');
	process.exit(1);
}
const client = createClient({ baseUrl: process.env.BOING_RPC_URL || 'https://testnet-rpc.boing.network/', maxRetries: 3 });
const secret = hexToBytes(process.env.BOING_TREASURY_SECRET);
const treasury = await senderHexFromSecretKey(secret);
const game = process.env.BOING_GAME_NAME || 'Survival Game';
console.log(`Treasury ${treasury} holds ${formatBoing(BigInt((await client.getBalance(treasury)).balance))} BOING`);

const meta = buildReferenceNftV4DeployMetaTx({ name: `${game} Mini Planets`, symbol: 'SGPLANET' });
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
	console.error(`The Quality Gate refused ${meta.asset_name}: ${qa.message || qa.rule_id}`);
	process.exit(1);
}
const signedHex = await signTransactionInputForClient(client, tx, secret);
await submitSignedTransactionIdempotent(client, signedHex);
const txId = transactionIdFromSignedTransactionHex(signedHex);
const address = predictNonceDerivedContractAddress(treasury, nonce);
console.log(`Deploying ${meta.asset_name} (${PLANETS} planets at most) at ${address} (tx ${txId})`);
const r = await waitForReceipt(client, txId, { timeoutMs: 120000 });
if (!r.success) {
	console.error(`The deploy failed: ${r.error}`);
	process.exit(1);
}
console.log('Give the sidecar this:');
console.log(`BOING_PLANETS=${address}`);
