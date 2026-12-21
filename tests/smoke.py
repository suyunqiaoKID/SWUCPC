"""Check the public contract, including the revision baked into the page."""
import json
import sys
from urllib.error import HTTPError
from urllib.request import ProxyHandler, build_opener

url, sha = sys.argv[1:]
local = build_opener(ProxyHandler({}))
with local.open(url + "/healthz", timeout=5) as response:
    if response.getcode() != 200 or response.headers.get_content_type() != "application/json":
        raise SystemExit("Expected HTTP 200 JSON from /healthz")
    body = json.load(response)
    if body != {"project": "SWUCPC", "status": "ok", "revision": sha}:
        raise SystemExit(f"Unexpected health response: {body}")
with local.open(url + "/", timeout=5) as response:
    page = response.read().decode()
    if sha not in page or "SWUCPC" not in page:
        raise SystemExit("Homepage revision mismatch")
try:
    local.open(url + "/not-found", timeout=5)
except HTTPError as exc:
    if exc.code != 404:
        raise
else:
    raise SystemExit("Expected HTTP 404")
print("PASS /healthz, / and 404", sha)
