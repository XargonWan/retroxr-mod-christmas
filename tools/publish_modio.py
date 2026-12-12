#!/usr/bin/env python3
# Updated the mod.io display name for Christmas Decorations on 2026-12-12. See CREDITS.json.
"""Put the packed mod on mod.io as a new file of the mod, with the release's version and notes.

  publish_modio.py --zip dist/xargon.christmas-0.18.0.zip --version 0.18.0 --notes RELEASE.md --repo OWNER/NAME
                   [--readme README.md] [--thumbnail res/thumbnail.png] [--dry-run]

Environment:
  MODIO_PAT      the OAuth2 access token (Read + Write) of an account that manages the mod. Required.
  MODIO_MOD_SLUG   the mod's name_id, the last part of mod.io/g/retroxr/m/<name_id>. Default: the repository's name.
                   Only letters, digits and '-' are valid; anything else is turned into '-'.

The rules this follows (they are the same for every RetroXR mod):

  - The game is RetroXR, https://mod.io/g/retroxr/ (name_id "retroxr"), set statically; its numeric id is looked up.
  - The mod exists: a modfile is added with the version and the changelog (the release notes, so mod.io and GitHub
    say the same thing). Nothing else about the mod is touched; above all not `visible`, so a public mod stays public
    and a private one stays private.
  - The mod does not exist: it is created PRIVATE (visible=0), named from mod.json, with the README as its
    description and res/thumbnail.png as its logo, then the file is added. These are placeholders for the author to
    fill in, which is why it is private. Only on creation; an existing mod's page is never rewritten.
  - The mod already has a file with that version (a retry): nothing is added.
  - A failure never fails the workflow: it is printed as a warning and written to the run's summary, and the exit
    status is 0. A failed logo is a warning too, and the mod is still created.

Which domain: reads of the game use api.mod.io. Anything done with an access token belongs to a user, and mod.io serves
that on the user's own domain, u-<user id>.modapi.io (the Users API), not the game's g-<game id>.modapi.io (the Games
API, meant for an API key). The game domain let a token read and refused it as "does not grant access to this
resource" when it tried to create a mod, so writes try the user's domain first and the game's second.

Only the standard library, so the workflow needs no install step.
"""

from __future__ import annotations

import argparse
import json
import mimetypes
import os
import re
import sys
import uuid
import urllib.error
import urllib.parse
import urllib.request
from pathlib import Path

API = "https://api.mod.io/v1"  # only to look the game up; see game_api()
GAME_NAME_ID = "retroxr"
# mod.io sits behind Cloudflare, which refuses Python's default "Python-urllib/x.y" with error 1010 (a 403 before the
# request reaches the API). Any plain client name gets through.
USER_AGENT = "retroxr-mod-publisher/1.0"
SUMMARY_MAX = 250  # mod.io's limit on the one-line summary


class ModioError(Exception):
    pass


def multipart(fields: dict[str, str], files: dict[str, Path]) -> tuple[bytes, str]:
    """A multipart/form-data body and its content type."""
    boundary = uuid.uuid4().hex
    out = bytearray()
    for key, value in fields.items():
        out += f'--{boundary}\r\nContent-Disposition: form-data; name="{key}"\r\n\r\n{value}\r\n'.encode()
    for key, path in files.items():
        mime = mimetypes.guess_type(path.name)[0] or "application/octet-stream"
        out += (f'--{boundary}\r\nContent-Disposition: form-data; name="{key}"; filename="{path.name}"\r\n'
                f"Content-Type: {mime}\r\n\r\n").encode()
        out += path.read_bytes() + b"\r\n"
    out += f"--{boundary}--\r\n".encode()
    return bytes(out), f"multipart/form-data; boundary={boundary}"


def game_api(game_id: int) -> str:
    """mod.io refuses writes on api.mod.io ("Using api.mod.io is deprecated", HTTP 404) and wants the game's own
    domain, g-<game id>.modapi.io. The game's id is only known after the first lookup, so that one uses API."""
    return f"https://g-{game_id}.modapi.io/v1"


