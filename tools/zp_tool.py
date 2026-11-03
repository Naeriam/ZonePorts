"""ZonePorts maintenance tool.

  python tools/zp_tool.py new                 List teleports in the game data that are not in Data.lua
  python tools/zp_tool.py new --ignore-all    Mark every current candidate as reviewed (tools/ignored.txt)
  python tools/zp_tool.py learned             Compare destinations learned in game with Data.lua
  python tools/zp_tool.py learned --apply     Write learned destinations into Data.lua

Game data comes from https://wago.tools (CSV exports of the client DB2 tables),
cached in tools/.cache for a day. Spell descriptions ("Teleports you to...") come
from the Spell table, or from Wowhead tooltips when wago.tools is unreachable.
`new` also regenerates ToyList.lua (every toy ID, so the addon can check the
descriptions of the toys you own in game).
"""
import argparse
import collections
import concurrent.futures
import csv
import glob
import html
import json
import os
import re
import sys
import time
import urllib.request

HERE = os.path.dirname(os.path.abspath(__file__))
ROOT = os.path.dirname(HERE)
DATA_LUA = os.path.join(ROOT, "Data.lua")
IGNORED = os.path.join(HERE, "ignored.txt")
TOYLIST_LUA = os.path.join(ROOT, "ToyList.lua")
CACHE = os.path.join(HERE, ".cache")
SV_GLOB = r"E:\World of Warcraft\_retail_\WTF\Account\*\SavedVariables\ZonePorts.lua"

# SpellEffect.Effect values that move the player
TELEPORT_EFFECTS = {15, 252}
KEYWORDS = re.compile(r"hearth|teleport|portal|wormhole|wyrmhole|transporter|ripper|recall|path of|translocat", re.I)
# Descriptions that mean "this moves you somewhere"
DESCRIPTION = re.compile(r"teleport|returns? you|recalls? you|to return to|transports? you|takes you (back )?to|portal to"
                         r"|whisk(ed|s)? (you )?away to|pickup to the nearest", re.I)
# Spells sharing the hearthstone cooldown (SpellCategories.ChargeCategory)
HEARTHSTONE_CATEGORY = "2309"
ENTRY = re.compile(r"\{\s*(toy|item|spell)\s*=\s*(\d+)")

csv.field_size_limit(2**31 - 1)


def table(name, required=True):
    os.makedirs(CACHE, exist_ok=True)
    path = os.path.join(CACHE, name + ".csv")
    if not os.path.exists(path) or time.time() - os.path.getmtime(path) > 86400:
        url = "https://wago.tools/db2/%s/csv" % name
        print("Downloading %s ..." % name, file=sys.stderr)
        try:
            req = urllib.request.Request(url, headers={"User-Agent": "ZonePorts-tool"})
            with urllib.request.urlopen(req, timeout=300) as r, open(path, "wb") as out:
                out.write(r.read())
        except Exception as exc:
            if os.path.exists(path):
                print("  failed (%s), using the old copy" % exc, file=sys.stderr)
            elif required:
                sys.exit("Could not download %s: %s" % (name, exc))
            else:
                print("  skipped (%s)" % exc, file=sys.stderr)
                return []
    with open(path, encoding="utf-8") as fh:
        return list(csv.DictReader(fh))


def data_keys():
    with open(DATA_LUA, encoding="utf-8") as fh:
        return {"%s:%s" % m.groups() for m in ENTRY.finditer(fh.read())}


def ignored_keys():
    if not os.path.exists(IGNORED):
        return set()
    with open(IGNORED, encoding="utf-8") as fh:
        return {line.split("#")[0].strip() for line in fh if line.split("#")[0].strip()}


def wowhead_descriptions(toys):
    """Use text of each toy from Wowhead tooltips (cached forever in tools/.cache)."""
    path = os.path.join(CACHE, "wowhead_toys.json")
    cache = {}
    if os.path.exists(path):
        with open(path, encoding="utf-8") as fh:
            cache = json.load(fh)
    todo = [t for t in toys if t not in cache]
    if todo:
        print("Reading %d toy descriptions from Wowhead ..." % len(todo), file=sys.stderr)

    def fetch(toy):
        url = "https://nether.wowhead.com/tooltip/item/%s?dataEnv=1&locale=0" % toy
        req = urllib.request.Request(url, headers={"User-Agent": "Mozilla/5.0 ZonePorts-tool"})
        for attempt in range(3):
            try:
                with urllib.request.urlopen(req, timeout=30) as r:
                    tip = json.loads(r.read().decode("utf-8")).get("tooltip", "")
                text = html.unescape(re.sub(r"<[^>]+>", " ", tip))
                m = re.search(r"Use:\s*(.*?)\s*(\(\d|\"|$)", text, re.S)
                return toy, (m.group(1).strip() if m else "")
            except Exception:
                time.sleep(2 + attempt * 3)
        return toy, None

    with concurrent.futures.ThreadPoolExecutor(max_workers=4) as pool:
        for i, (toy, desc) in enumerate(pool.map(fetch, todo), 1):
            if desc is not None:
                cache[toy] = desc
            if i % 100 == 0:
                print("  %d/%d" % (i, len(todo)), file=sys.stderr)
                with open(path, "w", encoding="utf-8") as fh:
                    json.dump(cache, fh)
    with open(path, "w", encoding="utf-8") as fh:
        json.dump(cache, fh)
    return cache


