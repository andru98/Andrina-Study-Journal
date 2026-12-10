"""Calibration: find the demand and split that match the real PIA-ORD numbers."""
import numpy as np
from generator import simulate_flights, WINDOWS, SEED, TOTAL_DEMAND

# Real targets from BTS (PIA -> ORD, Q2 2025)
TARGET_SOLD = 45        # passengers per flight (T-100)
TARGET_FARE = 182.70    # average fare (DB1B)
N_FLIGHTS = 100

DEMANDS = [40, 45, 50, 55, 60]
SPLITS = {
    "40/60": {"leisure": 0.40, "business": 0.60},
    "50/50": {"leisure": 0.50, "business": 0.50},
    "55/45": {"leisure": 0.55, "business": 0.45},
    "60/40": {"leisure": 0.60, "business": 0.40},
    "70/30": {"leisure": 0.70, "business": 0.30},
}


def run_trial(total_demand, split):
    """Simulate N_FLIGHTS with a fresh rng and return (sold, spilled, fare)."""
    rng = np.random.default_rng(SEED)
    results = simulate_flights(N_FLIGHTS, total_demand, split, WINDOWS, rng)
    sold = results["sold"].mean()
    spilled = results["spilled"].mean()
    fare = results["revenue"].sum() / results["sold"].sum()
    return sold, spilled, fare


def demand_sweep(split):
    """Knob 1: vary demand, compare sold to the real passengers per flight."""
    print("Demand sweep, target sold =", TARGET_SOLD)
    for demand in DEMANDS:
        sold, spilled, fare = run_trial(demand, split)
        print(demand, round(sold, 1), round(spilled, 1), round(fare, 2))


def split_test(total_demand):
    """Knob 2: vary the split, compare the fare to the real average fare."""
    print("Split test, target fare =", TARGET_FARE)
    for name, split in SPLITS.items():
        sold, spilled, fare = run_trial(total_demand, split)
        print(name, round(sold, 1), round(spilled, 1),
              round(fare, 2), round(fare - TARGET_FARE, 2))


if __name__ == "__main__":
    demand_sweep(SPLITS["60/40"])
    split_test(TOTAL_DEMAND)