#!/usr/bin/env python3
"""Test Builds, for every Chris Kewl program.  Lives in the repo as .github/test-builds/publish.py

  publish.py check MAIN UPLOAD     look at a build before sending it (no network)
  publish.py run   MAIN UPLOAD     what the GitHub job does

MAIN is a checkout of main, UPLOAD is the folder with build.txt, notes.md and the files.
Keeps one GitHub pre-release, tagged test-builds, with the newest KEEP builds on it.
"""
import datetime, fnmatch, io, json, os, re, subprocess, sys, zipfile
import urllib.error, urllib.parse, urllib.request
from pathlib import Path

TAG, KEEP, BRANCH = "test-builds", 5, "test-build"
IMAGES = {174848: "d64", 175531: "d64", 196608: "d64", 197376: "d64",
          349696: "d71", 351062: "d71", 819200: "d81", 822400: "d81"}
CLOSED = (".dnp", ".g64", ".g71", ".g81", ".d80", ".d82", ".tap", ".t64", ".lnx", ".arc", ".ark",
          ".7z", ".rar", ".gz", ".tgz", ".tar", ".exe", ".msi", ".nib")


class Stop(Exception):
    pass


# ---------- reading the upload ----------

def fields(path):
    out = {}
    for n, line in enumerate(path.read_text(encoding="utf-8").splitlines(), 1):
        line = line.strip()
        if not line or line.startswith("#"):
            continue
        k, sep, v = line.partition(":")
        if not sep:
            raise Stop(f"{path.name}, line {n}: expected  name: value")
        out.setdefault(k.strip().lower(), []).append(v.strip())
    return out


def one(f, key, pattern, what):
    v = f.get(key, [])
    if len(v) != 1 or not re.fullmatch(pattern, v[0]):
        raise Stop(f"{key}: needs {what}")
    return v[0]


def approved(path):
    files, inside = [], []
    for n, line in enumerate(path.read_text(encoding="utf-8").splitlines(), 1):
        line = line.split("#")[0].strip()
        if not line:
            continue
        kind, _, rest = line.partition(" ")
        name, sep, same = rest.partition(" = ")
        name, same = name.strip(), same.strip()
        if kind not in ("file", "inside") or not name or (sep and not same):
            raise Stop(f"approved.txt, line {n}: not understood: {line}")
        if re.fullmatch(r"[*?.]+", name):
            raise Stop(f"approved.txt, line {n}: '{name}' would allow anything")
        (files if kind == "file" else inside).append((name.lower(), same))
    return files, inside


def allowed(name, rules):
    for pat, same in rules:
        if fnmatch.fnmatchcase(name.lower(), pat):
            return True, same
    return False, ""


# ---------- looking inside zips and disk images ----------

def petscii(raw):
    s = ""
    for b in raw:
        if b == 0xA0:
            break
        if 0x41 <= b <= 0x5A:
            s += chr(b + 32)
        elif 0xC1 <= b <= 0xDA:
            s += chr(b - 128)
        elif 0x20 <= b < 0x7F:
            s += chr(b)
        else:
            s += "?"
    return s


