import numpy as np
import pandas as pd

SEED = 42
TOTAL_DEMAND = 45   # calibrated: avg sold ~45 vs T-100 passengers per flight (PIA-ORD, Q2 2025)

SEGMENT_SPLIT = {"leisure": 0.55, "business": 0.45}   # chosen by matching DB1B avg fare (55/45 gives $184.71 vs $182.70)

WINDOWS = [
    {"first": 90, "last": 60, "leisure": 0.50, "business": 0.05},
    {"first": 59, "last": 21, "leisure": 0.35, "business": 0.15},
    {"first": 20, "last": 8, "leisure": 0.10, "business": 0.35},
    {"first": 7, "last": 0, "leisure": 0.05, "business": 0.45},
]
BUCKETS = ["L", "K", "M", "Y"]
PRICE = {"L": 106, "K": 148, "M": 247, "Y": 300}
ACCEPTS = {
    "leisure": ["L", "K", "M"],
    "business": ["M", "Y"],
}
TOTAL_SEATS = 59
SEAT_SHARE = {"L": 0.27, "K": 0.33, "M": 0.23, "Y": 0.17}

#Chunk B for daily rates
def daily_rates(total_demand, split, windows):
    rows = []
    for segment, seg_share in split.items():
        seg_demand = total_demand * seg_share
        for w in windows:
            days = w["first"] - w["last"] + 1
            customers = seg_demand * w[segment]
            rows.append({
                "first": w["first"], "last": w["last"],
                "segment": segment, "days": days,
                "customers": customers, "rate": customers / days,
            })
    return rows

rates = daily_rates(TOTAL_DEMAND, SEGMENT_SPLIT, WINDOWS)

#Chunk c -> drawing arrivals
def draw_arrivals(rates, rng):
    parts = []
    for r in rates:
        day_numbers = np.arange(r["first"], r["last"] - 1, -1)
        counts = rng.poisson(r["rate"], size=r["days"])
        parts.append(pd.DataFrame({
            "day_out": day_numbers,
            "segment": r["segment"],
            "customers": counts,
        }))
    arrivals = pd.concat(parts, ignore_index=True)
    arrivals = arrivals.sort_values(["day_out", "segment"], ascending=[False, True])
    return arrivals.reset_index(drop=True)


# sell to one customer
def sell_one(segment, seats_left):
    for bucket in BUCKETS:
        if bucket in ACCEPTS[segment] and seats_left[bucket] > 0:
            seats_left[bucket] -= 1
            return bucket
    return None

#Sell the whole flight
def sell_flight(arrivals):
    seats_left = {b: round(TOTAL_SEATS * SEAT_SHARE[b]) for b in BUCKETS}
    sold = 0
    spilled = 0
    revenue = 0
    for row in arrivals.itertuples():
        for _ in range(row.customers):
            bucket = sell_one(row.segment, seats_left)
            if bucket is None:
                spilled += 1
            else:
                sold += 1
                revenue += PRICE[bucket]
    return sold, spilled, revenue

def simulate_flights(n_flights, total_demand, split, windows, rng):
    rates = daily_rates(total_demand, split, windows)
    results = []
    for i in range(n_flights):
        arrivals = draw_arrivals(rates, rng)
        sold, spilled, revenue = sell_flight(arrivals)
        results.append({"flight": i, "sold": sold,
                        "spilled": spilled, "revenue": revenue})
    return pd.DataFrame(results)


if __name__ == "__main__":
        '''
        demand = 46
        rng = np.random.default_rng(SEED)
        results = simulate_flights(100, demand, SEGMENT_SPLIT, WINDOWS, rng)
        print(demand,
              round(results["sold"].mean(), 1),
              round(results["spilled"].mean(), 1),
              round(results["revenue"].sum() / results["sold"].sum(), 2))
        '''
        TARGET_FARE = 182.70
        SPLITS = {"leisure": 0.55, "business": 0.45}
        rng = np.random.default_rng(SEED)
        results = simulate_flights(100, TOTAL_DEMAND, SPLITS, WINDOWS, rng)
        sold = results["sold"].mean()
        spilled = results["spilled"].mean()
        fare = results["revenue"].sum() / results["sold"].sum()
        print( round(sold, 1),
               round(spilled, 1),
               round(fare, 2),
               round(fare - TARGET_FARE, 2))
