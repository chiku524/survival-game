// A check of the whole link, by hand: runs the sidecar with a wallet made
// here that signs every link as soon as the game asks for one. Then run the
// game's own test against it:
//   node e2e-sign.mjs 8799 &
//   godot ... -- --solo --new-world --test-boing --boing=http://127.0.0.1:8799 --boing-token=e2e-token-0123456789
import http from 'node:http';
import * as ed from '@noble/ed25519';
import { blake3 } from '@noble/hashes/blake3.js';
import { createSidecar } from './server.mjs';
import { createWalletStore } from './wallets.mjs';

const port = Number(process.argv[2] || 8799);
const base = `http://127.0.0.1:${port}`;
const hex = (b) => '0x' + Buffer.from(b).toString('hex');
const secret = ed.utils.randomSecretKey();
const address = hex(await ed.getPublicKeyAsync(secret));
const handle = createSidecar({ token: 'e2e-token-0123456789', publicUrl: base, game: 'E2E', balanceOf: async () => '2250000000000000000',
	// Game wallets kept in memory only, gone when this stops.
	wallets: createWalletStore({ secret: 'e2e-wallet-secret-0123456789abcdef' }) });

async function signLater(code) {
	const words = await (await fetch(`${base}/link/${code}/message?address=${address}`)).json();
	const signature = hex(await ed.signAsync(blake3(new TextEncoder().encode(words.message)), secret));
	const told = await fetch(`${base}/link/${code}`, { method: 'POST', body: JSON.stringify({ address, signature }) });
	console.log('signed', code, told.status);
}

http.createServer((req, res) => {
	console.log(req.method, req.url);
	if (req.method === 'POST' && req.url === '/api/challenge') {
		const end = res.end.bind(res);
		res.end = (body) => {
			end(body);
			setTimeout(() => signLater(JSON.parse(body).code), 1500);
		};
	}
	return handle(req, res);
}).listen(port, '127.0.0.1', () => console.log('e2e sidecar on', port, 'wallet', address));
