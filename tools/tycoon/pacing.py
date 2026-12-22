#!/usr/bin/env python3
"""CrimeLife tycoon pacing calculator (design only, no game code).

Sets a price for every buy from the wait we want before it, then plays the result as three kinds of
player and checks the promises in the vault note "Tycoon Plan". Change RUNS, waits or gains and run:
    python3 tools/tycoon/pacing.py            # report + checks
    python3 tools/tycoon/pacing.py --table    # first run, buy by buy, as Markdown
ponytail: one income figure, not per line; good enough for pacing, split by line when real prices are tuned.
"""
import random, sys

HAND = 12.5                 # $/s crushing scrap by hand ($50 a part, 4 s each)
HOT = 3.0                   # stations with loot in them pay x3
UNMANNED, FIRST_WORKER, NEXT_WORKER = .4, .6, .2   # nobody: 40 %; first worker +60 %, every other +20 %, times their quality; an empty post never costs
REP = 2.0                   # income multiplier per Go Bigger
TRIP, HOME = 210, 210       # after the first ten minutes: half out, half home
CAR_TRIP, FIRST_ROB = (180, 270), 480   # 3:00 to 4:30 steal a parked car down the road; 8:00 the first robbery
CAR_CASH = 1000
ROB_MINUTES = 2             # a robbery brought home pays at least this many minutes of income
HOT_SECONDS = 240           # one haul keeps the base hot this long
ROLL0, ROLL_GROWTH = 300, 1.2
REBUILD_WAIT = 35           # after Go Bigger, a room you had comes back whole in one tap, priced at 35 s of income
ODDS = [("Common", 10, .60, 1.0), ("Rare", 11, .28, 1.25), ("Epic", 14, .10, 1.6), ("Legendary", 10, .02, 2.0)]

# First run by hand: (room, name, wait wanted in s, income gain, new worker posts)
FIRST = [
 ("Foundry", "Power Press", 0, 0, 1), ("Foundry", "Scrap Feeder 1", 15, .60, 0), ("Foundry", "Conveyor", 18, .40, 0),
 ("Foundry", "Scrap Feeder 2", 20, .35, 0), ("Foundry", "Loader's spot", 22, .15, 1), ("Foundry", "Moulder", 25, .30, 0),
 ("Foundry", "Scrap Feeder 3", 28, .22, 0), ("Foundry", "Bigger Cash Box", 30, .10, 0),
 ("Bar", "Bar Counter", 32, .12, 1), ("Bar", "Stools and Regulars", 35, .12, 0), ("Foundry", "Scrap Feeder 4", 55, .16, 0),
 ("Warehouse", "Loot Shelves", 55, .10, 0), ("Foundry", "Sorter's spot", 60, .08, 1), ("Foundry", "Scrap Feeder 5", 65, .13, 0),
 ("Reception", "Order Board", 65, .08, 0), ("Bar", "Jukebox", 70, .08, 0), ("Foundry", "Scrap Feeder 6", 75, .11, 0),
 ("Warehouse", "Forklift", 75, .10, 0), ("Dispatch", "Radio Desk", 80, .08, 1), ("Dispatch", "Runner's Van", 85, .10, 0),
 ("Foundry", "Hydraulic Press", 90, .18, 0), ("Bar", "Stage and Lights", 90, .08, 0), ("Warehouse", "Second Shelves", 100, .08, 0),
 ("Reception", "Southside Sign", 100, .08, 0), ("Dispatch", "City Map Wall", 105, .08, 0), ("Foundry", "Double Moulder", 110, .15, 0),
]
# Later runs: (name, new buys, first wait, last wait, average gain, new posts, robbery cash on a good trip)
RUNS = [
 ("1 Corner Crew", len(FIRST), None, None, None, None, 2500),
 ("2 Paper Money", 24, 100, 320, .065, 5, 5000),
 ("3 Armed", 25, 170, 440, .055, 3, 9000),
 ("4 Wheels", 27, 220, 500, .05, 5, 15000),
 ("5 Kingpin", 34, 240, 540, .045, 6, 25000),
]
GO_BIGGER_WAIT = [270, 480, 600, 720, 0]

def nice(x):
    if x <= 0: return 0
    m = 10 ** (len(str(int(x))) - 2) if x >= 10 else 1
    return int(max(round(x / m), 1) * m)

