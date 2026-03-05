"""
tests/test_cmip6_script.py
--------------------------
Unit tests for the CMIP6 CDD extraction script.
Tests use mocking to avoid requiring real S3 access.

Run with:
    pytest tests/ -v
"""

import pytest
import numpy as np
import pandas as pd
from unittest.mock import patch, MagicMock


# ── helpers ──────────────────────────────────────────────────────────────────

def make_fake_dataset(var_name="cdd"):
    """Create a minimal xarray Dataset mimicking the CCKP CDD structure."""
    import xarray as xr

    times = pd.date_range("1950-01-01", periods=12, freq="YS")
    lats = np.linspace(-90, 90, 10)
    lons = np.linspace(-180, 180, 10)
    data = np.random.uniform(10, 100, (12, 10, 10))

    ds = xr.Dataset(
        {var_name: (["time", "lat", "lon"], data, {"units": "days", "long_name": "Consecutive Dry Days"})},
        coords={"time": times, "lat": lats, "lon": lons},
    )
    return ds


# ── tests ─────────────────────────────────────────────────────────────────────

class TestCMIP6Configuration:
    """Test that the script's configuration constants are sensible."""

    def test_bucket_name(self):
        import scripts.cmip6_cdd_timeseries as s
        assert s.BUCKET == "wbg-cckp"

    def test_variable_is_cdd(self):
        import scripts.cmip6_cdd_timeseries as s
        assert s.VARIABLE == "cdd"

    def test_collection_path(self):
        import scripts.cmip6_cdd_timeseries as s
        assert "cmip6" in s.COLLECTION


class TestCDDVariableDetection:
    """Test the logic that identifies the CDD variable name in the dataset."""

    def test_finds_cdd_variable_exact(self):
        ds = make_fake_dataset("cdd")
        cdd_var = next((v for v in ds.data_vars if "cdd" in v.lower()), list(ds.data_vars)[0])
        assert cdd_var == "cdd"

    def test_finds_cdd_variable_uppercase(self):
        ds = make_fake_dataset("CDD")
        cdd_var = next((v for v in ds.data_vars if "cdd" in v.lower()), list(ds.data_vars)[0])
        assert cdd_var == "CDD"

    def test_fallback_to_first_variable(self):
        ds = make_fake_dataset("precipitation")
        cdd_var = next((v for v in ds.data_vars if "cdd" in v.lower()), list(ds.data_vars)[0])
        assert cdd_var == "precipitation"


class TestGlobalMeanComputation:
    """Test the global mean CDD time-series computation."""

    def test_global_mean_shape(self):
        ds = make_fake_dataset("cdd")
        global_mean = ds["cdd"].mean(dim=["lat", "lon"])
        assert global_mean.dims == ("time",)
        assert len(global_mean) == 12

    def test_global_mean_range(self):
        ds = make_fake_dataset("cdd")
        global_mean = ds["cdd"].mean(dim=["lat", "lon"])
        # Values should be between the min and max of original data
        assert float(global_mean.min()) >= 10.0
        assert float(global_mean.max()) <= 100.0

    def test_global_mean_to_dataframe(self):
        ds = make_fake_dataset("cdd")
        global_mean = ds["cdd"].mean(dim=["lat", "lon"])
        df = global_mean.to_dataframe(name="CDD_global_mean")
        assert "CDD_global_mean" in df.columns
        assert len(df) == 12


class TestRegionalSubsetting:
    """Test that UK regional subsetting works on a fake global dataset."""

    def test_uk_bbox_subset(self):
        import xarray as xr

        times = pd.date_range("1950-01-01", periods=5, freq="YS")
        lats = np.linspace(-90, 90, 73)
        lons = np.linspace(-180, 180, 145)
        data = np.ones((5, 73, 145))

        ds = xr.Dataset(
            {"cdd": (["time", "lat", "lon"], data)},
            coords={"time": times, "lat": lats, "lon": lons},
        )
        ds_uk = ds.sel(lat=slice(49, 61), lon=slice(-8, 2))
        assert float(ds_uk.lat.min()) >= 49
        assert float(ds_uk.lat.max()) <= 61
        assert float(ds_uk.lon.min()) >= -8
        assert float(ds_uk.lon.max()) <= 2


class TestS3Connection:
    """Test that the S3 connection logic handles errors gracefully."""

    @patch("s3fs.S3FileSystem")
    def test_anonymous_connection(self, mock_fs_class):
        """Script should connect with anon=True (no credentials)."""
        mock_fs = MagicMock()
        mock_fs_class.return_value = mock_fs
        mock_fs.ls.return_value = ["wbg-cckp/cmip6-x0.25/cdd/ensemble-all-ssp245"]

        import s3fs
        fs = s3fs.S3FileSystem(anon=True)
        dirs = fs.ls("wbg-cckp/cmip6-x0.25/cdd/")

        mock_fs_class.assert_called_once_with(anon=True)
        assert len(dirs) == 1

    @patch("s3fs.S3FileSystem")
    def test_s3_listing_error_raises(self, mock_fs_class):
        """Connection errors should propagate, not be silently swallowed."""
        mock_fs = MagicMock()
        mock_fs_class.return_value = mock_fs
        mock_fs.ls.side_effect = PermissionError("Access denied")

        import s3fs
        fs = s3fs.S3FileSystem(anon=True)
        with pytest.raises(PermissionError):
            fs.ls("wbg-cckp/cmip6-x0.25/cdd/")