def disk_files(data, where):
    kind = IMAGES.get(len(data))
    if not kind:
        raise Stop(f"{where}: not a D64, D71 or D81 of a size I know")
    if kind == "d81":
        per = lambda t: 40
        tracks, start, system = 80, (40, 3), {(40, s) for s in range(40)}
    else:
        side = lambda t: 21 if t < 18 else 19 if t < 25 else 18 if t < 31 else 17
        per = (lambda t: side(t - 35 if t > 35 else t)) if kind == "d71" else side
        tracks = 70 if kind == "d71" else 40 if len(data) >= 196608 else 35
        start, system = (18, 1), {(18, s) for s in range(19)}
        if kind == "d71":
            system |= {(53, s) for s in range(19)}
    offs, pos = {}, 0
    for t in range(1, tracks + 1):
        for s in range(per(t)):
            offs[t, s] = pos
            pos += 256

    def sec(ts):
        if ts not in offs:
            raise Stop(f"{where}: the disk is damaged (track {ts[0]}, sector {ts[1]})")
        return data[offs[ts]:offs[ts] + 256]

    used, out, ts, seen = set(system), [], start, set()
    while ts[0]:
        if ts in seen:
            raise Stop(f"{where}: the directory goes in a circle")
        seen.add(ts)
        used.add(ts)
        block = sec(ts)
        for i in range(0, 256, 32):
            e = block[i:i + 32]
            if not e[2]:
                if any(e[3:]):
                    raise Stop(f"{where}: a deleted file is still in the directory. Make a fresh disk")
                continue
            name, typ = petscii(e[5:21]), e[2] & 7
            if typ == 0 and not e[3]:
                continue                                    # a DEL line: only decoration
            if typ not in (1, 2, 3):
                raise Stop(f"{where}: '{name}' is a kind of file I can't look into")
            body, c = b"", (e[3], e[4])
            while c[0]:
                if c in used:
                    raise Stop(f"{where}: '{name}' shares a block with something else")
                used.add(c)
                b = sec(c)
                nxt = (b[0], b[1])
                if nxt[0]:
                    body += b[2:]
                else:
                    body += b[2:nxt[1] + 1]
                c = nxt
            out.append((name, body))
        ts = (block[0], block[1])
    for ts, o in offs.items():                              # leftovers of old files
        if ts not in used and len(set(data[o + 2:o + 256])) > 1:
            raise Stop(f"{where}: leftovers of an old file on the disk (track {ts[0]}, sector {ts[1]}). "
                       "Make a fresh disk")
    return out


def look(name, data, rules, main, where, depth=0):
    """Check one file, and everything in it, against the approved list."""
    ext = os.path.splitext(name.lower())[1]
    if ext in CLOSED:
        raise Stop(f"{where}: I can't look inside {ext} files, so they can't go up")
    if ext in (".cfg", ".ini"):
        for line in data.decode("latin-1").splitlines():
            if re.match(r"\s*[;#]", line):
                continue
            if re.match(r"(?i)\s*[\w .\-]*(pass(word|wd|phrase|code)?|secret|token|api.?key)\s*=\s*\S", line):
                raise Stop(f"{where}: has a password or key filled in")
            if re.search(r"\b192\.168\.0\.\d", line):
                raise Stop(f"{where}: has an address from Chris's own network")
    parts = []
    if data[:4] == b"PK\x03\x04" or ext == ".zip":
        try:
            z = zipfile.ZipFile(io.BytesIO(data))
            bad = z.testzip()
        except Exception as e:
            raise Stop(f"{where}: damaged zip ({e})")
        if bad:
            raise Stop(f"{where}: damaged zip ({bad})")
        for i in z.infolist():
            if i.filename.startswith("/") or ".." in i.filename.split("/") or "\\" in i.filename:
                raise Stop(f"{where}: bad path {i.filename}")
            if not i.is_dir():
                parts.append((i.filename, z.read(i)))
    elif ext in (".d64", ".d71", ".d81"):
        parts = disk_files(data, where)
    if parts and depth > 2:
        raise Stop(f"{where}: too many files inside files")
    for n, body in parts:
        ok, same = allowed(n, rules)
        if not ok:
            raise Stop(f"{where}: '{n}' is not on the approved list")
        if same:
            p = (main / same).resolve()
            if main.resolve() not in p.parents or not p.is_file():
                raise Stop(f"approved.txt: {same} is not a file in the repo")
            if p.read_bytes() != body:
                raise Stop(f"{where}: '{n}' is not the same as {same} in the repo")
        look(n, body, rules, main, f"{where} > {n}", depth + 1)


