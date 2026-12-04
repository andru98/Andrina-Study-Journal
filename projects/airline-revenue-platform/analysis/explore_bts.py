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