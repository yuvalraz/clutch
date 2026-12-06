"""Generate thin discovery wrappers and apply exact reviewed source adaptations."""
import hashlib
import json
from pathlib import Path
import re
import shlex
import sys

PLUGIN = Path(__file__).resolve().parents[1]


def source(name):
    if not re.fullmatch(r"[a-z0-9-]+", name):
        raise ValueError("invalid skill name")
    path = PLUGIN / "skills" / name / "SKILL.md"
    return path, path.read_text()


def metadata(text):
    if not text.startswith("---\n"):
        raise ValueError("skill frontmatter missing")
    front, body = text[4:].split("\n---", 1)
    fields = {}
    for key in ("name", "description", "when_to_use", "disable-model-invocation"):
        match = re.search(r"(?m)^" + re.escape(key) + r": (.+)$", front)
        if match:
            value = match.group(1)
            if len(value) > 1 and value.startswith("'") and value.endswith("'"):
                value = value[1:-1].replace("''", "'")
            elif value.startswith('"'):
                value = json.loads(value)
            fields[key] = value
    if not {"name", "description"} <= fields.keys():
        raise ValueError("skill metadata is incomplete")
    return fields, body.lstrip()


def render(name):
    path, text = source(name)
    _meta, body = metadata(text)
    adaptations = json.loads((PLUGIN / "codex/adaptations.json").read_text())
    entry = adaptations[name]
    if hashlib.sha256(text.encode()).hexdigest() != entry["sha256"]:
        raise ValueError(name + ": shared source changed; review codex/adaptations.json before regenerating")
    cli = "python3 " + shlex.quote(str(PLUGIN / "scripts/codex.py"))
    for replacement in entry["replacements"]:
        old, new = replacement["old"], replacement["new"]
        if body.count(old) != replacement.get("count", 1):
            raise ValueError(name + ": reviewed adaptation no longer matches source")
        body = body.replace(old, new.replace("{CLI}", cli))
    # Each executable plugin helper reference needs an explicit reviewed mapping.
    if "${CLAUDE_PLUGIN_ROOT}" in body or re.search(r"T='@<tag>'; [FS]=", body):
        raise ValueError(name + ": unadapted plugin helper or session write")
    return ((PLUGIN / "codex/host-adapter.md").read_text() + "\n\n" +
            "Source/reference base: " + str(path.parent) + "\n\n" + body)


def wrapper(name, fields):
    when = fields.get("when_to_use", "")
    return ("---\nname: " + name + "\ndescription: " + json.dumps(fields["description"], ensure_ascii=False) + "\n---\n\n" +
            "# " + name.replace("-", " ").title() + " on Codex\n\n" +
            (when + "\n\n" if when else "") +
            "Read [the Codex host adapter](../../host-adapter.md) first. It defines the "
            "supported runner, session, scheduling and delegation behavior before the original procedure.\n\n" +
            "Resolve `<plugin-root>` from this file's own `codex/skills/" + name +
            "/SKILL.md` path (three directories above this file's directory). Run:\n\n" +
            "```sh\npython3 '<plugin-root>/scripts/codex.py' skill " + name + "\n```\n\n" +
            "Follow the rendered procedure with the user's arguments. Its helpers resolve the current "
            "thread on each invocation. If rendering fails, report it; do not execute the unadapted "
            "Claude source or load another installed copy.\n")


def generate(check=False):
    expected = {}
    for path in sorted((PLUGIN / "skills").glob("*/SKILL.md")):
        fields, _body = metadata(path.read_text())
        name = path.parent.name
        render(name)  # Exact source/adapter contract must pass before files change.
        expected[PLUGIN / "codex/skills" / name / "SKILL.md"] = wrapper(name, fields)
        if fields.get("disable-model-invocation") == "true":
            expected[PLUGIN / "codex/skills" / name / "agents/openai.yaml"] = (
                "policy:\n  allow_implicit_invocation: false\n")
    existing = set((PLUGIN / "codex/skills").glob("*/SKILL.md"))
    existing.update((PLUGIN / "codex/skills").glob("*/agents/openai.yaml"))
    if existing - expected.keys():
        raise ValueError("obsolete generated skills; review and remove explicitly: " +
                         ", ".join(str(p) for p in sorted(existing - expected.keys())))
    changed = [p for p, text in expected.items() if not p.is_file() or p.read_text() != text]
    if check:
        if changed:
            print("Stale Codex wrappers: " + ", ".join(str(p.relative_to(PLUGIN)) for p in changed), file=sys.stderr)
            return 1
    else:
        for path in changed:
            path.parent.mkdir(parents=True, exist_ok=True)
            path.write_text(expected[path])
    print(str(len(list((PLUGIN / "skills").glob("*/SKILL.md")))) + " Codex skill wrappers " +
          ("current" if check else "generated"))
    return 0