def write_toylist(toys):
    ids = sorted(int(t) for t in toys)
    lines = ["local _, ns = ...", "",
             "-- Every toy in the game (generated by tools/zp_tool.py new, do not edit).",
             "-- In game, the descriptions of the toys you own are checked for teleports,",
             "-- so new teleport toys show up even before Data.lua knows them.",
             "ns.TOY_IDS = {"]
    for i in range(0, len(ids), 12):
        lines.append("    " + ", ".join(str(x) for x in ids[i:i + 12]) + ",")
    lines.append("}")
    with open(TOYLIST_LUA, "w", encoding="utf-8", newline="\n") as fh:
        fh.write("\n".join(lines) + "\n")


def cmd_new(args):
    spell_names = {r["ID"]: r["Name_lang"] for r in table("SpellName")}
    effects = collections.defaultdict(set)
    for r in table("SpellEffect"):
        effects[r["SpellID"]].add(int(r["Effect"]))
    item_effect = {r["ID"]: r["SpellID"] for r in table("ItemEffect")}
    item_spells = collections.defaultdict(set)
    for r in table("ItemXItemEffect"):
        if r["ItemEffectID"] in item_effect:
            item_spells[r["ItemID"]].add(item_effect[r["ItemEffectID"]])
    item_names = {r["ID"]: r["Display_lang"] for r in table("ItemSparse")}
    toys = {r["ItemID"] for r in table("Toy")}
    learnable = {r["Spell"] for r in table("SkillLineAbility", required=False)}
    spell_desc = {r["ID"]: r.get("Description_lang", "") for r in table("Spell", required=False)}
    hearth = {r["SpellID"] for r in table("SpellCategories", required=False)
              if r.get("ChargeCategory") == HEARTHSTONE_CATEGORY}
    write_toylist(toys)

    known = data_keys() | ignored_keys()
    # Toys are judged by their description: from the Spell table or, if it
    # could not be downloaded, from Wowhead
    toy_desc = {}
    if not spell_desc:
        toy_desc = wowhead_descriptions(sorted(t for t in toys if "toy:" + t not in data_keys()))

    found = []  # (key, name, detail)

    def teleports(spell):
        return effects.get(spell, set()) & TELEPORT_EFFECTS

    for item, spells in item_spells.items():
        kind = "toy" if item in toys else "item"
        name = item_names.get(item)
        if not name:
            continue
        for s in spells:
            sname = spell_names.get(s, "")
            desc = spell_desc.get(s) or toy_desc.get(item, "")
            if s in hearth:
                found.append(("%s:%s" % (kind, item), name, "hearthstone -> map = HOME"))
                break
            if teleports(s) or DESCRIPTION.search(desc or "") or (kind == "toy" and KEYWORDS.search(sname + " " + name)):
                found.append(("%s:%s" % (kind, item), name, desc or sname))
                break

    for s, sname in spell_names.items():
        if sname.startswith("Path of ") and 252 in effects.get(s, set()):
            found.append(("spell:%s" % s, sname, "dungeon teleport"))
        elif learnable and s in learnable and re.match(r"(Ancient )?(Teleport|Portal): ", sname) and teleports(s) | ({50} & effects.get(s, set())):
            found.append(("spell:%s" % s, sname, "class spell"))

    new = sorted({f for f in found if f[0] not in known}, key=lambda f: (f[0].split(":")[0], int(f[0].split(":")[1])))
    if args.ignore_all:
        with open(IGNORED, "a", encoding="utf-8") as fh:
            for key, name, _ in new:
                fh.write("%s  # %s\n" % (key, name))
        print("Marked %d candidates as reviewed in %s" % (len(new), IGNORED))
        return
    if not new:
        print("Nothing new: Data.lua is up to date.")
        return
    print("New candidates (add them to Data.lua, or to tools/ignored.txt if they are not useful teleports):\n")
    for key, name, detail in new:
        kind, ident = key.split(":")
        print("    { %s = %s, map = nil }, -- %s  [%s]" % (kind, ident, name, detail[:150]))


def read_learned(path):
    """learned = { ["toy:123"] = 2395, ["toy:456"] = { 2599, 2600 } } in the SavedVariables."""
    with open(path, encoding="utf-8") as fh:
        text = fh.read()
    block = re.search(r'\["learned"\]\s*=\s*\{(.*?)\n\t\}', text, re.S)
    if not block:
        return {}
    out = {}
    body = re.sub(r"--[^\n]*", "", block.group(1))  # WoW writes "-- [1]" after list items
    for key, value in re.findall(r'\["(\w+:\d+)"\]\s*=\s*(\d+|\{[^}]*\})', body):
        maps = [int(x) for x in re.findall(r"\d+", value)]
        out[key] = maps if value.startswith("{") else maps[0]
    return out