def catalogue():
    """[(run, room, name, gain, post, price)], prices from wanted waits at the expected average income."""
    out, base, avg_hot, jobs = [], 10.0, 1 + (HOT - 1) * .5, 0
    def crewed(r): q = 1 + .08 * r; return UNMANNED + (FIRST_WORKER * q + NEXT_WORKER * q * (jobs - 1) if jobs else 0)   # the income a normal crew gives
    for r, (name, n, w0, w1, gain, posts, _) in enumerate(RUNS):
        rows = FIRST if r == 0 else [(name, f"buy {i+1}", w0 + (w1 - w0) * i / (n - 1), gain, int(i % max(n // posts, 1) == 0 and i // max(n // posts, 1) < posts)) for i in range(n)]
        for room, item, wait, g, post in rows:
            price = 250 if (r == 0 and wait == 0) else nice(wait * base * REP ** r * avg_hot * crewed(r))
            out.append((r, room, item, g, post, price))
            base *= 1 + g; jobs += post
        out.append((r, name, "GO BIGGER", 0, 0, nice(GO_BIGGER_WAIT[r] * base * REP ** r * avg_hot * crewed(r))))
    return out

def rebuild(cat, r):
    """What a new run has to buy: every room of the runs before as one cheap tap each, then the new things one by one."""
    rooms = {}
    for q, room, item, g, post, price in cat:
        if q < r and item != "GO BIGGER":
            o = rooms.setdefault((q, room), [0, 0]); o[0] = (1 + o[0]) * (1 + g) - 1; o[1] += post
    out, base = [], 10.0
    for (q, room), (g, post) in rooms.items():
        out.append((q, room, "whole room", g, post, nice(REBUILD_WAIT * base * REP ** r))); base *= 1 + g
    return out + [c for c in cat if c[0] == r]

def play(cat, trips=True, act=3, luck=.8, seed=1, log=None):
    """Second by second. act = seconds each buy takes to do. Returns [seconds at the end of each run], rolls, crew."""
    rnd, t, cash, hot, rolls, owned = random.Random(seed), 0.0, 0.0, 0, 1, {"Ryder": 1.0}
    ends, got, spent_wait, last_buy = [], [], [], 45
    for r in range(len(RUNS)):
        base, posts, queue = 10.0, 0, rebuild(cat, r)
        if r == 0: t, cash = 45, 250   # five parts crushed by hand
        while queue:
            _, room, item, g, post, price = queue[0]
            best = sorted(owned.values(), reverse=True)[3 if len(owned) > posts + 3 else 0:][:posts]   # three walk with you once you can spare them
            staff = UNMANNED + (FIRST_WORKER * best[0] + NEXT_WORKER * sum(best[1:]) if best else 0)
            running = base * staff * REP ** r if posts or r else 0
            phase = (t - FIRST_ROB) % (TRIP + HOME)
            away = trips and (CAR_TRIP[0] <= t < CAR_TRIP[1] or t >= FIRST_ROB and phase < TRIP)
            if trips and t == CAR_TRIP[1]: cash += CAR_CASH; hot = HOT_SECONDS
            if trips and t > FIRST_ROB and phase == TRIP and rnd.random() < luck: cash += max(RUNS[r][6], ROB_MINUTES * 60 * running); hot = HOT_SECONDS
            cash += running * (HOT if hot > 0 else 1) + (HAND * (.5 if posts else 1) if r == 0 and not away and t < 180 else 0)
            hot -= 1; t += 1
            if away: continue
            if cash >= price and t - last_buy >= act:
                cash -= price; base *= 1 + g; posts += post; queue.pop(0)
                if log is not None: log.append((t, r, room, item, price, running, t - last_buy))
                last_buy = t
                if item == "GO BIGGER": cash = 0
                continue
            roll = ROLL0 * ROLL_GROWTH ** rolls
            if t > 240 and running and roll <= 25 * running and cash >= roll:
                cash -= roll; rolls += 1
                rarity, count, _, q = rnd.choices(ODDS, [o[2] for o in ODDS])[0]
                k = f"{rarity}{rnd.randrange(count)}"; owned[k] = owned[k] + .1 if k in owned else q
        ends.append(t); got.append((rolls, len(owned)))
    return ends, got

def main():
    cat = catalogue()
    if "--table" in sys.argv:
        log = []; play(cat, log=log)
        print("| Time | Room | Buy | Price | Income before | Wait |\n|---|---|---|---|---|---|")
        for t, r, room, item, price, inc, w in log:
            if r == 0: print(f"| {int(t//60)}:{int(t%60):02d} | {room} | {item} | ${price:,} | ${inc:,.0f}/s | {int(w)} s |")
        return
    m = lambda s: f"{s/60:6.0f} min"
    avg = lambda **k: [sum(x) / 20 for x in zip(*[play(cat, seed=s, **k)[0] for s in range(20)])]
    kinds = {"steady (half city, half base)": {}, "stays home": dict(trips=False), "slow, loses half the trips": dict(act=10, luck=.5)}
    res = {k: avg(**v) for k, v in kinds.items()}
    for k, e in res.items(): print(f"{k:32}", "  ".join(m(x) for x in e))
    log = []; ends, got = play(cat, log=log)
    back = []
    for r, run in enumerate(RUNS):
        rows = [c for c in cat if c[0] == r]; rl = [x for x in log if x[1] == r]; old = len(rebuild(cat, r)) - len(rows)
        rebuilt = rl[old - 1][0] - ends[r - 1] if r else 0
        back.append(rebuilt / 60)
        print(f"{run[0]:15} new buys {len(rows)-1:3}  prices ${rows[0][5]:,} to ${rows[-2][5]:,}  go bigger ${rows[-1][5]:,}  income at end ${rl[-1][5]:,.0f}/s  rebuild {rebuilt/60:.0f} min  longest wait {max(x[6] for x in rl)/60:.1f} min  rolls {got[r][0]} crew {got[r][1]}")
    s, h, l = res["steady (half city, half base)"], res["stays home"], res["slow, loses half the trips"]
    first10 = sum(1 for x in log if x[0] <= 600)
    print("buys in the first 10 min:", first10)
    checks = {"first reset 30 to 45 min": 30 <= s[0]/60 <= 45, "full compound 9 to 11 h": 540 <= s[-1]/60 <= 660,
              "going out beats staying home": s[-1] < h[-1], "staying home still gets a first reset inside 75 min": h[0]/60 <= 75,
              "a slow player resets inside 60 min": l[0]/60 <= 60, "12 or more buys in 10 min": first10 >= 12,
              "old rooms are back inside 10 min, one trip included": all(b <= 10 for b in back)}
    for k, ok in checks.items(): print("ok  " if ok else "FAIL", k)
    sys.exit(not all(checks.values()))
main()
