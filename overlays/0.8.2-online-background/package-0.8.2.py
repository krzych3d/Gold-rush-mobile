#!/usr/bin/env python3
"""Minimal online-only overlay on the exact approved code46 Alpha AAB."""
from pathlib import Path
import copy, hashlib, struct, zipfile, sys

base, target = map(Path, sys.argv[1:3])
assert base.suffix == target.suffix == ".aab" and not target.exists()
expected = "8d10e81f0881b66a7409d61d477486750b6c54b1ebdefe6ce33f4ec116626c87"
with base.open("rb") as f: assert hashlib.file_digest(f, "sha256").hexdigest() == expected
PREFIX="assetPackInstallTime/assets/"; MANIFEST="base/manifest/AndroidManifest.xml"
U=lambda n:struct.pack("<I",n)
readu=lambda b,o:struct.unpack_from("<I",b,o)[0]
def once(b,a,c):
    assert len(a)==len(c) and b.count(a)==1,(a,b.count(a)); return b.replace(a,c,1)
def patch_bundle(m):
    c=b"versionCode\x1a\x0246\x22\x02\x08\x02\x28\x9b\x84\x84\x08\x32\x04\x3a\x02\x30\x2e"
    m=once(m,c,c.replace(b"46",b"47",1)[:-1]+b"\x2f")
    return once(m,b"versionName\x1a\x050.8.1",b"versionName\x1a\x050.8.2")
def rec(name,data):
    n=name.encode();n+=bytes((-len(n))%4)
    return U(len(n))+n+struct.pack("<QQ16sI",0,len(data),hashlib.md5(data).digest(),0)
with zipfile.ZipFile(base) as old:
    removed={PREFIX+"scripts/online_duel_lobby.gd.remap",PREFIX+"scripts/online_duel_lobby.gdc"}
    added=PREFIX+"scripts/online_duel_lobby.gd"
    assert removed<=set(old.namelist()) and added not in old.namelist()
    assert old.read(PREFIX+"scripts/online_duel_lobby.gd.remap")==b'[remap]\n\npath="res://scripts/online_duel_lobby.gdc"\n'
    entry="scripts/lan_duel_entry.gd"
    data={
        entry:Path("game/scripts/lan_duel_entry.gd").read_bytes(),
        "scripts/online_duel_lobby.gd":Path("game/scripts/online_duel_lobby.gd").read_bytes(),
        "project.binary":once(old.read(PREFIX+"project.binary"),b"0.8.1\x00",b"0.8.2\x00"),
    }
    archive=old.read(PREFIX+"assets.sparsepck")
    assert archive[:8]==b"GDPC"+U(4) and readu(archive,32)==104
    pos=108; d={}
    for _ in range(readu(archive,104)):
        start=pos; n=readu(archive,pos);pos+=4
        name=archive[pos:pos+n].rstrip(b"\0").decode();pos+=n+36
        assert name not in d;d[name]=archive[start:pos]
    assert pos==len(archive)
    for name in removed:
        d.pop(name.removeprefix(PREFIX))
    for name,raw in data.items(): d[name]=rec(name,raw)
    # Godot pack indexes need no absolute offsets for the sparse Android pack.
    sparse=archive[:104]+U(len(d))+b"".join(d.values())
    replacements={MANIFEST:patch_bundle(old.read(MANIFEST)),PREFIX+"assets.sparsepck":sparse,**{PREFIX+k:v for k,v in data.items() if PREFIX+k!=added}}
    with zipfile.ZipFile(target,"w") as new:
        for i in old.infolist():
            if i.filename not in removed:
                new.writestr(copy.copy(i),replacements.get(i.filename,old.read(i)))
        template=copy.copy(old.getinfo(PREFIX+entry));template.filename=added
        new.writestr(template,data["scripts/online_duel_lobby.gd"])
    with zipfile.ZipFile(target) as new:
        assert new.testzip() is None
        assert set(new.namelist())==set(old.namelist())-removed|{added}
        changed={n for n in set(new.namelist())&set(old.namelist()) if new.read(n)!=old.read(n)}
        assert changed==set(replacements),(changed,set(replacements))
        assert {n for n in new.namelist() if '/assets/audio/campaign/' in n} <= set(old.namelist())-changed
        assert all(new.read(n)==old.read(n) for n in new.namelist() if '/assets/audio/campaign/' in n)
        assert new.read(added)==data["scripts/online_duel_lobby.gd"]
        print("PASS ZIP, only",len(changed),"changed,",len(removed),"removed,",1,"added, all staged dialogue bytes preserved.")
with target.open("rb") as f: print("Unsigned candidate SHA256", hashlib.file_digest(f,"sha256").hexdigest())
