"""Builds the JSON body that attaches a file to a Knowledge_Import__c record as a Salesforce File.

Usage: python content_version_body.py <file> <importId> <out.json>
"""
import base64
import json
import os
import sys

src, record_id, out = sys.argv[1], sys.argv[2], sys.argv[3]
with open(src, "rb") as f:
    data = base64.b64encode(f.read()).decode("ascii")
name = os.path.basename(src)
with open(out, "w") as f:
    json.dump({
        "Title": os.path.splitext(name)[0],
        "PathOnClient": name,
        "VersionData": data,
        "FirstPublishLocationId": record_id,
    }, f)
print(out)