def read_upload(main, up):
    cfg = {k: v[0] for k, v in fields(main / ".github/test-builds/settings.txt").items()}
    for k in ("name", "crash"):
        if not cfg.get(k):
            raise Stop(f"settings.txt: {k} is missing")
    f = fields(up / "build.txt")
    b = {"action": f.get("action", ["add"])[0], "build": int(one(f, "build", r"[1-9]\d{0,5}", "a build number"))}
    if b["action"] == "pull":
        b["reason"] = one(f, "reason", r".{3,300}", "a short reason")
        clean(b["reason"], "reason")
        return cfg, b
    if b["action"] != "add":
        raise Stop("action: must be add or pull")
    b["version"] = one(f, "version", r"[0-9]+\.[0-9][0-9A-Z.]*", "the version on the screen, like 0.45")
    b["commit"] = one(f, "commit", r"[0-9a-f]{40}", "the full 40-character id of the commit it was built from")
    b["tested"] = one(f, "tested", r".{5,300}", "which real computers it passed on")
    clean(b["tested"], "tested")
    b["fixes"] = []
    for v in f.get("fixes", []):
        for n in re.split(r"[,\s]+", v):
            if n:
                if not re.fullmatch(r"#?[1-9]\d{0,6}", n):
                    raise Stop("fixes: needs issue numbers, like 12, 15")
                b["fixes"].append(int(n.lstrip("#")))
    b["fixes"] = sorted(set(b["fixes"]))
    b["notes"] = (up / "notes.md").read_text(encoding="utf-8").strip() if (up / "notes.md").is_file() else ""
    for h in ("What's New", "Please Test"):
        m = re.search(r"(?ms)^### " + re.escape(h) + r"\s*\n(.*?)(?=^### |\Z)", b["notes"])
        if not m or not m[1].strip():
            raise Stop(f"notes.md: needs a '### {h}' heading with something under it")
    clean(b["notes"], "notes.md")
    if len(b["notes"]) > 8000:
        raise Stop("notes.md: too long (8000 characters at most)")
    r = subprocess.run(["git", "-C", str(main), "merge-base", "--is-ancestor", b["commit"], "HEAD"],
                       capture_output=True)
    if r.returncode:
        raise Stop("commit: that commit is not on main. Push the source first")
    files, inside = approved(main / ".github/test-builds/approved.txt")
    names = f.get("file", [])
    if not names or len(set(names)) != len(names):
        raise Stop("file: needs one line for each download")
    extra = {p.name for p in up.iterdir()} - set(names) - {"build.txt", "notes.md"}
    if extra:
        raise Stop("not named in build.txt: " + ", ".join(sorted(extra)))
    want = f"-v{b['version']}-b{b['build']}"
    b["files"] = []
    for n in names:
        if not re.fullmatch(r"[A-Za-z0-9][A-Za-z0-9._-]*", n) or not (up / n).is_file() or (up / n).is_symlink():
            raise Stop(f"file: {n} is not a plain file in the upload")
        if not re.search(re.escape(want) + r"(?![0-9])", n):
            raise Stop(f"file: {n} must have {want} in its name")
        if not allowed(n, files)[0]:
            raise Stop(f"{n} is not on the approved list")
        data = (up / n).read_bytes()
        if not 0 < len(data) <= 50_000_000:
            raise Stop(f"{n}: empty or over 50 MB")
        look(n, data, inside, main, n)
        b["files"].append((n, data))
    return cfg, b


def clean(text, where):
    if "<!--" in text or "-->" in text:
        raise Stop(f"{where}: no HTML comments")
    if re.search(r"(?<![\w`.])@[A-Za-z0-9]", text):
        raise Stop(f"{where}: no @names, GitHub would send those people mail. For the @ key write `@`")


# ---------- the page ----------

SECTION = re.compile(r"<!-- build (\d+) -->\n(.*?)\n<!-- end (\d+) -->", re.S)


def sections(body):
    return [(int(a), t) for a, t, z in SECTION.findall(body or "") if a == z]


def section_files(text):
    m = re.search(r"<!-- files (.*?) -->", text)
    return m[1].split() if m and m[1] else []


def size(n):
    return f"{n / 1_000_000:.1f} MB" if n >= 1_000_000 else f"{max(1, round(n / 1000))} KB"


