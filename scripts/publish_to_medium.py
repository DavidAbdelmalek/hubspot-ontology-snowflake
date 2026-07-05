#!/usr/bin/env python3
"""
Push a Markdown file to Medium as a DRAFT via the (unsupported but working)
integration-token API.

Why a script, not an MCP: there is no vetted/maintained Medium MCP, and the token
can post as you. This keeps the secret + the code under your control.

LIMITATIONS (Medium API, not us):
- Creates a NEW draft each run. There is NO update/edit endpoint, so it cannot
  edit a live post in place. Re-running makes another draft.
- Markdown is limited: Mermaid does NOT render (export diagrams to images and add
  them in Medium's editor); code fences may render as plain text.

USAGE (token stays in your shell, never in the repo or chat):
  # PowerShell:
  $env:MEDIUM_TOKEN = "<your integration token>"
  python scripts/publish_to_medium.py MEDIUM_ARTICLE.md "My article title"

  # bash:
  MEDIUM_TOKEN="<token>" python scripts/publish_to_medium.py MEDIUM_ARTICLE.md "My article title"

Get the token: Medium -> Settings -> Security and apps -> Integration tokens.
"""
import os, sys, json, urllib.request

API = "https://api.medium.com/v1"

def req(url, token, data=None):
    body = json.dumps(data).encode() if data is not None else None
    r = urllib.request.Request(
        url, data=body,
        headers={"Authorization": f"Bearer {token}",
                 "Content-Type": "application/json",
                 "Accept": "application/json"},
        method="POST" if data is not None else "GET")
    with urllib.request.urlopen(r) as resp:
        return json.load(resp)

def main():
    token = os.environ.get("MEDIUM_TOKEN")
    if not token:
        sys.exit("Set MEDIUM_TOKEN env var first (do NOT hardcode it).")
    if len(sys.argv) < 3:
        sys.exit("Usage: publish_to_medium.py <markdown_file> <title> [tag1,tag2]")
    md_path, title = sys.argv[1], sys.argv[2]
    tags = sys.argv[3].split(",") if len(sys.argv) > 3 else ["snowflake", "data-engineering", "ontology"]

    with open(md_path, encoding="utf-8") as f:
        content = f.read()

    me = req(f"{API}/me", token)
    user_id = me["data"]["id"]
    print(f"Authenticated as @{me['data']['username']} (id {user_id})")

    out = req(f"{API}/users/{user_id}/posts", token, {
        "title": title,
        "contentFormat": "markdown",
        "content": content,
        "publishStatus": "draft",
        "tags": tags[:5],
    })
    print("Draft created:", out["data"]["url"])

if __name__ == "__main__":
    main()