def slugify(text: str) -> str:
    """mod.io's name_id: letters, digits and '-' only. A repository or variable called christmas_decorations is
    refused with HTTP 422 on every lookup, which then reads as "no such mod"."""
    return re.sub(r"[^a-z0-9]+", "-", text.lower()).strip("-")


def user_api(user_id: int) -> str:
    return f"https://u-{user_id}.modapi.io/v1"


def find_user(token: str, game_id: int) -> int | None:
    """The account the token belongs to, or None when mod.io will not say."""
    for base in (API, game_api(game_id)):
        try:
            return int(request("GET", "/me", token, base=base)["id"])
        except (ModioError, KeyError, TypeError, ValueError):
            continue
    return None


def write(method: str, path: str, token: str, bases: list[str], **kw) -> dict:
    """A write, tried on each domain in turn while mod.io answers 403 (see the module docs)."""
    refused = []
    for base in bases:
        try:
            return request(method, path, token, base=base, **kw)
        except ModioError as e:
            if "HTTP 403" not in str(e):
                raise
            refused.append(str(e))
    tried = ", ".join(b.split("//")[1].split("/")[0] for b in bases)
    raise ModioError(f"{refused[0]} (refused on every domain tried: {tried})")


def request(method: str, path: str, token: str, query: dict | None = None,
            fields: dict[str, str] | None = None, files: dict[str, Path] | None = None, base: str = API) -> dict:
    """One call to the API; returns the parsed JSON, raises ModioError with mod.io's own message."""
    url = base + path + ("?" + urllib.parse.urlencode(query) if query else "")
    headers = {"Authorization": f"Bearer {token}", "Accept": "application/json", "User-Agent": USER_AGENT}
    data = None
    if fields is not None or files:
        data, headers["Content-Type"] = multipart(fields or {}, files or {})
    req = urllib.request.Request(url, data=data, headers=headers, method=method)
    try:
        with urllib.request.urlopen(req, timeout=300) as resp:
            return json.loads(resp.read() or b"{}")
    except urllib.error.HTTPError as e:
        body = e.read().decode("utf-8", "replace")
        try:
            err = json.loads(body).get("error", {})
            body = f"{err.get('message', body)} {err.get('errors', '')}".strip()
        except ValueError:
            pass
        raise ModioError(f"{method} {path} -> HTTP {e.code}: {body[:600]}") from None
    except urllib.error.URLError as e:
        raise ModioError(f"{method} {path} -> {e.reason}") from None


def find_game(token: str) -> int:
    found = request("GET", "/games", token, {"name_id": GAME_NAME_ID}).get("data", [])
    if not found:
        raise ModioError(f"no game with name_id {GAME_NAME_ID!r} (is the token's account allowed to see it?)")
    return int(found[0]["id"])


def find_mod(token: str, game_id: int, name_id: str, bases: list[str], warnings: list[str]) -> dict | None:
    """The mod, or None. A private mod is not in the public listing, so the account's own mods are looked at too.
    A lookup mod.io refuses is not "no such mod": it is a warning, so a failed create can be read against it."""
    for path, query in ((f"/games/{game_id}/mods", {"name_id": name_id}),
                        ("/me/mods", {"game_id": game_id, "name_id": name_id})):
        refused = []
        for base in bases:
            try:
                found = request("GET", path, token, query, base=base).get("data", [])
            except ModioError as e:
                refused.append(str(e))
                continue
            if found:
                return found[0]
            refused.clear()
            break
        if refused:
            warnings.append(f"could not look the mod up ({path}): {refused[0]}")
    return None


def create_mod(token: str, game_id: int, bases: list[str], name: str, name_id: str, summary: str, description: str,
               thumbnail: Path | None, warnings: list[str]) -> dict:
    """A private mod with placeholders. The logo is tried with the mod and, if mod.io refuses it, the mod is made
    without it (mod.io wants a logo, so that is a warning and the author adds one by hand)."""
    fields = {"name": name, "name_id": name_id, "summary": summary[:SUMMARY_MAX],
              "description": description, "visible": "0"}
    if thumbnail and thumbnail.is_file():
        try:
            return write("POST", f"/games/{game_id}/mods", token, bases, fields=fields, files={"logo": thumbnail})
        except ModioError as e:
            warnings.append(f"the logo was refused, creating the mod without it: {e}")
    return write("POST", f"/games/{game_id}/mods", token, bases, fields=fields)