def page(cfg, repo, secs, latest=None):
    web = f"https://github.com/{repo}"
    everyday = f" For everyday use, get [{latest[0]}]({latest[1]})." if latest else ""
    lines = [f"Work-in-progress builds of {cfg['name']}, for anyone who wants to help test.", "",
             "**These aren't finished.** Something may be broken, so back up your settings and files first."
             + everyday, "",
             "**Found a problem? Please tell us!**",
             f"- [Report it on GitHub]({web}/issues/new?template=test-build.yml). You get an email when it's fixed."]
    if cfg.get("report"):
        lines.append(f"- No GitHub account? [Use this form]({cfg['report']}).")
    lines += [f"- If you get a crash screen, scan its QR code or go to [s.chriskewl.com/{cfg['crash']}]"
              f"(https://s.chriskewl.com/{cfg['crash']}).", "",
              "Please include the build number. It's on the startup screen and in About. "
              f"The newest {KEEP} builds are here, newest first.", ""]
    for n, t in secs:
        lines += [f"<!-- build {n} -->", t, f"<!-- end {n} -->", ""]
    return "\n".join(lines).rstrip() + "\n"


def new_section(b, repo):
    web = f"https://github.com/{repo}"
    day = datetime.datetime.now(datetime.timezone.utc) - datetime.timedelta(hours=6)
    t = [f"<!-- files {' '.join(n for n, _ in b['files'])} -->",
         f"## Build {b['build']} (v{b['version']}), {day.strftime('%B')} {day.day}, {day.year}", ""]
    t += [f"- [{n}]({web}/releases/download/{TAG}/{n}) ({size(len(d))})" for n, d in b["files"]]
    t += ["", b["notes"], ""]
    if b["fixes"]:
        t += ["**Should fix:** " + ", ".join(f"#{n}" for n in b["fixes"]), ""]
    t += [f"**Tested on:** {b['tested']}", "", f"[Source code]({web}/tree/{b['commit']})"]
    return "\n".join(t)


# ---------- GitHub ----------

class GitHub:
    def __init__(self):
        self.api = os.environ.get("GITHUB_API_URL", "https://api.github.com")
        self.repo = os.environ["GITHUB_REPOSITORY"]
        self.token = os.environ["GH_TOKEN"]

    def call(self, method, path, body=None, raw=None, ok404=False):
        url = path if path.startswith("http") else f"{self.api}/repos/{self.repo}{path}"
        data = raw if raw is not None else json.dumps(body).encode() if body is not None else None
        r = urllib.request.Request(url, data=data, method=method, headers={
            "Authorization": "Bearer " + self.token, "Accept": "application/vnd.github+json",
            "X-GitHub-Api-Version": "2022-11-28", "User-Agent": "test-builds",
            "Content-Type": "application/octet-stream" if raw is not None else "application/json"})
        try:
            with urllib.request.urlopen(r, timeout=120) as a:
                t = a.read()
                return json.loads(t) if t else {}
        except urllib.error.HTTPError as e:
            if e.code == 404 and ok404:
                return None
            raise Stop(f"GitHub said {e.code} to {method} {urllib.parse.urlparse(url).path}: "
                       f"{e.read()[:300].decode('utf-8', 'replace')}")


def newest_release(gh):
    """The newest real release as (name, link); one that isn't a pre-release goes first."""
    rs = [r for r in gh.call("GET", "/releases?per_page=100") if r["tag_name"] != TAG and not r.get("draft")]
    rs.sort(key=lambda r: (not r.get("prerelease"), r.get("published_at") or ""), reverse=True)
    return (rs[0].get("name") or rs[0]["tag_name"], rs[0]["html_url"]) if rs else None


