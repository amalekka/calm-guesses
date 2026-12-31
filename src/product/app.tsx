import type { Address } from "viem";
import { Calculator } from "lucide-react";
import { useState } from "react";
import { CalmGuesses858eAbi, CalmGuesses858eAddress } from "../contracts";
import { chain, publicClient } from "../lib/chain";
import { DAY, G, T, day, gd, left, many, who, type Ctx, type Product, type View } from "../studio/kit";

const address = CalmGuesses858eAddress[chain.id];
const load = (user: Address, at: bigint) => publicClient.readContract({ address: address!, abi: CalmGuesses858eAbi, functionName: "look", args: [user, at], authorizationList: undefined });
type Data = Awaited<ReturnType<typeof load>>;
const quiet = { day: 20830n, prize: 0n, solvers: 0n, canCollect: false };
const sample: Data = { time: T, pages: 1n, tiles: [12n, 7n, 31n, 44n, 9n, 23n, 18n, 5n, 36n, 14n, 27n, 41n, 8n, 19n, 33n, 22n], target: 113n, solvedToday: false, streak: 4n, solves: 366n, sponsored: G(9400), week: [{ day: 20833n, prize: G(1500), solvers: 31n, canCollect: false }, { day: 20832n, prize: G(1200), solvers: 40n, canCollect: true }, quiet, quiet, quiet, quiet, quiet] };

function Tiles({ tiles, target, done, send }: { tiles: readonly bigint[]; target: number; done: boolean; send: (picks: number) => void }) {
  const [picks, setPicks] = useState(0);
  const chosen = tiles.filter((_, i) => (picks >> i) & 1).map(Number), total = chosen.reduce((a, b) => a + b, 0), hit = chosen.length === 5 && total === target;
  return <div className="sum"><div className="goal"><span>Make</span><b>{target}</b><span role="status">{chosen.length} of 5 · {total}</span></div>
    <div className="tiles">{tiles.map((tile, i) => <button key={i} type="button" className={(picks >> i) & 1 ? "up" : ""} aria-pressed={Boolean((picks >> i) & 1)} disabled={done || (chosen.length === 5 && !((picks >> i) & 1))} onClick={() => setPicks(picks ^ (1 << i))}>{String(tile)}</button>)}</div>
    {hit && !done && <button type="button" className="first" onClick={() => send(picks)}>That’s it. Send my five</button>}</div>;
}

function view({ d, back, now, go }: Ctx<Data>): View {
  const ends = (Number(d.week[0].day) + 1) * DAY;
  return {
    scene: <Tiles key={d.tiles.join()} tiles={d.tiles} target={Number(d.target)} done={d.solvedToday} send={(picks) => go({ label: "Send my five", done: "Solved", method: "solve", args: () => [BigInt(picks)] })} />,
    stats: [["Today’s prize", gd(d.week[0].prize)], ["Solved today", String(d.week[0].solvers)], ["Days in a row", String(d.streak)]],
    title: d.solvedToday ? "Solved. See you tomorrow" : "Your puzzle for today", text: d.solvedToday ? "Your share is ready when the day ends, in " + left(ends, now) + "." : "Pick five tiles that add up to the target. New tiles in " + left(ends, now) + ".",
    acts: [{ label: "Sponsor today’s prize", done: "Thank you, sponsor", method: "sponsor", fields: [{ key: "amount", label: "Amount (G$)", kind: "gd", hint: "500" }], args: (f) => [f.gd("amount")], spend: (f) => f.gd("amount"), say: "It’s shared equally between everyone who solves today." }],
    list: { title: back ? "Earlier prizes" : "Prizes this week", empty: "No prizes yet. Sponsor the first one.", cards: d.week.filter((p, i) => p.prize > 0n && (back > 0 || i > 0)).map((p) => ({ id: String(p.day), title: day(Number(p.day) * DAY), value: gd(p.prize), note: many(p.solvers, "solver") + (p.solvers ? ", " + gd(p.prize / p.solvers) + " each" : ""),
      acts: [p.canCollect && { label: "Collect my share", done: "Share collected", method: "collect", args: () => [p.day] }, !p.solvers && { label: "Move it to today", done: "Prize moved to today", method: "moveOn", args: () => [p.day] }] })) },
  };
}

export const product: Product<Data> = { address, abi: CalmGuesses858eAbi, icon: Calculator, load, sample, view,
  layout: [["mast",["words"]],["puzzle",["scene","next","extra"]],["column",["picture","stats","list","how"]]],
  how: [
  "You get 16 tiles and a target. Pick exactly five that add up to it.",
  "Your tiles are different from everyone else’s, so nobody can copy.",
  "Playing is free. Celo checks your five.",
  "Anyone can sponsor today’s prize. When the day ends it’s shared equally between everyone who solved.",
  "If a day has no solvers, its prize moves to the next one."
] };