def read_detected(path):
    """detected = { ["toy:123"] = true, ["toy:456"] = "HOME" } in the SavedVariables."""
    with open(path, encoding="utf-8") as fh:
        text = fh.read()
    block = re.search(r'\["detected"\]\s*=\s*\{(.*?)\n\t\}', text, re.S)
    if not block:
        return {}
    return {k: ("HOME" if v == '"HOME"' else True)
            for k, v in re.findall(r'\["(\w+:\d+)"\]\s*=\s*(true|"HOME")', block.group(1))}


def lua_map(value):
    if isinstance(value, list):
        return "{ " + ", ".join(str(v) for v in value) + " }"
    return str(value)


def names_for(keys):
    """Names for a few toys/items/spells from the cached game data (best effort)."""
    names = {}
    for table_name, kinds, col in (("ItemSparse", ("toy", "item"), "Display_lang"), ("SpellName", ("spell",), "Name_lang")):
        wanted = {k.split(":")[1] for k in keys if k.split(":")[0] in kinds}
        path = os.path.join(CACHE, table_name + ".csv")
        if not wanted or not os.path.exists(path):
            continue
        with open(path, encoding="utf-8") as fh:
            for r in csv.DictReader(fh):
                if r["ID"] in wanted:
                    for kind in kinds:
                        names[kind + ":" + r["ID"]] = r[col]
    return names


def cmd_learned(args):
    paths = [args.sv] if args.sv else glob.glob(SV_GLOB)
    if not paths:
        sys.exit("SavedVariables not found. Log out of the game (or /reload) and use --sv PATH.")
    learned = {}
    for p in paths:
        learned.update(read_learned(p))
    detected = {}
    for p in paths:
        detected.update(read_detected(p))
    for key in sorted(set(detected) - data_keys() - set(learned)):
        kind, ident = key.split(":")
        value = "HOME" if detected[key] == "HOME" else "nil"
        print("%-14s detected in game, not in Data.lua: { %s = %s, map = %s }" % (key, kind, ident, value))
    if not learned:
        print("Nothing learned yet.")
        return

    with open(DATA_LUA, encoding="utf-8") as fh:
        lines = fh.readlines()
    changes, new_lines = 0, []
    names = names_for([k for k in learned])
    for key, value in sorted(learned.items()):
        kind, ident = key.split(":")
        pattern = re.compile(r"\{\s*%s\s*=\s*%s\b" % (kind, ident))
        for i, line in enumerate(lines):
            if not pattern.search(line):
                continue
            current = re.search(r"map\s*=\s*(\{[^}]*\}|[^,}]+)", line)
            cur = current.group(1).strip() if current else "nil"
            print("%-14s Data.lua: %-14s learned: %-14s %s" % (key, cur, lua_map(value), line.split("--", 1)[-1].strip()))
            if not args.apply:
                break
            if current and cur.startswith("{"):
                if "Alliance" in cur or "Horde" in cur:
                    break  # faction table: leave it to a human
                # multi-destination: add the new zones to the list
                maps = [int(x) for x in re.findall(r"\d+", cur)]
                maps += [m for m in (value if isinstance(value, list) else [value]) if m not in maps]
                lines[i] = line[:current.start(1)] + lua_map(maps) + line[current.end(1):]
            elif current:
                lines[i] = line[:current.start(1)] + lua_map(value) + line[current.end(1):]
            else:
                lines[i] = re.sub(r"(\{\s*%s\s*=\s*%s)" % (kind, ident), r"\1, map = %s" % lua_map(value), line, count=1)
            changes += 1
            break
        else:
            # Auto-detected in game (by its description): add it to Data.lua
            entry = "    { %s = %s, map = %s }, -- %s\n" % (kind, ident, lua_map(value), names.get(key, "learned in game"))
            print("%-14s not in Data.lua yet: %s" % (key, entry.strip()))
            new_lines.append(entry)
    if args.apply and (changes or new_lines):
        if new_lines:
            first_end = next(i for i, l in enumerate(lines) if l.startswith("}"))
            lines[first_end:first_end] = ["\n", "    -- Learned in game (auto-detected)\n"] + new_lines
        with open(DATA_LUA, "w", encoding="utf-8", newline="") as fh:
            fh.writelines(lines)
        print("\nUpdated %d lines and added %d to Data.lua. Then use 'Forget learned destinations' in the options."
              % (changes, len(new_lines)))


def main():
    parser = argparse.ArgumentParser(description="ZonePorts maintenance tool")
    sub = parser.add_subparsers(dest="cmd", required=True)
    p_new = sub.add_parser("new", help="teleports in the game data that are not in Data.lua")
    p_new.add_argument("--ignore-all", action="store_true", help="mark all current candidates as reviewed")
    p_learned = sub.add_parser("learned", help="destinations learned in game")
    p_learned.add_argument("--sv", help="path to SavedVariables/ZonePorts.lua")
    p_learned.add_argument("--apply", action="store_true", help="write them into Data.lua")
    args = parser.parse_args()
    {"new": cmd_new, "learned": cmd_learned}[args.cmd](args)


if __name__ == "__main__":
    main()
