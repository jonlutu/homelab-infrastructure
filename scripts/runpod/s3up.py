#!/usr/bin/env python3
"""Upload one file to the network volume: s3up.py LOCAL_FILE KEY   (KEY e.g. models/loras/x.safetensors)"""
import os, sys
from _s3 import client, bucket

if len(sys.argv) != 3:
    sys.exit(__doc__)
local, key = sys.argv[1:]
size = os.path.getsize(local)
client().upload_file(local, bucket(), key)
head = client().head_object(Bucket=bucket(), Key=key)
status = "OK" if head["ContentLength"] == size else "SIZE MISMATCH"
print(f"{status} {key} {head['ContentLength']} bytes")
sys.exit(0 if status == "OK" else 1)
