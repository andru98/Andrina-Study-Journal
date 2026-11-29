import numpy as np
import pandas as pd

SEED = 42
TOTAL_DEMAND = 140
print(SEED, TOTAL_DEMAND)
SEGMENT_SPLIT = {"leisure": 0.60, "business": 0.40}
print(SEGMENT_SPLIT["leisure"])
print(sum(SEGMENT_SPLIT.values()))
WINDOWS = [
    {"first": 90, "last": 60, "leisure": 0.50, "business": 0.05},
    {"first": 59, "last": 21, "leisure": 0.35, "business": 0.15},
    {"first": 20, "last": 8, "leisure": 0.10, "business": 0.35},
    {"first": 7, "last": 0, "leisure": 0.05, "business": 0.45},
]

print([w["first"] - w["last"] + 1 for w in WINDOWS])

for segment in SEGMENT_SPLIT:
    total = sum(w[segment] for w in WINDOWS)
    print(segment, total)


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
print(pd.DataFrame(rates))
print(round(sum(r["customers"] for r in rates), 6))