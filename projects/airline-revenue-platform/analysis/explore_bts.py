import pandas as pd
'''
t100_df = pd.read_csv("../data/raw/T_T100D_SEGMENT_US_CARRIER_ONLY_2025_allmonths.csv")
print(t100_df.shape)
print(t100_df.columns.tolist())
print(t100_df.head(3))
print(t100_df["CLASS"].value_counts())
print(t100_df["MONTH"].value_counts().sort_index())

keep = ["UNIQUE_CARRIER", "ORIGIN", "DEST", "ORIGIN_STATE_ABR", "DEST_STATE_ABR",
        "MONTH", "AIRCRAFT_TYPE", "DEPARTURES_PERFORMED", "SEATS", "PASSENGERS", "CLASS"]
small = t100_df[keep]

sched = small[
    (small["CLASS"] == "F")
    & (small["MONTH"].isin([4, 5, 6]))
    & (small["DEPARTURES_PERFORMED"] > 0)
    & (small["SEATS"] > 0)
]
print(len(small), len(sched))

df_il = sched[(sched["ORIGIN_STATE_ABR"] == "IL") | (sched["DEST_STATE_ABR"] == "IL")]
print(len(df_il))
print(df_il["ORIGIN"].value_counts().head(10))

agg = (
    df_il.groupby(["ORIGIN", "DEST"], as_index=False)
      .agg(departures=("DEPARTURES_PERFORMED", "sum"),
           seats=("SEATS", "sum"),
           passengers=("PASSENGERS", "sum"))
)
agg["seats_per_flight"] = agg["seats"] / agg["departures"]
agg["pax_per_flight"] = agg["passengers"] / agg["departures"]
agg["load_factor"] = agg["passengers"] / agg["seats"]

print(agg.sort_values("passengers", ascending=False).head(15))
print(agg[(agg["ORIGIN"] == "PIA") | (agg["DEST"] == "PIA")])
'''
#DB1B Market Analysis

db1b = pd.read_csv("../data/raw/T_DB1B_Market_IL_2025Q2.csv")
print(db1b.shape)
print(db1b.columns.tolist())
print(db1b.head(3))

print(db1b["BULK_FARE"].value_counts())
print(db1b["MARKET_COUPONS"].value_counts())
print(db1b["MARKET_FARE"].describe())

pia_ord = db1b[(db1b["ORIGIN"] == "PIA") & (db1b["DEST"] == "ORD")]
print(len(pia_ord))
print(pia_ord["MARKET_FARE"].describe())


clean = db1b[(db1b["BULK_FARE"] == 0)
             & (db1b["MARKET_COUPONS"] == 1)
             & (db1b["MARKET_FARE"] >= 25)]
print(len(db1b), len(clean))

route = clean[(clean["ORIGIN"] == "PIA") & (clean["DEST"] == "ORD")]
print(len(route), route["PASSENGERS"].sum())
print(route["MARKET_FARE"].quantile([0.13, 0.43, 0.72, 0.91]))

SEAT_SHARE = {"L": 0.27, "K": 0.33, "M": 0.23, "Y": 0.17}

prices = route["MARKET_FARE"].quantile([0.13, 0.43, 0.72, 0.91]).tolist()
bucket_price = dict(zip(["L", "K", "M", "Y"], prices))

weighted = sum(SEAT_SHARE[b] * bucket_price[b] for b in SEAT_SHARE)
real_avg = (route["MARKET_FARE"] * route["PASSENGERS"]).sum() / route["PASSENGERS"].sum()

print(bucket_price)
print(round(weighted, 2), round(real_avg, 2))
print(round(weighted / real_avg - 1, 3))