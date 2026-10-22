"""Release factory -- turn preset.0 ("Android", the debug TEST-ad preset) of the ISOLATED preview copy into the
sprint QA package qa065. Only three keys of preset.0 change; refuses any other file.
    python -X utf8 tools/factory/preset_qa.py build/factory/preview/src/export_presets.cfg
"""
import os
import re
import sys

path = os.path.abspath(sys.argv[1]).replace("\\", "/")
if "/build/factory/preview/src/" not in path or not path.endswith("/export_presets.cfg"):
    raise SystemExit("refusing: %s is not the isolated copy's export_presets.cfg" % path)
PACKAGE = "com.obappstudio.squishymerge.qa065"
LABEL = "Squishy Merge Sprint QA"
EXPORT_PATH = "build/squishy_merge_qa065_debug.apk"
PROTECTED = ("com.obappstudio.squishymerge", "com.obappstudio.squishymerge.qa", "com.obappstudio.squishymerge.qa060",
             "com.obappstudio.squishymerge.qa061", "com.obappstudio.squishymerge.qa062", "com.example.squishymerge")
assert PACKAGE not in PROTECTED
text = open(path, "rb").read().decode("utf-8")
start = text.index("[preset.0]")
end = text.index("[preset.1]") if "[preset.1]" in text else len(text)
block = text[start:end]
if 'name="Android"' not in block:
    raise SystemExit("preset.0 is not the 'Android' debug preset")
if not re.search(r'^package/unique_name="com\.obappstudio\.squishymerge\.qa"$', block, flags=re.M):
    raise SystemExit("preset.0 package/unique_name is not the .qa debug id -- refusing")
if not re.search(r'^exclude_filter="[^"]*tools/\*[^"]*_visual_source/\*[^"]*"$', block, flags=re.M):
    raise SystemExit("preset.0 exclude_filter does not exclude tools/* and _visual_source/* -- refusing")


def sub(pattern, repl, s):
    new, n = re.subn(pattern, repl, s, count=1, flags=re.M)
    if n != 1:
        raise SystemExit("pattern not found exactly once in preset.0: %s" % pattern)
    return new


block = sub(r'^package/unique_name="[^"]*"', 'package/unique_name="%s"' % PACKAGE, block)
block = sub(r'^package/name="[^"]*"', 'package/name="%s"' % LABEL, block)
block = sub(r'^export_path="[^"]*"', 'export_path="%s"' % EXPORT_PATH, block)
open(path, "wb").write((text[:start] + block + text[end:]).encode("utf-8"))
for line in block.splitlines():
    if line.startswith(("name=", "exclude_filter=", "export_path=", "package/unique_name=", "package/name=")):
        print("preset.0", line)
