#!/usr/bin/env python3
"""Export Claude Code sessions for this repo to docs/sessions/, one Markdown file per session.

Claude Code saves each session as JSON Lines in ~/.claude/projects/<repo path slug>/.
This script keeps the conversation: your prompts (including messages sent while
Claude was working) and Claude's reply at the end of each turn. It drops tool
calls, tool output, Claude's internal reasoning and system notes.

Privacy: email addresses become [email], and your home folder becomes ~.
Pasted images are listed as [image]. Review a file before you commit it.

Cleanup: docs/sessions/cleanup.json can skip prompts (for example an accidental
paste) or replace their text (for example a typo). Keys are the record IDs (uuid)
from the transcript. Run with --list to see each prompt with its ID.

Claude Code deletes old transcripts after a while (the cleanupPeriodDays
setting, 30 days by default), so export regularly.

Usage:
    python3 scripts/export-sessions.py               # prompts and replies
    python3 scripts/export-sessions.py --prompts-only
    python3 scripts/export-sessions.py --list         # prompts with record IDs, for cleanup.json
"""

import argparse
import json
import re
import sys
from datetime import datetime
from pathlib import Path

REPO = Path(__file__).resolve().parent.parent
HOME = str(Path.home())
# Also matches cut-off addresses such as "name@example." in a pasted error.
# "@README.md" (a file mention) has no name before the @, so it stays.
EMAIL = re.compile(r"\b[A-Za-z0-9._%+-]+@[A-Za-z0-9-]+(?:\.[A-Za-z0-9-]*)+")


def transcript_dirs():
    """Candidate transcript folders: the slug replaces non-alphanumerics with -.

    The prefix match also catches sibling folders such as "kakel-old", so
    `belongs_to_repo` checks each transcript's recorded working folder.
    """
    slug = re.sub(r"[^A-Za-z0-9]", "-", str(REPO))
    projects = Path.home() / ".claude" / "projects"
    if not projects.is_dir():
        return []
    return [d for d in projects.iterdir() if d.is_dir() and d.name.startswith(slug)]


def belongs_to_repo(path):
    """True when the session ran in this repo or one of its subfolders."""
    for line in path.open(encoding="utf-8"):
        try:
            cwd = json.loads(line).get("cwd")
        except json.JSONDecodeError:
            continue
        if cwd:
            folder = Path(cwd)
            return folder == REPO or REPO in folder.parents
    return False


def redact(text):
    return EMAIL.sub("[email]", text.replace(HOME, "~"))


def clean_prompt(text):
    """Turn the raw prompt text into readable Markdown. Returns '' when nothing is left."""
    text = re.sub(r"<system-reminder>.*?</system-reminder>", "", text, flags=re.S)
    text = re.sub(r"\[Image: source: [^\]]*\]", "", text)
    text = re.sub(r"\[Image #\d+\]", "*[image]*", text)
    # Slash commands and ! shell commands.
    text = re.sub(r"<command-name>(.*?)</command-name>", r"Ran `\1`", text, flags=re.S)
    text = re.sub(r"<bash-input>(.*?)</bash-input>", r"Ran `! \1`", text, flags=re.S)
    for tag in ("command-message", "command-args", "local-command-stdout", "bash-stdout", "bash-stderr"):
        text = re.sub(rf"<{tag}>.*?</{tag}>", "", text, flags=re.S)
    # Pasted text: fold into a collapsed block.
    text = re.sub(
        r'<pasted_content id="[^"]*">\s*(.*?)\s*</pasted_content id="[^"]*">',
        lambda m: "\n<details><summary>Pasted text</summary>\n\n```text\n" + m.group(1).strip() + "\n```\n\n</details>\n",
        text,
        flags=re.S,
    )
    text = text.strip()
    if text.startswith("Base directory for this skill"):
        return ""  # A skill's instructions, loaded by Claude, not typed by you.
    return redact(text)


def prompt_text(message):
    content = message.get("content")
    if isinstance(content, str):
        return content
    blocks = content or []
    if any(b.get("type") == "tool_result" for b in blocks):
        return None  # Tool output, not a prompt.
    texts = [b.get("text", "") for b in blocks if b.get("type") == "text"]
    # The text already says "[Image #N]" for each pasted image, so only count
    # image blocks when it does not.
    mentioned = any("[Image #" in t for t in texts)
    images = 0 if mentioned else sum(1 for b in blocks if b.get("type") == "image")
    return "\n".join(texts + ["*[image]*"] * images)


def reply_text(message):
    return "\n\n".join(b.get("text", "") for b in message.get("content") or [] if b.get("type") == "text").strip()


