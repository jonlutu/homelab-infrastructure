"""Shared S3 client setup for the Runpod network-volume S3 API (needs boto3: pip install boto3)."""
import os, sys


def client():
    try:
        import boto3
    except ImportError:
        sys.exit("pip install boto3")
    dc = os.environ.get("RUNPOD_DC") or sys.exit("set RUNPOD_DC (e.g. US-XX-1)")
    return boto3.client(
        "s3",
        endpoint_url=f"https://s3api-{dc.lower()}.runpod.io",
        region_name=dc.lower(),
        aws_access_key_id=os.environ.get("RUNPOD_S3_ACCESS_KEY") or sys.exit("set RUNPOD_S3_ACCESS_KEY"),
        aws_secret_access_key=os.environ.get("RUNPOD_S3_SECRET_KEY") or sys.exit("set RUNPOD_S3_SECRET_KEY"),
    )


def bucket():
    return os.environ.get("RUNPOD_VOLUME_ID") or sys.exit("set RUNPOD_VOLUME_ID")
