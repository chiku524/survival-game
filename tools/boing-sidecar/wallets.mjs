// Game wallets: a BOING key made for each game account, kept here and never
// sent to the game.
//
// Each key is an Ed25519 secret (32 bytes); its address is its public key.
// Keys are kept in one JSON file, each sealed with AES-256-GCM under a key
// worked out from BOING_WALLET_SECRET, with the account it belongs to bound
// in (so a sealed key copied to another account's entry will not open).
// Whoever has both the file and the secret has every key, so keep the secret
// out of the file's folder and out of backups of it.
//
// A player can take their key out (export) through a one-off page, to put it
// into Boing Express and hold the wallet themselves.

import { randomBytes, scryptSync, createCipheriv, createDecipheriv } from 'node:crypto';
import { readFileSync, writeFileSync, renameSync, existsSync } from 'node:fs';
import * as ed from '@noble/ed25519';

const hex = (bytes) => '0x' + Buffer.from(bytes).toString('hex');

/**
 * The store of game wallets. `options`:
 *   file    where they are kept (JSON)
 *   secret  the secret they are sealed under, 32 characters or more
 */
export function createWalletStore(options) {
	if (!options.secret || options.secret.length < 32) {
		throw new Error('BOING_WALLET_SECRET must be set, 32 characters or more');
	}
	const file = options.file;
	const seal = scryptSync(options.secret, 'survival-game boing wallets v1', 32);
	// account -> {address, iv, tag, sealed, made}
	const wallets = file && existsSync(file) ? JSON.parse(readFileSync(file, 'utf8')) : {};

	function save() {
		if (!file) {
			return;
		}
		// Written beside it and then moved over it, so a crash never leaves half a file.
		const next = `${file}.new`;
		writeFileSync(next, JSON.stringify(wallets, null, '\t'), { mode: 0o600 });
		renameSync(next, file);
	}

	function open(account) {
		const w = wallets[account];
		const decipher = createDecipheriv('aes-256-gcm', seal, Buffer.from(w.iv, 'hex'));
		decipher.setAAD(Buffer.from(account, 'utf8'));
		decipher.setAuthTag(Buffer.from(w.tag, 'hex'));
		return Buffer.concat([decipher.update(Buffer.from(w.sealed, 'hex')), decipher.final()]);
	}

	return {
		/** The address of an account's wallet, or null if it has none. */
		addressOf(account) {
			return wallets[account]?.address ?? null;
		},

		/** Make an account's wallet if it has none. Gives {address, made}. */
		async make(account) {
			if (wallets[account]) {
				return { address: wallets[account].address, made: false };
			}
			const secret = ed.utils.randomSecretKey();
			const address = hex(await ed.getPublicKeyAsync(secret));
			const iv = randomBytes(12);
			const cipher = createCipheriv('aes-256-gcm', seal, iv);
			cipher.setAAD(Buffer.from(account, 'utf8'));
			const sealed = Buffer.concat([cipher.update(secret), cipher.final()]);
			wallets[account] = { address, iv: iv.toString('hex'), tag: cipher.getAuthTag().toString('hex'), sealed: sealed.toString('hex'), made: new Date().toISOString() };
			save();
			return { address, made: true };
		},

		/** An account's secret key, as 0x and 64 hex digits, for export. */
		async secretOf(account) {
			if (!wallets[account]) {
				return null;
			}
			const secret = open(account);
			// Make sure it is the key for the address on record.
			if (hex(await ed.getPublicKeyAsync(secret)) !== wallets[account].address) {
				throw new Error('a sealed key does not match its address');
			}
			return hex(secret);
		},

		/** How many wallets there are. */
		size() {
			return Object.keys(wallets).length;
		},
	};
}
