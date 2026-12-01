#!/usr/bin/env python3
"""List files on the network volume: s3ls.py [prefix]"""
import sys
from _s3 import client, bucket

prefix = sys.argv[1] if len(sys.argv) > 1 else ""
paginator = client().get_paginator("list_objects_v2")
for page in paginator.paginate(Bucket=bucket(), Prefix=prefix):
    for o in page.get("Contents", []):
        print(f"{o['Size']:>14}  {o['Key']}")
