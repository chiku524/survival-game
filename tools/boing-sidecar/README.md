# BOING sidecar

A small service that runs beside a game server. It does two things for BOING (https://boing.network/):

- It makes and keeps a **game wallet** for each account: a BOING key made when the account is made. The key stays here and never goes to the game. A player can take it out once, through a one-off page, to hold the wallet in Boing Express themselves.
- It **links a wallet of the player's own**. The game cannot check a BOING signature (Ed25519 over BLAKE3), and a desktop game cannot talk to a browser wallet, so this does both.

It sends nothing to the chain yet.

## Running it

Node 20 or later.

```
cd tools/boing-sidecar
npm ci
BOING_SIDECAR_TOKEN=a-long-random-secret BOING_WALLET_SECRET=another-secret-of-32-characters-or-more BOING_PUBLIC_URL=https://link.example.org node server.mjs
```

Then start the game server with the same token and the sidecar's address:

```
BOING_SIDECAR_URL=http://127.0.0.1:8787 BOING_SIDECAR_TOKEN=a-long-random-secret godot --headless --path . -- --server
```

(or `--boing=http://127.0.0.1:8787 --boing-token=...` after `--`).

| Setting | Default | What it is |
|---|---|---|
| `BOING_SIDECAR_TOKEN` | none, required | Shared with the game server. At least 16 characters |
| `BOING_SIDECAR_PORT` | `8787` | Port to listen on |
| `BOING_SIDECAR_HOST` | `0.0.0.0` | Address to listen on |
| `BOING_PUBLIC_URL` | `http://localhost:PORT` | Where players reach this service in a browser. Links are made from it |
| `BOING_RPC_URL` | `https://testnet-rpc.boing.network/` | The BOING node balances are read from |
| `BOING_GAME_NAME` | `Survival Game` | The game's name in the message players sign |
| `BOING_WALLET_SECRET` | none | What game wallets are sealed under. At least 32 characters. Without it there are no game wallets |
| `BOING_WALLET_FILE` | `wallets.json`, beside `server.mjs` | Where game wallets are kept |

Put it behind HTTPS for players (a reverse proxy, or a tunnel). The wallet runs on the player's own PC, so the link page must be reachable from there. Only `/link/...`, `/export/...` and `/sdk/...` need to be public. `/api/...` is for the game server and needs the token.

## Game wallets

`POST /api/wallet {account}` makes the account's wallet if it has none and gives `{address, made}`. Each key is an Ed25519 secret, sealed with AES-256-GCM under a key worked out from `BOING_WALLET_SECRET`, with the account bound in. They are all kept in `BOING_WALLET_FILE`.

**Whoever has both the file and the secret has every key.** Keep the secret out of the file's folder and out of its backups. Back the file up: lose it and the wallets are lost. Lose the secret and the file cannot be opened.

`POST /api/wallet/export {account}` gives a one-off link (`/export/CODE`, ten minutes). The page shows the key once, after the player presses a button, so they can import it into Boing Express. After that the same key is in two places: in the game and in their wallet.

## How a link works

1. The game server asks for a challenge: `POST /api/challenge {character, label}` gives a code and a link (`/link/CODE`).
2. The player opens the link. The page asks Boing Express for the address (`boing_requestAccounts`), fetches the exact words to sign, and has the wallet sign them (`boing_signMessage`). It uses the extension if it is there, else the web wallet in a popup.
3. The words name the character, the address, a one-off nonce, and the chain:

   ```
   Link this BOING wallet to Ada in Survival Game
   Address: 0x...
   Nonce: 3f9c...
   Chain: 6913
   ```

4. The service checks the signature: Ed25519 over BLAKE3 of the words, with the address as the public key, as the BOING docs' "Sign in with Boing" describes.
5. The game server asks `GET /api/link/CODE`, and gets `{state: "linked", character, address}` once, then `gone`.

A challenge lasts ten minutes and is thrown away after five wrong signatures. `GET /api/balance/ADDRESS` reads a balance through `@boing-network/boing-sdk` and gives it in base units and in BOING.

## Tests

`npm test` runs `server.test.mjs` with a wallet made in the test; nothing reaches BOING. `e2e-sign.mjs` runs the service with such a wallet that signs every link at once, to try the game against it by hand (its first lines say how).