def local_time(stamp):
    try:
        return datetime.fromisoformat(stamp.replace("Z", "+00:00")).astimezone()
    except (AttributeError, ValueError):
        return None


def load_cleanup(folder):
    path = folder / "cleanup.json"
    if not path.is_file():
        return {}, {}
    data = json.loads(path.read_text(encoding="utf-8"))
    return data.get("skip", {}), data.get("replace", {})


def read_session(path, skip=None, replace=None):
    """Returns (title, turns). A turn is [time, prompt, queued, reply, record id]."""
    skip = skip or {}
    replace = replace or {}
    title = ""
    turns = []
    # False after a skipped prompt, so its reply is dropped too.
    keeping = True

    def add(record, prompt, queued):
        nonlocal keeping
        uuid = record.get("uuid", "")
        if uuid in skip:
            keeping = False
            return
        keeping = True
        if uuid in replace:
            prompt = redact(replace[uuid])
        turns.append([local_time(record.get("timestamp")), prompt, queued, "", uuid])

    for line in path.open(encoding="utf-8"):
        try:
            record = json.loads(line)
        except json.JSONDecodeError:
            continue
        kind = record.get("type")
        if kind == "ai-title" and record.get("aiTitle"):
            title = redact(record["aiTitle"])
        elif kind == "user" and not record.get("isMeta") and not record.get("isSidechain"):
            raw = prompt_text(record.get("message") or {})
            prompt = clean_prompt(raw) if raw else ""
            if prompt:
                add(record, prompt, False)
        elif kind == "attachment" and (record.get("attachment") or {}).get("type") == "queued_command":
            # A message sent while Claude was working. With an image, it is a list of blocks.
            raw = prompt_text({"content": record["attachment"].get("prompt")})
            prompt = clean_prompt(raw) if raw else ""
            if prompt:
                add(record, prompt, True)
        elif kind == "assistant" and not record.get("isSidechain") and turns and keeping:
            text = reply_text(record.get("message") or {})
            if text:
                turns[-1][3] = redact(text)  # Keep the last reply text of the turn.
    return title, turns


def render(session_id, title, turns, prompts_only):
    first = next((t[0] for t in turns if t[0]), None)
    lines = [f"# Session {first:%Y-%m-%d} ({session_id[:8]})" if first else f"# Session {session_id[:8]}", ""]
    if title:
        lines += [f"Title: {title}", ""]
    lines += [f"{len(turns)} prompts. Exported {datetime.now():%Y-%m-%d %H:%M} by `scripts/export-sessions.py`.", ""]
    for number, (time, prompt, queued, reply, _) in enumerate(turns, 1):
        when = f" · {time:%H:%M}" if time else ""
        note = " (sent while Claude was working)" if queued else ""
        lines += [f"## Prompt {number}{when}{note}", "", prompt, ""]
        if reply and not prompts_only:
            lines += ["### Claude", "", reply, ""]
    return "\n".join(lines).rstrip() + "\n"


def main():
    parser = argparse.ArgumentParser(description=__doc__, formatter_class=argparse.RawDescriptionHelpFormatter)
    parser.add_argument("--prompts-only", action="store_true", help="leave out Claude's replies")
    parser.add_argument("--out", default=str(REPO / "docs" / "sessions"), help="output folder")
    parser.add_argument("--list", action="store_true", help="print each prompt with its record ID, write nothing")
    args = parser.parse_args()

    out = Path(args.out)
    out.mkdir(parents=True, exist_ok=True)
    skip, replace = load_cleanup(out)
    files = sorted(f for d in transcript_dirs() for f in d.glob("*.jsonl") if belongs_to_repo(f))
    if not files:
        print("No Claude Code sessions found for this repo.", file=sys.stderr)
        return 1
    for path in files:
        title, turns = read_session(path, skip, replace)
        if not turns:
            continue
        if args.list:
            print(f"== {path.stem}")
            for number, (_, prompt, _, _, uuid) in enumerate(turns, 1):
                flat = re.sub(r"\s+", " ", re.sub(r"<details>.*?</details>", "[pasted text]", prompt, flags=re.S))
                print(f"{number:3} {uuid}  {flat[:90]}")
            continue
        first = next((t[0] for t in turns if t[0]), None)
        name = f"{first:%Y-%m-%d}-{path.stem[:8]}.md" if first else f"{path.stem[:8]}.md"
        (out / name).write_text(render(path.stem, title, turns, args.prompts_only), encoding="utf-8")
        print(f"{name}: {len(turns)} prompts")
    return 0


if __name__ == "__main__":
    sys.exit(main())
