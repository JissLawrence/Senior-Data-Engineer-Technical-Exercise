"""
CMIP6 Consecutive Dry Days (CDD) Time-Series Extraction
--------------------------------------------------------
Source: World Bank Climate Change Knowledge Portal (CCKP)
S3 Bucket: s3://wbg-cckp  (public, no credentials required)

This script accesses the CMIP6 dataset from the CCKP S3 bucket,
locates consecutive dry day (CDD) time-series files, and loads
them into an xarray Dataset ready for analysis.

Data path structure:
  s3://wbg-cckp/cmip6-x0.25/<variable>/<model-scenario>/<filename>.nc

CDD variable:  cdd  (max consecutive days with precipitation < 1 mm)
"""

import boto3
from botocore import UNSIGNED
from botocore.config import Config
import xarray as xr
import pandas as pd
import s3fs
import numpy as np
import matplotlib.pyplot as plt


# ─────────────────────────────────────────────────────────────────────────────
# Configuration
# ─────────────────────────────────────────────────────────────────────────────

BUCKET        = "wbg-cckp"
COLLECTION    = "cmip6-x0.25"
VARIABLE      = "cdd"           # Consecutive Dry Days indicator
SCENARIO      = "ssp245"        # Mid-range emissions scenario (change as needed)
MODEL         = "ensemble-all"  # Use ensemble mean; swap for individual model name
PRODUCT_TYPE  = "timeseries"    # We want the time-series product


# ─────────────────────────────────────────────────────────────────────────────
# Step 1 – Connect to the public S3 bucket (no credentials required)
# ─────────────────────────────────────────────────────────────────────────────

print("Connecting to s3://wbg-cckp  (anonymous, public bucket)...")

fs = s3fs.S3FileSystem(anon=True)

prefix = f"{BUCKET}/{COLLECTION}/{VARIABLE}/"
print(f"\nListing available model/scenario sub-directories under:\n  s3://{prefix}\n")

try:
    directories = fs.ls(prefix)
    for d in directories:
        print(" ", d)
except Exception as e:
    print(f"Error listing bucket: {e}")
    raise


# ─────────────────────────────────────────────────────────────────────────────
# Step 2 – Find time-series files for the chosen scenario
# ─────────────────────────────────────────────────────────────────────────────

target_prefix = f"{BUCKET}/{COLLECTION}/{VARIABLE}/{MODEL}-{SCENARIO}/"

print(f"\nSearching for timeseries files in:\n  s3://{target_prefix}\n")

try:
    all_files = fs.glob(f"{target_prefix}*timeseries*.nc")
except Exception:
    # Fallback: list all .nc files in the folder
    all_files = [f for f in fs.ls(target_prefix) if f.endswith(".nc")]

if not all_files:
    # Broader fallback: search any model folder containing the scenario name
    print(f"No files found for model '{MODEL}'. Searching all {SCENARIO} folders...")
    all_files = fs.glob(
        f"{BUCKET}/{COLLECTION}/{VARIABLE}/*{SCENARIO}*/*timeseries*.nc"
    )

print(f"Found {len(all_files)} file(s):")
for f in all_files:
    print(" ", f)


# ─────────────────────────────────────────────────────────────────────────────
# Step 3 – Load the CDD time-series NetCDF files into xarray
# ─────────────────────────────────────────────────────────────────────────────

if not all_files:
    raise FileNotFoundError(
        "No CDD time-series NetCDF files found. "
        "Please check the bucket structure with:\n"
        "  aws s3 ls --no-sign-request s3://wbg-cckp/cmip6-x0.25/cdd/"
    )

print("\nLoading dataset(s) into xarray...")

# Open as a single merged dataset (lazy loading via Dask if multiple files)
open_paths = [fs.open(f) for f in all_files]

if len(open_paths) == 1:
    ds = xr.open_dataset(open_paths[0], engine="scipy")
else:
    ds = xr.open_mfdataset(
        open_paths,
        combine="by_coords",
        engine="scipy",
        parallel=True,
    )

print("\n── Dataset loaded successfully ──────────────────────────────────────")
print(ds)
print("\nVariables:", list(ds.data_vars))
print("Dimensions:", dict(ds.dims))
print("Time range:", str(ds.time.values[0])[:10], "→", str(ds.time.values[-1])[:10])


# ─────────────────────────────────────────────────────────────────────────────
# Step 4 – Basic inspection and summary statistics
# ─────────────────────────────────────────────────────────────────────────────

# Identify the CDD variable name in the file (commonly 'cdd' or 'CDD')
cdd_var = next(
    (v for v in ds.data_vars if "cdd" in v.lower()),
    list(ds.data_vars)[0],  # fallback to first variable
)

print(f"\nUsing variable: '{cdd_var}'")
print(f"Units: {ds[cdd_var].attrs.get('units', 'not specified')}")
print(f"Long name: {ds[cdd_var].attrs.get('long_name', 'not specified')}")

# Global mean time-series
cdd_global_mean = ds[cdd_var].mean(dim=["lat", "lon"])
df = cdd_global_mean.to_dataframe(name="CDD_global_mean")

print("\nFirst 10 rows of global-mean CDD time-series:")
print(df.head(10).to_string())

print("\nSummary statistics (global mean CDD):")
print(df.describe().to_string())


# ─────────────────────────────────────────────────────────────────────────────
# Step 5 – Export to CSV for the data scientist
# ─────────────────────────────────────────────────────────────────────────────

output_csv = "cdd_timeseries_global_mean.csv"
df.to_csv(output_csv)
print(f"\nGlobal-mean CDD time-series exported to: {output_csv}")


# ─────────────────────────────────────────────────────────────────────────────
# Step 6 – Quick plot
# ─────────────────────────────────────────────────────────────────────────────

fig, ax = plt.subplots(figsize=(12, 5))
df["CDD_global_mean"].plot(ax=ax, linewidth=1.2, color="darkorange")
ax.set_title(
    f"CMIP6 Consecutive Dry Days – Global Mean\n"
    f"Scenario: {SCENARIO.upper()}  |  Model: {MODEL}",
    fontsize=13,
)
ax.set_xlabel("Year")
ax.set_ylabel("CDD (days)")
ax.grid(alpha=0.3)
plt.tight_layout()
plot_file = "cdd_timeseries_plot.png"
plt.savefig(plot_file, dpi=150)
print(f"Plot saved to: {plot_file}")
plt.show()

print("\n✓ Script complete. Dataset is ready for further analysis.")
print("  Access the xarray Dataset via the variable: ds")
print(f"  Access the CDD DataArray via: ds['{cdd_var}']")
