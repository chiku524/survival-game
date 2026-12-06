// Deploys the game coin as a BOING token, once: a reference fungible token
// with a fixed supply, all of it minted to the treasury.
//
//   node deploy-token.mjs
//
// With no BOING_TREASURY_SECRET it makes a new treasury key, prints it, and
// stops: keep the key safe (it holds every coin), give the treasury's address
// some testnet BOING for fees (the faucet on boing.network), and run this
// again with BOING_TREASURY_SECRET set. Then it deploys, and prints the
// BOING_TOKEN line for the sidecar.
//
// Settings, from the environment:
//   BOING_TREASURY_SECRET  the treasury key, 0x and 64 hex digits
//   BOING_RPC_URL          the BOING node (https://testnet-rpc.boing.network/)
//   BOING_TOKEN_NAME       the token's name (Survival Game Coin)
//   BOING_TOKEN_SYMBOL     its symbol (SGCOIN)
//   BOING_TOKEN_SUPPLY     how many coins there will ever be (100000000)

import * as ed from '@noble/ed25519';
import { createClient, deployBoingToken, getBoingTokenBalance, senderHexFromSecretKey, waitForReceipt, hexToBytes, formatBoing } from '@boing-network/boing-sdk';

const hex = (bytes) => '0x' + Buffer.from(bytes).toString('hex');

if (!process.env.BOING_TREASURY_SECRET) {
	const secret = ed.utils.randomSecretKey();
	console.log('A new treasury key. Keep it secret and safe: it will hold every coin.');
	console.log(`BOING_TREASURY_SECRET=${hex(secret)}`);
	console.log(`Its address: ${hex(await ed.getPublicKeyAsync(secret))}`);
	console.log('Give that address some testnet BOING for fees, then run this again with BOING_TREASURY_SECRET set.');
	process.exit(0);
}

const client = createClient({ baseUrl: process.env.BOING_RPC_URL || 'https://testnet-rpc.boing.network/', maxRetries: 3 });
const secret = hexToBytes(process.env.BOING_TREASURY_SECRET);
const treasury = await senderHexFromSecretKey(secret);
const supply = BigInt(process.env.BOING_TOKEN_SUPPLY || '100000000');
const gas = BigInt((await client.getBalance(treasury)).balance);
console.log(`Treasury ${treasury} holds ${formatBoing(gas)} BOING`);
if (gas === 0n) {
	console.error('The treasury has no BOING to pay the fees. Give it some testnet BOING first.');
	process.exit(1);
}

const made = await deployBoingToken(client, secret, {
	name: process.env.BOING_TOKEN_NAME || 'Survival Game Coin',
	symbol: process.env.BOING_TOKEN_SYMBOL || 'SGCOIN',
	initialSupply: supply,
});
console.log(`Deploying ${made.tokenHex} (tx ${made.deployTx.txId})`);
const deployed = await waitForReceipt(client, made.deployTx.txId, { timeoutMs: 120000 });
if (!deployed.success) {
	console.error('The deploy failed:', deployed.error);
	process.exit(1);
}
if (made.mintTx) {
	const minted = await waitForReceipt(client, made.mintTx.txId, { timeoutMs: 120000 });
	if (!minted.success) {
		console.error('The mint failed:', minted.error);
		process.exit(1);
	}
}
console.log(`The treasury holds ${await getBoingTokenBalance(client, made.tokenHex, treasury)} coins.`);
console.log('Give the sidecar these two:');
console.log(`BOING_TOKEN=${made.tokenHex}`);
console.log('BOING_TREASURY_SECRET=(the same key)');