def publish(gh, main, cfg, b):
    latest = newest_release(gh)
    if gh.call("GET", "/labels/test%20build", ok404=True) is None:      # the report form puts it on Issues
        gh.call("POST", "/labels", {"name": "test build", "color": "0083ff", "description": "About a test build"})
    rel = gh.call("GET", f"/releases/tags/{TAG}", ok404=True)
    secs = sections(rel["body"]) if rel else []
    have = {n: t for n, t in secs}
    assets = {a["name"]: a["id"] for a in (gh.call("GET", f"/releases/{rel['id']}/assets?per_page=100") if rel else [])}

    if b["action"] == "pull":
        if b["build"] not in have:
            raise Stop(f"build {b['build']} is not on the page")
        for n in section_files(have[b["build"]]):
            if n in assets:
                gh.call("DELETE", f"/releases/assets/{assets[n]}")
        gone = f"<!-- files  -->\n## Build {b['build']} was taken down\n\n{b['reason']}"
        secs = [(n, gone if n == b["build"] else t) for n, t in secs]
        gh.call("PATCH", f"/releases/{rel['id']}", {"body": page(cfg, gh.repo, secs, latest), "prerelease": True})
        print(f"Build {b['build']} taken down.")
        return

    again = b["build"] in have and section_files(have[b["build"]]) == [n for n, _ in b["files"]]
    if secs and not again and b["build"] <= max(have):
        raise Stop(f"build {b['build']} is not newer than build {max(have)} on the page")
    issues = []
    for n in b["fixes"]:                                    # look first, so nothing goes up with a wrong number
        i = gh.call("GET", f"/issues/{n}", ok404=True)
        if not i or "pull_request" in i:
            raise Stop(f"fixes: there is no issue #{n}")
        issues.append(i)
    if not rel:
        new = {"tag_name": TAG, "target_commitish": b["commit"], "name": "Test Builds", "prerelease": True,
               "make_latest": "false", "body": page(cfg, gh.repo, [], latest)}
        try:
            rel = gh.call("POST", "/releases", new)
        except Stop as e:
            if "said 403" not in str(e) and "said 422" not in str(e):
                raise
            head = subprocess.run(["git", "-C", str(main), "rev-parse", "HEAD"], capture_output=True, text=True,
                                  check=True).stdout.strip()
            rel = gh.call("POST", "/releases", dict(new, target_commitish=head))
    if not again:
        up = rel["upload_url"].split("{")[0]
        for n, data in b["files"]:
            if n in assets:                                 # left by a try that didn't finish
                gh.call("DELETE", f"/releases/assets/{assets[n]}")
            gh.call("POST", f"{up}?name={urllib.parse.quote(n)}", raw=data)
        secs = [(b["build"], new_section(b, gh.repo))] + secs
        keep, drop = secs[:KEEP], secs[KEEP:]
        gh.call("PATCH", f"/releases/{rel['id']}", {"body": page(cfg, gh.repo, keep, latest), "prerelease": True})
        for _, t in drop:
            for n in section_files(t):
                if n in assets:
                    gh.call("DELETE", f"/releases/assets/{assets[n]}")
        try:                                                # GitHub's own source zip follows the newest build
            gh.call("PATCH", f"/git/refs/tags/{TAG}", {"sha": b["commit"], "force": True})
        except Stop as e:
            print(f"::warning::the tag stayed where it was: {e}")
    link = f"https://github.com/{gh.repo}/releases/tag/{TAG}"
    mark = f"<!-- test-build {b['build']} -->"
    for i in issues:
        old = gh.call("GET", f"/issues/{i['number']}/comments?per_page=100")
        if any(mark in (c.get("body") or "") for c in old):
            continue
        gh.call("POST", f"/issues/{i['number']}/comments", {"body":
                f"{mark}\nThis should be fixed in build {b['build']}. Could you give it a try? "
                f"You can get it from [Test Builds]({link}).\n\n"
                "Please let us know here if it works for you, or if it still goes wrong."})
    print(f"Build {b['build']} is up: {link}")


def main():
    if len(sys.argv) != 4 or sys.argv[1] not in ("check", "run"):
        sys.exit(__doc__)
    mode, main_dir, up = sys.argv[1], Path(sys.argv[2]), Path(sys.argv[3])
    gh = GitHub() if mode == "run" else None
    code = 0
    try:
        cfg, b = read_upload(main_dir, up)
        if mode == "check":
            print(f"OK: build {b['build']} can be sent" if b["action"] == "add" else f"OK: build {b['build']} can be taken down")
        else:
            publish(gh, main_dir, cfg, b)
    except (Stop, OSError, UnicodeDecodeError) as e:
        print(f"::error::{e}" if mode == "run" else f"STOP: {e}")
        code = 1
    if gh:                                                  # nothing stays behind, also when it was refused
        try:
            gh.call("DELETE", f"/git/refs/heads/{BRANCH}", ok404=True)
        except Stop as e:
            print(f"::error::could not remove the {BRANCH} branch: {e}")
            code = 1
    sys.exit(code)


if __name__ == "__main__":
    main()
