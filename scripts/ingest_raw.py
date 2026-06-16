import requests
import duckdb
import pandas as pd
from pathlib import Path

DB_PATH = Path(__file__).parent.parent / "dbt_usaspending" / "dev.duckdb"
BASE_URL = "https://api.usaspending.gov/api/v2"

COLUMN_MAP = {
    "Award ID": "award_number",
    "Recipient Name": "recipient_name",
    "Start Date": "start_date",
    "End Date": "end_date",
    "Award Amount": "award_amount",
    "Awarding Agency": "awarding_agency_name",
    "Awarding Sub Agency": "awarding_sub_agency_name",
    "Award Type": "award_type",
    "generated_internal_id": "award_id",
}

def fetch_awards(pages=5):
    url = f"{BASE_URL}/search/spending_by_award/"
    payload = {
        "filters": {
            "time_period": [{"start_date": "2023-10-01", "end_date": "2024-09-30"}],
            "award_type_codes": ["A", "B", "C", "D"],
        },
        "fields": list(COLUMN_MAP.keys()),
        "sort": "Award Amount",
        "order": "desc",
        "limit": 100,
        "page": 1,
    }
    results = []
    for page in range(1, pages + 1):
        payload["page"] = page
        resp = requests.post(url, json=payload, timeout=30)
        resp.raise_for_status()
        batch = resp.json().get("results", [])
        if not batch:
            break
        results.extend(batch)
        print(f"Page {page}: {len(batch)} records")
    return results

def load_to_duckdb(records):
    df = pd.DataFrame(records).rename(columns=COLUMN_MAP)
    df["start_date"] = pd.to_datetime(df["start_date"], errors="coerce")
    df["end_date"] = pd.to_datetime(df["end_date"], errors="coerce")
    df["award_amount"] = pd.to_numeric(df["award_amount"], errors="coerce")
    con = duckdb.connect(str(DB_PATH))
    con.execute("CREATE OR REPLACE TABLE raw_awards AS SELECT * FROM df")
    count = con.execute("SELECT COUNT(*) FROM raw_awards").fetchone()[0]
    print(f"Loaded {count} rows into raw_awards")
    con.close()

if __name__ == "__main__":
    print("Fetching awards from USAspending.gov...")
    records = fetch_awards(pages=5)
    print(f"Total fetched: {len(records)}")
    load_to_duckdb(records)
