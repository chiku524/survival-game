// Mints mini planets to a wallet, straight from the treasury: each a planet
// nobody holds yet, drawn at random, with a metadata hash of what it is (see
// planets.mjs). Run it only while no sidecar is signing with the treasury key
// (two senders with one key lose payments); while one runs, give planets with
// its POST /api/planet/gift instead.
//
//   BOING_TREASURY_SECRET=0x... BOING_PLANETS=0x... node mint-planets.mjs 0xWALLET [how many]
//   node mint-planets.mjs --list           every planet's name, rarity and look
//
// The wallet can be a player's own, or their game wallet (its address is
// shown at the bank). Whoever holds a planet's NFT can fly to it in the game;
// the sidecar reads who holds which within a minute.
//
// Settings, from the environment:
//   BOING_TREASURY_SECRET  the treasury key, the collection's admin
//   BOING_PLANETS          the collection, from deploy-planets.mjs
//   BOING_RPC_URL          the BOING node (https://testnet-rpc.boing.network/)
//   BOING_GAME_NAME        the game's name, in each planet's metadata (Survival Game)

import {
	createClient,
	hexToBytes,
	createPayoutQueue,
	encodeReferenceMintBatchCalldata,
	MAX_REFERENCE_NFT_V4_MINT_BATCH,
} from '@boing-network/boing-sdk';
import { randomInt } from 'node:crypto';
import { PLANETS, planetTraits, planetToken, planetMetadataHash, planetsOnChain, createPlanets } from './planets.mjs';

const words = (n) => {
	const t = planetTraits(n);
	return `No. ${String(n).padStart(3)}  ${t.name.padEnd(9)} ${t.rarity.padEnd(10)} ${t.look}`;
};

if (process.argv[2] === '--list') {
	for (let n = 1; n <= PLANETS; n++) {
		console.log(words(n));
	}
	process.exit(0);
}

const to = String(process.argv[2] || '').toLowerCase();
const count = Number(process.argv[3] || 1);
if (!/^0x[0-9a-f]{64}$/.test(to) || !Number.isInteger(count) || count < 1 || count > MAX_REFERENCE_NFT_V4_MINT_BATCH) {
	console.error('Usage: node mint-planets.mjs 0xWALLET [how many]   (or --list)');
	process.exit(1);
}
if (!process.env.BOING_TREASURY_SECRET || !process.env.BOING_PLANETS) {
	console.error('Set BOING_TREASURY_SECRET and BOING_PLANETS first (deploy-planets.mjs prints the second).');
	process.exit(1);
}
const client = createClient({ baseUrl: process.env.BOING_RPC_URL || 'https://testnet-rpc.boing.network/', maxRetries: 3 });
const game = process.env.BOING_GAME_NAME || 'Survival Game';
const collection = planetsOnChain(client, process.env.BOING_PLANETS);
const free = await createPlanets({ chain: collection }).unminted();
if (count > free.length) {
	console.error(`Only ${free.length} planets are left to mint.`);
	process.exit(1);
}
const numbers = [];
while (numbers.length < count) {
	numbers.push(free.splice(randomInt(free.length), 1)[0]);
}
numbers.sort((a, b) => a - b);
const queue = createPayoutQueue({ client, secretKey32: hexToBytes(process.env.BOING_TREASURY_SECRET) });
const calldata = encodeReferenceMintBatchCalldata(to, numbers.map(planetToken), numbers.map((n) => planetMetadataHash(game, n)));
const { tx_hash } = await queue.contractCall(collection.collection, calldata, { id: `planets-${numbers.join('-')}`.slice(0, 64) });
console.log(`Minting planets ${numbers.join(', ')} to ${to} (tx ${tx_hash})`);
const r = await queue.waitForReceipt(tx_hash, 120000);
if (r && r.success === false) {
	console.error(`The mint failed: ${r.error}`);
	process.exit(1);
}
for (const n of numbers) {
	console.log(words(n));
}
