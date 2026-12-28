import os
from pathlib import Path
import boto3

ARTIFACTS_DIR = Path(os.getenv("ARTIFACTS_DIR", "export"))
MODEL_S3_BUCKET = os.getenv("MODEL_S3_BUCKET")
MODEL_S3_PREFIX = os.getenv("MODEL_S3_PREFIX", "").strip("/")
REQUIRED_FILES = ("model.pkl", "feature_schema.json")

def fetch_from_s3() -> None:
    """Download models from S3 and check local files"""
    # try to create the file if it doesn't exist
    ARTIFACTS_DIR.mkdir(parents=True, exist_ok=True)

    # If a configuration exists for S3
    if MODEL_S3_BUCKET:
        s3 = boto3.client("s3")
        for filename in REQUIRED_FILES:
            s3_key = f"{MODEL_S3_PREFIX}/{filename}" if MODEL_S3_PREFIX else filename
            # '/' is override to concatenate files in the pathlib library
            destination = ARTIFACTS_DIR / filename
            print(f"Downloading s3://{MODEL_S3_BUCKET}/{s3_key} -> {destination}")
            s3.download_file(MODEL_S3_BUCKET, s3_key, str(destination))
        return

    # Check if some of the downloaded files are missing
    missing = [f for f in REQUIRED_FILES if not (ARTIFACTS_DIR / f).exists()]
    if missing:
        raise FileNotFoundError(
            f"Missing artifacats in {ARTIFACTS_DIR}: {missing}"
        )

if __name__ == "__main__":
    fetch_from_s3()