def publish(args: argparse.Namespace, token: str, warnings: list[str]) -> str:
    name = args.repo.split("/")[-1]
    name_id = slugify(os.environ.get("MODIO_MOD_SLUG") or name)
    notes = args.notes.read_text(encoding="utf-8") if args.notes and args.notes.exists() else ""
    if args.dry_run:
        return f"dry run: would add {args.zip.name} (version {args.version}) to mod {name_id!r} of game {GAME_NAME_ID!r}"

    game_id = find_game(token)
    user_id = find_user(token, game_id)
    bases = ([user_api(user_id)] if user_id else []) + [game_api(game_id)]
    mod = find_mod(token, game_id, name_id, bases, warnings)
    created = mod is None
    if created:
        readme = args.readme.read_text(encoding="utf-8") if args.readme and args.readme.exists() else name
        manifest = json.loads(Path("mod.json").read_text(encoding="utf-8")) if Path("mod.json").exists() else {}
        mod = create_mod(token, game_id, bases, manifest.get("name") or name, name_id, manifest.get("description", name), readme,
                         args.thumbnail, warnings)
    mod_id = int(mod["id"])
    if not created:
        # A re-run (the workflow started by hand to retry after a missing token, say) must not add the same version twice.
        have = request("GET", f"/games/{game_id}/mods/{mod_id}/files", token, base=game_api(game_id)).get("data", [])
        if any(f.get("version") == args.version for f in have):
            return f"version {args.version} is already on {mod.get('profile_url') or f'mod {mod_id}'}: nothing added"
    write("POST", f"/games/{game_id}/mods/{mod_id}/files", token, bases,
          fields={"version": args.version, "changelog": notes, "active": "1"}, files={"filedata": args.zip})
    where = mod.get("profile_url") or f"mod {mod_id}"
    visibility = "" if created else f" (visibility left as it was)"
    return f"{'created PRIVATE mod and ' if created else ''}added {args.zip.name} as version {args.version} to {where}{visibility}"


def report(lines: list[str]) -> None:
    summary = os.environ.get("GITHUB_STEP_SUMMARY")
    if summary:
        with open(summary, "a", encoding="utf-8") as f:
            f.write("### mod.io\n\n" + "\n".join(f"- {line}" for line in lines) + "\n")


def main() -> int:
    ap = argparse.ArgumentParser(description=__doc__, formatter_class=argparse.RawDescriptionHelpFormatter)
    ap.add_argument("--zip", type=Path, required=True)
    ap.add_argument("--version", required=True)
    ap.add_argument("--notes", type=Path, help="the release notes, used as the changelog")
    ap.add_argument("--repo", required=True, help="OWNER/NAME; NAME is the default name_id")
    ap.add_argument("--readme", type=Path, help="description of a mod created now (never of an existing one)")
    ap.add_argument("--thumbnail", type=Path, help="logo of a mod created now")
    ap.add_argument("--dry-run", action="store_true")
    args = ap.parse_args()

    warnings: list[str] = []
    token = os.environ.get("MODIO_PAT", "")
    try:
        if not token and not args.dry_run:
            raise ModioError("MODIO_PAT is not set: nothing was published")
        if not args.zip.is_file():
            raise ModioError(f"{args.zip} does not exist")
        result = publish(args, token, warnings)
        lines = [result, *warnings]
        print(f"[modio] {result}")
    except ModioError as e:
        lines = [f"NOT published: {e}", *warnings]
        print(f"::warning title=mod.io::{e}")
    for w in warnings:
        print(f"::warning title=mod.io::{w}")
    report(lines)
    return 0  # a mod.io failure is a warning, never a failed release


if __name__ == "__main__":
    sys.exit(main())
