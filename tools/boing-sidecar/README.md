# BOING sidecar

A small service that runs beside a game server. It does three things for BOING (https://boing.network/):

- It makes and keeps a **game wallet** for each account: a BOING key made when the account is made. The key stays here and never goes to the game. A player can take it out once, through a one-off page, to hold the wallet in Boing Express themselves.
- It **links a wallet of the player's own**. The game cannot check a BOING signature (Ed25519 over BLAKE3), and a desktop game cannot talk to a browser wallet, so this does both.

- It **moves coins** between the game and BOING at the town bank, where the game coin is a BOING token (see "Coins in and out" below). It holds the treasury key, which holds the token's supply.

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
| `BOING_TREASURY_SECRET` | none | The treasury key, 0x and 64 hex digits. It holds the game coin. Without it coins do not move |
| `BOING_TOKEN` | none | The game coin's token address, from `deploy-token.mjs` |
| `BOING_PAYMENT_FILE` | `payments.json`, beside `server.mjs` | The record of every payment |
| `BOING_DAILY_LIMIT` | `5000` | Most coins an account takes out in a day |
| `BOING_ITEMS_NFT` | none | The rare finds' NFT collection, from `deploy-collections.mjs`. Without it finds stay in the game |
| `BOING_TITLES` | none | The titles' soulbound items contract, from `deploy-collections.mjs`. Without it titles are not minted |
| `BOING_PLANETS` | none | The mini planets' NFT collection, from `deploy-planets.mjs`. Without it there are no planets |
| `BOING_PLANET_PRICE` | `25` | What a planet costs on the mint page, in BOING. The sale needs `BOING_PLANETS` and the treasury key |
| `BOING_SALE_FILE` | `sales.json`, beside `server.mjs` | The record of every planet sold or given |
| `BOING_MINT_ORIGIN` | `*` | The site the mint page is on (for example `https://survival-game-ten-kappa.vercel.app`), allowed to call `/mint/...` from a browser |
| `BOING_WORLDS_FILE` | `worlds.json`, beside `server.mjs` | The other official worlds and their tokens (see "More worlds"). Without it, only the home world |

Put it behind HTTPS for players (a reverse proxy, or a tunnel). The wallet runs on the player's own PC, so the link page must be reachable from there. Only `/link/...`, `/export/...` and `/sdk/...` need to be public. `/api/...` is for the game server and needs the token.

## Game wallets

`POST /api/wallet {account}` makes the account's wallet if it has none and gives `{address, made}`. Each key is an Ed25519 secret, sealed with AES-256-GCM under a key worked out from `BOING_WALLET_SECRET`, with the account bound in. They are all kept in `BOING_WALLET_FILE`.

**Whoever has both the file and the secret has every key.** Keep the secret out of the file's folder and out of its backups. Back the file up: lose it and the wallets are lost. Lose the secret and the file cannot be opened.

`POST /api/wallet/export {account}` gives a one-off link (`/export/CODE`, ten minutes). The page shows the key once, after the player presses a button, so they can import it into Boing Express. After that the same key is in two places: in the game and in their wallet.

## Coins in and out

The game coin is a BOING reference fungible token: a fixed supply, minted once to the treasury. It has no decimals, so one token is one coin.

### Making the token, once

```
cd tools/boing-sidecar
node deploy-token.mjs
```

With no `BOING_TREASURY_SECRET` it makes a new treasury key, prints it and its address, and stops. Give that address some testnet BOING for fees (the faucet on boing.network), then run it again with the key set:

```
BOING_TREASURY_SECRET=0x... node deploy-token.mjs
```

It deploys the token, mints the supply (`BOING_TOKEN_SUPPLY`, 100,000,000 unless set) to the treasury, and prints `BOING_TOKEN=0x...`. `BOING_TOKEN_NAME` and `BOING_TOKEN_SYMBOL` set its name (Survival Game Coin) and symbol (SGCOIN).

**The treasury key holds every coin.** Keep it as you keep `BOING_WALLET_SECRET`: out of the repository, out of the sidecar's folder and its backups. The treasury also needs BOING for fees: every payout and every top-up costs a little.

### How a payment works

The game server names each payment with an id and asks about it until it is `done` or `failed`. Asking again with the same id gives the same payment, never a second one.

- `POST /api/withdraw {id, account, to, amount}`: the game has already taken the coins; the treasury sends `amount` tokens to `to`. Refused (409) if the account has a payment on its way (`busy`) or it would go over the daily limit (`limit`, with `left`).
- `POST /api/deposit {id, account, amount}`: the account's game wallet sends `amount` tokens to the treasury. If the wallet has too little BOING for the fee, the treasury sends it 0.01 BOING first, at most three times a day.
- `GET /api/payment/ID`: `{id, kind, state, amount, tx_hash?, error?}`. The state is `pending`, `submitted`, `done` or `failed`. 404 if there was never such a payment.
- `GET /api/bank?account=KEY`: `{coins: true, left}` where coins move, `{coins: false}` where they do not.
- `GET /api/balance/ADDRESS` also gives `coins`, the tokens held, where coins move.

Every payment is written to `BOING_PAYMENT_FILE` before anything is signed, and the signed bytes before they are sent. After a crash or restart the sidecar looks at every payment still on its way: one never signed is tried again, one signed is sent again as the same bytes (which cannot pay twice), and one whose nonce went to something else is `failed`. The treasury's sends go through the SDK's payout queue, one key in one process. Do not run two sidecars with the same treasury key.

## Rare finds and titles

```
BOING_TREASURY_SECRET=0x... node deploy-collections.mjs
```

deploys two contracts with the treasury as admin and prints `BOING_ITEMS_NFT` and `BOING_TITLES`:

- **Rare finds:** a Reference NFT v4 collection. Each find sent out is one NFT with a fresh random id, and a metadata hash of the game, the find and the id. The sidecar keeps which id is which find in its payment record, so keep that file as you keep the wallet file.
- **Titles:** soulbound items (`transfer` always fails; the holder or the admin can burn). Item 1 is Founder, 2 Beast Slayer, 3 Master, 4 Relic Finder, each with its name and words as the item's metadata hash.

Payments, the same way as coins:

- `POST /api/item/out {id, account, to, item}`: the game has taken the find; the treasury mints its NFT to `to`. The payment says its `token`.
- `POST /api/item/in {id, account, token}`: the game wallet sends one of this world's NFTs back to the treasury (topped up for the fee if need be); once done, the game gives the find (`item`). 404 if the token is not one of this world's finds out on the chain.
- `POST /api/title {id, account, to, title}`: mints title `founder`, `slayer`, `master` or `relic` to `to`, once for each account and title: asked again, it gives the one there is. Titles never wait on a coin or a find, or hold one up.
- `GET /api/items/ADDRESS`: `{items: [{token, item}]}`, this world's finds the address holds. It reads each find out on the chain, so it gets slower as more go out.
- `GET /api/bank` also says `items` and `titles`.

## Charters, deeds, names and chronicles

- `POST /api/charter {id, account, to, civ}`: mints a civilization's charter, an NFT in the rare finds' collection, to `to`, once for each civilization. It is not listed by `/api/items` and never comes into the game.
- House deeds are rare finds as far as the sidecar is concerned: `POST /api/item/out` with an `item` that begins `Deed ` (up to 80 characters). The game keeps which pieces a deed is for, and moves them to whoever brings it in.
- `POST /api/chronicle {id, title, text}`: publishes `text` (Markdown, up to 60,000 characters) as a media blob kept forever. The payment says its `blob` id and `uri` (`boing://blob/0x...`) at once. Blobs are testnet only for now.
- `POST /api/name {id, account, name, to}`: claims `name.boing` (normalized: a-z, 0-9 and hyphens, 3 to 32) for a year: a commit, a register once the commit is `commit_min_age` blocks old, and a transfer to `to`. Each step is kept as it is signed, so a restart carries on from the step it was at. Its `step` says where it is. 409 if this sidecar has claimed that name already; `failed` if the chain says it is taken. The rent (1 BOING a year for 6 letters or more, up to 10 for 3) is burned from the scribe. Names are testnet only for now.

**The scribe.** Chronicles and names are not sends the payout queue makes, so they come from a second key, worked out from the treasury key (BLAKE3 of it and a fixed phrase): nothing more to keep safe. Its sends go one at a time. Before each, the treasury tops it up with enough BOING for the fee or the rent. Its address is printed when the sidecar starts.

## Mini planets

Each NFT of this collection is a mini planet in the game (see the game's README). Planet N is token N (a 32-byte word), from 1 to 256. Everything about a planet comes from its number alone: its name, its rarity (Common, Uncommon, Rare, Epic or Legendary) and which moon it looks like. `planets.mjs` works these out exactly as the game does, and `planets.test.mjs` checks that the two agree.

```
BOING_TREASURY_SECRET=0x... node deploy-planets.mjs      # once: prints BOING_PLANETS
node mint-planets.mjs --list                             # every planet's name, rarity and look
```

Then start the sidecar with `BOING_PLANETS` set (and the treasury key, for the sale).

- **The sale.** The site's mint page (`site/mint.html`; `site/mint-config.json` names the sidecar's public address, or `"/"` when `vercel.json` passes the site's own `/mint/` and `/sdk/` on to it, so buyers only ever see the game's site) reads `GET /mint/info` (price, treasury, planets left). The buyer's Boing Express sends the price to the treasury as a plain transfer. The page gives the transaction id to `POST /mint/claim {tx}` and asks `GET /mint/claim/TX` until it is `done`. The sidecar finds the send in its block and checks that it is a transfer of at least the price to the treasury. It then draws a planet nobody holds yet, at random, and mints it to the wallet that paid, with a metadata hash of the planet's game, number, name, rarity and look. A claim for the same transaction gives the same sale, never a second planet. If every planet is gone, the payment is sent back. A payment that never reaches the chain fails after ten minutes. Each sale is written to `BOING_SALE_FILE` before anything is signed, and the signed mint before it is sent, so a restart sees it through. `/mint/...` is public. Put it behind HTTPS with the rest and set `BOING_MINT_ORIGIN` to the site.
- **Giving one away.** `POST /api/planet/gift {id, to, planet?}` (with the token) mints a free planet, or the one named if nobody holds it, to `to`, through the same queue. Use this while the sidecar runs. `mint-planets.mjs 0xWALLET [how many]` mints random free planets straight from the treasury, but only while no sidecar is signing with that key.
- **Who holds which.** `GET /api/planets/ADDRESS` gives `{planets: [7, 42]}`. Every planet's owner is read from the chain at most once a minute, all at once, however many players ask. The read starts when the sidecar does and runs in the background after that, so nobody waits for it but the very first visitor after a start. `GET /api/bank` says `planets: true` when `BOING_PLANETS` is set.
- **Rarity is public.** A planet's rarity is known from its number, which is why each one sold or given is drawn at random from those left.

## More worlds

One sidecar serves every official world: the one that holds the treasury key. A key's transactions go out in nonce order, so two sidecars signing with the same treasury would hand out the same nonce twice and lose one of each pair of payments. Every world's game server talks to this one sidecar instead, each with a token of its own.

- **The home world** uses `BOING_SIDECAR_TOKEN`, as before. Nothing about it changes.
- **Each other world** is listed in `worlds.json` beside `server.mjs` (or `BOING_WORLDS_FILE`). Never commit it:

  ```json
  {
    "north": { "token": "a long random token", "label": "The North", "dailyCap": 50000 },
    "isles": { "token": "another one", "label": "The Isles" }
  }
  ```

  A world's name is 1 to 24 lowercase letters, digits or hyphens; its token is at least 16 characters and no other world's. Start that world's game server with the sidecar's address and its own token (`--boing=https://sidecar.example.org --boing-token=...`). A bad file stops the sidecar at start.
- **Kept apart.** A world's accounts, game wallets, payment ids, titles, charters and link challenges are its own: the North's `ada` is kept as `north:ada`, and its payment `pay-1` as `north/pay-1`. A world can only ask about its own. Whatever `world` a game server puts in what it sends is overwritten with the one its token is for.
- **Players see which world.** The message a player signs says `in Survival Game (The North)`, and another world's chronicles and charters carry its label. `GET /api/bank` says `world` (empty for the home world).
- **A daily cap for each world.** On top of each account's daily limit, all of a world's players together take out at most `dailyCap` coins a day (50,000 when the file gives none; the home world has none). A world server whose token leaks can lose no more than that.
- **One chain for all.** Coins taken out in one world can be brought into another, and so can rare finds: they are the same token and the same collection. A house deed (an item that begins `Deed `) comes in only in the world it went out from, where its house is, and `GET /api/items/ADDRESS` lists another world's deeds for no one. .boing names are one list for every world.
- **Watching them.** `GET /api/worlds`, with the home world's token only, gives each world's coins out today, what is left of its cap, and its payments still on their way.

**Your own node.** The public RPC lets one address send 30 transactions a minute, and every world's payments now come from this one sidecar. If that gets tight, run a BOING node (see the docs' "Join testnet") and point `BOING_RPC_URL` at it.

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

`npm test` runs `server.test.mjs` with a wallet made in the test, and `bank.test.mjs` (worlds included) with a stand-in for the chain; nothing reaches BOING. `e2e-sign.mjs` runs the service with such a wallet that signs every link at once, to try the game against it by hand (its first lines say how).
