// The mini planets' mint page: reads the sale from the game's BOING sidecar,
// has Boing Express send the price to the treasury, and waits for the planet.
//
// mint-config.json names the sidecar ({"sidecar": "https://..."}), or "/" for
// this site itself, which passes /mint/ and /sdk/ on to the sidecar (see
// vercel.json). With none, the page says the sale opens soon. See
// tools/boing-sidecar/README.md.

const box = document.querySelector("[data-mint]");
const buy = box.querySelector("[data-buy]");
const said = box.querySelector("[data-said]");
const result = box.querySelector("[data-result]");
const RARITY_COLOR = { Common: "#d1d6db", Uncommon: "#73e673", Rare: "#66b3ff", Epic: "#cc80ff", Legendary: "#ffbf40" };

let sidecar = "";
let info = null;
let webWallet = null;
let wallet = null;
let account = "";

function say(text) {
  said.textContent = text;
}

async function getJson(url, init) {
  const res = await fetch(url, init);
  const body = await res.json().catch(() => ({}));
  if (!res.ok && res.status !== 404) throw new Error(body.error || `The sale answered ${res.status}`);
  return { status: res.status, body };
}

async function readSale() {
  try {
    const config = await (await fetch("mint-config.json", { cache: "no-store" })).json();
    sidecar = String(config.sidecar || "");
    sidecar = sidecar === "/" ? location.origin : sidecar.replace(/\/+$/, "");
  } catch (e) {
    sidecar = "";
  }
  if (!sidecar) {
    box.querySelector("[data-price]").textContent = "Soon";
    box.querySelector("[data-left]").textContent = "256";
    buy.textContent = "Sale opens soon";
    say("The sale isn't open yet. Check back soon.");
    return;
  }
  try {
    const { status, body } = await getJson(`${sidecar}/mint/info`);
    if (status === 404) throw new Error("Planets aren't on sale just now.");
    info = body;
  } catch (e) {
    buy.textContent = "Sale unavailable";
    say(e.message || "The sale can't be reached just now.");
    return;
  }
  box.querySelector("[data-price]").textContent = `${info.price_boing} BOING`;
  box.querySelector("[data-left]").textContent = `${info.left} of ${info.total}`;
  if (info.left <= 0) {
    buy.textContent = "Sold out";
    say("Every planet has been minted.");
    return;
  }
  buy.disabled = false;
  say("Testnet BOING only. Your planet goes to the wallet that pays.");
  // Loaded now, so that the popup still opens straight from the click.
  try {
    webWallet = await import(`${sidecar}/sdk/boingWebWallet.js`);
  } catch (e) {
    webWallet = null;
  }
}

function provider() {
  if (globalThis.boing && typeof globalThis.boing.request === "function") return globalThis.boing;
  if (webWallet) return webWallet.createBoingWebWalletProvider({ chainId: "0x" + Number(info.chain_id).toString(16) });
  throw new Error("Install Boing Express, or allow popups for this page, to pay.");
}

function txIdOf(sent) {
  if (typeof sent === "string") return sent;
  return String((sent && (sent.tx_id || sent.tx_hash)) || "");
}

async function connect() {
  wallet = provider();
  const accounts = await wallet.request({ method: "boing_requestAccounts", params: [] });
  account = String((accounts && accounts[0]) || "").toLowerCase();
  if (!account) throw new Error("The wallet gave no address.");
  buy.textContent = `Mint for ${info.price_boing} BOING`;
  say(`Connected: ${account.slice(0, 8)}…${account.slice(-6)}. Your planet will go to this wallet.`);
}

async function pay() {
  buy.disabled = true;
  say("Confirm the payment in your wallet…");
  const sent = await wallet.request({ method: "boing_sendTransaction", params: [{ type: "transfer", to: info.treasury, amount: String(info.price) }] });
  const tx = txIdOf(sent).toLowerCase();
  if (!/^0x[0-9a-f]{64}$/.test(tx)) throw new Error("The wallet didn't return a transaction id.");
  localStorage.setItem("planet-claim", tx);
  await follow(tx);
}

async function follow(tx) {
  buy.disabled = true;
  say("Payment sent. Waiting for it to land and your planet to be minted…");
  await getJson(`${sidecar}/mint/claim`, { method: "POST", headers: { "content-type": "application/json" }, body: JSON.stringify({ tx }) });
  for (let tries = 0; tries < 180; tries++) {
    await new Promise((ok) => setTimeout(ok, 3000));
    const { body } = await getJson(`${sidecar}/mint/claim/${tx}`);
    if (body.state === "done") return show(body);
    if (body.state === "failed" || body.state === "refunded") {
      localStorage.removeItem("planet-claim");
      buy.disabled = false;
      say(body.error || "That didn't work.");
      return;
    }
  }
  say("This is taking longer than usual. Leave the page open, or come back later: it picks up where it left off.");
}

function show(sale) {
  localStorage.removeItem("planet-claim");
  const p = sale.planet;
  result.hidden = false;
  result.style.setProperty("--r", RARITY_COLOR[p.rarity] || "#e8be6a");
  result.querySelector("[data-planet-name]").textContent = `${p.name} (No. ${p.number})`;
  result.querySelector("[data-planet-rarity]").textContent = `${p.rarity} ${p.look} world`;
  result.querySelector("[data-planet-help]").textContent = "Link this wallet at any bank in the game, then fly your star skiff there for one starfuel.";
  buy.textContent = `Mint another for ${info.price_boing} BOING`;
  buy.disabled = false;
  say("Minted to your wallet.");
}

buy.addEventListener("click", async () => {
  try {
    if (!account) await connect();
    else await pay();
  } catch (e) {
    buy.disabled = false;
    const code = e && e.code;
    say(code === 4001 ? "You cancelled in the wallet." : (e && e.message) || "Something went wrong.");
  }
});

await readSale();
// A claim left on its way, from before the page was closed.
const left = localStorage.getItem("planet-claim");
if (info && left) {
  follow(left).catch((e) => say(e.message));
}
