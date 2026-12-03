#!/usr/bin/env python3
"""Bake original festival gear into the existing 8x6 motion sheets.

Offline tool (Pillow + NumPy), never run by the game. Plates are drawn in code at
3x and shaded with material gradients; source art and timing are preserved. Each
role has its own fitted prop and head anchor, with pose tracking and falling gear.
"""
from __future__ import annotations

from dataclasses import dataclass
from functools import lru_cache
import argparse
import hashlib
import json
from math import cos, sin, tau
from pathlib import Path

import numpy as np
from PIL import Image, ImageChops, ImageColor, ImageDraw, ImageFilter
from numpy.lib.stride_tricks import sliding_window_view

CELL = 128
ROOT = Path(__file__).resolve().parents[1]
# Compact per-role fitting around the actual character head in the idle sheet.
# Offsets to the front of the rack/tool are local to the tracked head at rest.
@dataclass(frozen=True)
class Rig:
    outfit: str
    key: str
    face: tuple[int, int]
    hat: int
    prop: str
    offset: tuple[int, int]
    prop_size: int
    source: str = ""

    @property
    def input_name(self) -> str:
        return self.source or f"epic/animations/{self.key}_sheet.png"

    @property
    def file_name(self) -> str:
        return f"epic/skins/festival/{self.outfit}_{self.key}.webp"

RIGS = (
    Rig("brew_brigade", "dwarf_defender", (81, 32), 48, "lid", (32, 38), 59),
    Rig("brew_brigade", "dwarf_carrier", (99, 52), 43, "barrel", (-52, -5), 65),
    Rig("brew_brigade", "arcane_mage", (80, 31), 46, "kettle", (30, 21), 40),
    Rig("bog_court", "goblin_raider", (102, 47), 52, "banner", (-49, 18), 51),
    Rig("bog_court", "goblin_carrier", (87, 49), 48, "basket", (-42, 3), 59),
    Rig("bog_court", "goblin_saboteur", (100, 49), 50, "bottle", (-42, 25), 47),
    Rig("bog_court", "goblin_defender", (80, 40), 49, "lily", (-23, 37), 57),
    Rig("morel_masquerade", "elf_ranger", (74, 25), 59, "fern", (-32, 24), 55),
    Rig("morel_masquerade", "elf_carrier", (86, 27), 57, "basket", (-47, 21), 63),
    Rig("morel_masquerade", "elf_saboteur", (76, 26), 61, "bottle", (-23, 51), 44),
    Rig("morel_masquerade", "elf_defender", (66, 23), 57, "spore_shield", (34, 39), 67),
    Rig("lantern_legion", "void_stalker", (78, 40), 49, "firefly", (-43, 26), 39, "epic/skins/regalia_stalker.png"),
    Rig("lantern_legion", "void_collector", (98, 47), 45, "hutch", (-48, 1), 66, "epic/skins/regalia_collector.png"),
    Rig("lantern_legion", "void_weaver", (75, 35), 45, "firefly", (34, -1), 38, "epic/skins/regalia_weaver.png"),
    Rig("lantern_legion", "void_sentinel", (69, 32), 46, "lantern_shield", (36, 44), 59, "epic/skins/regalia_sentinel.png"),
)

RES = 3
SIZE = 80 * RES
Y, X = np.mgrid[:SIZE, :SIZE] / RES
# Fine material grain, deliberately below the object silhouette's contrast.
GRAIN = np.random.default_rng(1801).normal(0, 1.7, (SIZE, SIZE, 1))


def xy(points):
    return [(round(x * RES), round(y * RES)) for x, y in points]


def bounds(box):
    return tuple(round(coord * RES) for coord in box)


class Plate:
    def __init__(self):
        self.out = Image.new("RGBA", (SIZE, SIZE))

    def fill(self, mask, palette, lit=(30, 17), tight=48):
        high, middle, shadow = [np.array(ImageColor.getrgb(c)) for c in palette]
        depth = np.clip((Y - 5 + X * .16) / 78, 0, 1)[..., None]
        shine = np.clip(1 - np.sqrt((X - lit[0]) ** 2 + ((Y - lit[1]) * 1.2) ** 2) / tight, 0, 1)[..., None] ** 2
        flat = ((1 - depth) * middle + depth * shadow) * (1 - shine) + high * shine + GRAIN
        fill = Image.fromarray(np.uint8(np.clip(flat, 0, 255)), "RGB").convert("RGBA")
        fill.putalpha(mask)
        self.out.alpha_composite(fill)

    def poly(self, points, palette, edge="#291822", width=1.5, lit=(30, 17)):
        mask = Image.new("L", self.out.size)
        ImageDraw.Draw(mask).polygon(xy(points), fill=255)
        self.fill(mask, palette, lit)
        if width:
            self.line(points + [points[0]], edge, width)

    def ellipse(self, box, palette, edge="#291822", width=1.5, lit=(30, 17)):
        mask = Image.new("L", self.out.size)
        ImageDraw.Draw(mask).ellipse(bounds(box), fill=255)
        self.fill(mask, palette, lit)
        if width:
            ImageDraw.Draw(self.out).ellipse(bounds(box), outline=edge, width=max(1, round(width * RES)))

    def line(self, points, color, width=1.0):
        ImageDraw.Draw(self.out).line(xy(points), fill=color, width=max(1, round(width * RES)), joint="curve")

    def dot(self, x, y, radius, color):
        ImageDraw.Draw(self.out).ellipse(bounds((x-radius, y-radius, x+radius, y+radius)), fill=color)

    def rivets(self, points, colour="#ffdda6"):
        for x, y in points:
            self.dot(x, y, 2.3, "#382224")
            self.dot(x-.4, y-.5, 1.15, colour)

    def lit_eye(self, x, y, scale, colour="#eeef9c"):
        self.dot(x, y, scale, "#1c2a22")
        self.dot(x-.6, y-.6, scale*.77, colour)
        self.dot(x+scale*.23, y+scale*.05, scale*.53, "#2d2424")
        self.dot(x+scale*.16, y-scale*.27, scale*.21, "#fff8ce")


COPPER = ("#ffe1a6", "#ba7040", "#5c3229")
WOODS = ("#ecc784", "#bb8850", "#573b26")
BRASS = ("#f0d98f", "#a27a48", "#493024")
FERN = ("#d7e699", "#6e9954", "#284832")
BOG = ("#e1e9a1", "#80a644", "#273d2c")
RED = ("#ffb283", "#be503d", "#642232")
BONE = ("#fff5ce", "#dcb88a", "#795552")
PUMPKIN = ("#ffc26e", "#b26739", "#572931")
LILAC = ("#fff2ff", "#cbb5ff", "#65448c")


def stave_lines(p, top, bottom, amount=5, offset=0):
    for i in range(amount):
        x = top[0] + i * top[2] + offset
        p.line([(x, top[1]), (x - 3, (top[1]+bottom)/2), (x, bottom)], "#66452b", 1.3)
        p.line([(x+2, top[1]+2), (x-1, (top[1]+bottom)/2), (x+2, bottom-1)], "#d8a16a", .6)


def cap_brew(p):
    p.poly([(13,33),(10,22),(11,12),(21,7),(27,11),(26,27),(35,32)], COPPER)
    p.ellipse((6,7,28,15), BRASS)
    p.ellipse((11,9,24,12), ("#5b3325", "#3e2a2a", "#252027"), width=0)
    p.poly([(13,47),(16,28),(27,19),(53,18),(67,26),(70,44),(64,50),(20,51)], COPPER)
    stave_lines(p,(24,23,9),44,5)
    p.poly([(11,41),(46,44),(73,39),(75,47),(66,53),(41,56),(16,51)], BRASS)
    p.line([(15,41),(38,45),(64,44),(73,41)], "#f5c993", 1.7)
    p.ellipse((42,33,60,48), BRASS)
    p.line([(48,42),(54,39),(53,35)], "#784234", 1.5)
    p.rivets([(20,46),(35,48),(63,46),(67,29)])


def cap_frog(p):
    p.poly([(7,39),(12,27),(24,24),(36,26),(56,21),(69,29),(74,44),(64,53),(32,53),(12,47)], BOG)
    p.ellipse((14,11,37,35), BOG)
    p.ellipse((48,6,71,32), BOG, lit=(56,11))
    p.lit_eye(27,22,8)
    p.lit_eye(60,17,8)
    p.poly([(7,40),(24,41),(42,39),(62,36),(74,39),(72,45),(60,50),(34,48),(15,52)], FERN)
    p.line([(14,39),(28,42),(41,40),(61,37),(68,39)], "#f5eca5", 1.3)
    for x,y,z in [(17,33,2),(27,36,1.3),(58,29,1.9),(64,32,1),(38,30,1.3),(45,33,2)]:
        p.dot(x,y,z,"#526d39")
    p.rivets([(17,45),(47,45),(66,43)], "#eef6a5")


def cap_morel(p):
    p.poly([(4,46),(10,37),(18,28),(31,26),(39,15),(49,13),(61,19),(75,31),(78,40),(70,47),(57,49),(39,56),(16,52)], BONE)
    for x in range(10,73,4):
        y = 52 - (x-20)*.09
        p.line([(x,y-8),(x+3,y)], "#745b5c", .7)
    p.poly([(4,45),(13,28),(26,17),(39,8),(52,10),(63,15),(73,27),(78,38),(75,43),(65,45),(54,40),(42,45),(19,49)], RED, lit=(22,19))
    for x,y,r in [(16,33,3),(30,24,4.7),(47,20,3.8),(63,28,4.4),(42,33,3),(53,15,2),(25,40,2.4),(68,36,2.5)]:
        p.ellipse((x-r,y-r*.75,x+r,y+r*.75), BONE, edge="#a35243", width=.6, lit=(x,y-r))
    p.line([(14,31),(27,17),(41,10),(52,12)], "#ea9271", 1.3)


def cap_lantern(p):
    p.ellipse((29,6,48,25), BRASS)
    p.ellipse((34,10,44,21), ("#231933", "#211933", "#100e18"), width=.8)
    # Cut the core of the metal handle to read on bright and dark lanes.
    ImageDraw.Draw(p.out).ellipse(bounds((34,11,43,20)), fill=(0,0,0,0))
    p.poly([(22,24),(36,19),(51,21),(57,29),(29,31)], BRASS)
    for box in [(7,28,70,62),(13,25,66,65),(24,24,58,66)]:
        p.ellipse(box, PUMPKIN, "#5a362d", 1.4)
    p.poly([(17,35),(31,39),(25,46),(17,42)], LILAC, "#2d1935", 2.2, (21,37))
    p.poly([(39,39),(54,31),(60,41),(47,47)], LILAC, "#2d1935", 2.2, (50,35))
    p.poly([(21,51),(28,52),(31,48),(34,54),(42,54),(45,50),(50,54),(60,49),(53,59),(41,61),(27,58)], LILAC, "#302034", 1.7, (39,53))
    p.line([(13,36),(19,29),(29,27)], "#f4af72", 1.7)
    p.rivets([(13,45),(62,46),(35,23)],"#f0cc92")


def cask(p, centre_x=40, tilt=False):
    x=centre_x
    p.poly([(x-26,25),(x-22,16),(x-9,11),(x+15,13),(x+27,24),(x+29,46),(x+20,62),(x+3,68),(x-17,64),(x-27,53)], WOODS)
    stave_lines(p, (x-21,19,10),61,5)
    for y in (22,49):
        p.poly([(x-28,y),(x-12,y+6),(x+9,y+8),(x+28,y+1),(x+28,y+7),(x+11,y+15),(x-14,y+12),(x-28,y+6)], BRASS)
        p.rivets([(x-17,y+7),(x+4,y+11),(x+21,y+7)])
    p.ellipse((x-18,12,x+20,23), COPPER)
    p.line([(x-13,17),(x,14),(x+14,16)], "#ffce94", 1.4)
    if tilt:
        p.poly([(x+19,30),(x+31,34),(x+29,40),(x+20,38)], COPPER)
        p.dot(x+29,42,2.0,"#f6df92")


def lid(p):
    p.ellipse((9,11,65,68), BRASS)
    p.ellipse((12,14,61,64), WOODS)
    for x in (20,29,38,47,56):
        p.line([(x, max(17,abs(x-37)*.4+14)), (x-1,62-max(0,abs(x-37)-10)*.9)], "#74472b",1.4)
    p.poly([(14,26),(59,31),(60,37),(13,33)], COPPER)
    p.poly([(14,51),(60,45),(59,51),(16,58)], COPPER)
    p.ellipse((26,30,47,51), BRASS)
    p.ellipse((32,35,42,45), COPPER)
    p.rivets([(19,30),(53,34),(20,54),(52,50)])


def kettle(p):
    p.ellipse((18,10,58,43), BRASS)
    ImageDraw.Draw(p.out).ellipse(bounds((24,16,52,40)),fill=(0,0,0,0))
    p.poly([(14,27),(61,27),(70,35),(62,55),(55,68),(24,71),(15,61),(8,46)], COPPER)
    p.ellipse((9,20,64,33), BRASS)
    p.ellipse((16,23,56,28), ("#73432c","#402631","#241925"), width=0)
    for x,y,r in [(30,21,7),(38,14,6),(44,11,4),(48,6,2.1),(26,13,3.5)]:
        p.ellipse((x-r,y-r,x+r,y+r),BONE,"#784c46", .65, (x,y-2))
    p.rivets([(20,36),(31,39),(47,39),(57,35)])


def leaf(p, shield):
    p.poly([(35,8),(51,10),(68,21),(72,36),(70,57),(58,69),(43,72),(20,65),(10,53),(8,34),(16,20),(31,13),(41,36)], BOG if shield else FERN, "#364835", 2)
    p.line([(40,39),(58,15),(66,20)], "#c8d38b", 1.4)
    for x,y in [(13,34),(16,53),(31,64),(55,62),(65,44),(56,27),(27,21)]:
        p.line([(40,40),((x+40)/2,(y+40)/2+4),(x,y)], "#d7d99a", 1.45)
    p.poly([(38,37),(45,39),(47,45),(40,49),(35,43)], BRASS)
    p.rivets([(17,47),(56,54),(59,24)],"#ebd79a")
    if not shield:
        p.line([(47,45),(58,63),(58,74),(53,77)], "#a6834d", 4)
        p.line([(47,45),(56,62),(57,71)], "#deb479", 1.3)


def basket(p, fungus):
    p.ellipse((15,5,62,47), WOODS)
    ImageDraw.Draw(p.out).ellipse(bounds((22,11,55,43)), fill=(0,0,0,0))
    p.poly([(6,33),(69,31),(65,56),(57,67),(23,70),(13,60)], WOODS)
    for y in range(36,65,5):
        p.line([(13 if y < 59 else 22,y),(38,y+3),(64 if y < 58 else 54,y-1)], "#70492d", .8)
    for x in range(19,63,7):
        p.line([(x,34),(x-3,50),(x+1,62)], "#deaf69", 1.1)
    p.ellipse((7,27,70,40), BRASS)
    p.ellipse((14,30,62,35), ("#89633c","#68462e","#332928"), width=0)
    if fungus:
        for x,y,rad in [(19,23,9),(38,16,12),(56,25,7)]:
            p.line([(x,33),(x,y+3)], "#ffe2a7", 4)
            p.poly([(x-rad,y+4),(x-rad+3,y-3),(x,y-7),(x+rad-3,y-2),(x+rad,y+3)], RED,"#4d3534",1,(x-2,y-2))
            p.dot(x-1,y,1.5,"#ffedc5")
    else:
        p.ellipse((22,25,52,39),BOG)
        p.ellipse((22,16,33,32),BOG)
        p.ellipse((41,13,54,30),BOG)
        p.lit_eye(28,22,4)
        p.lit_eye(47,20,4)
    p.rivets([(16,34),(60,33),(31,66)],"#f2ca8b")


def vial(p, fungus):
    smoke=LILAC if fungus else BOG
    p.poly([(30,17),(47,16),(48,29),(59,40),(62,54),(55,65),(42,71),(23,66),(16,56),(20,43),(30,28)], ("#e1f3cb", "#4e8d70", "#334444"),"#303838",2)
    p.poly([(21,48),(35,49),(54,43),(57,54),(51,62),(41,66),(25,61)],smoke,"#3e5b49",1)
    for x,y,r in [(29,53,2.2),(40,58,2),(49,52,3),(35,62,1.8)]: p.dot(x,y,r,"#f9ecb4")
    p.line([(27,42),(21,53),(24,58)],"#e9ebaa",1.8)
    p.poly([(29,17),(30,9),(44,7),(49,16),(46,22),(30,22)],BRASS)
    if fungus:
        p.poly([(19,19),(24,12),(33,8),(38,4),(48,5),(54,13),(61,18),(52,22)],RED,"#5b3738",1.2)
        p.dot(41,12,2.5,"#fff2bb")


def spores(p):
    p.poly([(39,6),(56,12),(68,26),(66,52),(53,67),(37,73),(22,64),(10,47),(10,23),(24,10)], FERN,"#31433b",1.8)
    p.ellipse((13,15,65,67),BONE)
    for x,y in [(15,38),(21,21),(32,17),(49,18),(61,30),(61,49),(49,62),(31,65),(19,54)]:
        p.line([(38,40),(x,y)],"#946b53", 1.2)
    p.ellipse((25,28,53,54),RED)
    for x,y,z in [(34,36,2.5),(45,34,2),(45,44,2.3),(37,46,3)]:p.dot(x,y,z,"#ffe7ba")
    p.rivets([(38,11),(63,26),(45,68),(15,45)],"#dee2ac")


def cage(p,big):
    p.ellipse((30,5,51,25),BRASS)
    ImageDraw.Draw(p.out).ellipse(bounds((35,10,46,19)),fill=(0,0,0,0))
    p.poly([(17,28),(26,21),(54,19),(66,29),(68,56),(58,69),(23,68),(12,54)],COPPER)
    p.poly([(22,31),(31,27),(50,26),(58,31),(61,53),(53,60),(29,61),(20,53)],("#ba95ef","#b077e5","#452c66"),"#3a2841",2)
    p.line([(27,33),(25,50),(31,59)],"#f2c5ff",1.1)
    for x in (30,40,50):
        p.line([(x,26),(x-1,60)], "#7b5546", 2)
        p.line([(x-1,28),(x-2,58)], "#d08c73", .7)
    for x,y,r in [(29,44,2.5),(48,40,2.1),(41,49,1.9),(48,54,2.8)]:
        p.dot(x,y,r,"#f8ddff")
    p.rivets([(22,28),(57,27),(24,62),(56,62)],"#ffb67d")
    if big:
        p.poly([(16,35),(8,43),(10,48),(15,48),(19,42)], BRASS)
        p.poly([(64,37),(73,40),(74,49),(68,50)], BRASS)


@lru_cache(maxsize=32)
def plate(outfit, part):
    p=Plate()
    if part=="head":
        {"brew_brigade":cap_brew,"bog_court":cap_frog,"morel_masquerade":cap_morel,"lantern_legion":cap_lantern}[outfit](p)
    elif part=="lid":lid(p)
    elif part=="barrel":cask(p,tilt=True)
    elif part=="kettle":kettle(p)
    elif part in ("lily","banner","fern"):leaf(p,part=="lily")
    elif part=="basket":basket(p,outfit=="morel_masquerade")
    elif part=="bottle":vial(p,outfit=="morel_masquerade")
    elif part=="spore_shield":spores(p)
    elif part in ("firefly","hutch","lantern_shield"):cage(p,part != "firefly")
    return p.out


def subjects(im):
    alpha = np.asarray(im)[:, :, 3]
    y, x = np.where(alpha > 86)
    if len(x) < 30:
        raise ValueError("An animation row has no solid character to fit")
    return float(np.mean(x)), float(np.percentile(y, 3))


def find_head(tile, reference, face, prediction, radius):
    # Match the actual face/hood paint inside a bounded window. The broad cap
    # follows swings and bows without inheriting the bob of a trailing cape.
    hx, hy = face
    ref = np.asarray(reference).astype(np.float32)[hy-8:hy+9:2,hx-8:hx+9:2]
    mask = ref[...,3] > 100
    if np.count_nonzero(mask)<9:
        return prediction
    a = np.asarray(tile).astype(np.float32)
    px = int(np.clip(prediction[0], 10, 117))
    py = int(np.clip(prediction[1], 10, 117))
    left, right = max(8,px-radius), min(119,px+radius)
    top, bottom = max(8,py-radius), min(119,py+radius)
    patch = a[top-8:bottom+9,left-8:right+9]
    windows = sliding_window_view(patch,(17,17),axis=(0,1)).transpose(0,1,3,4,2)[:,:,::2,::2]
    pixels = windows[:,:,mask]
    template = ref[mask]
    cost = np.mean(np.abs(pixels-template),axis=(2,3))
    y, x = np.mgrid[top:bottom+1,left:right+1]
    cost += .17 * ((x-px)**2+(y-py)**2)
    iy, ix = np.unravel_index(cost.argmin(), cost.shape)
    if cost[iy,ix] > 85:
        return prediction
    return (left + int(ix), top + int(iy))


def position_plate(canvas, art, x, y, widths, angle=0, head=False):
    w = max(1, round(widths))
    asset = art.resize((w,w),Image.Resampling.LANCZOS)
    if head:
        # The crown is taller than the brow: use a permanent, face-relative
        # center, not the artwork bounding box, to avoid vibrating accessories.
        flipped = Image.new("RGBA",(w*2,w*2))
        flipped.alpha_composite(asset,(w//2,w-round(w*.52)))
        asset=flipped
    if angle:
        asset=asset.rotate(angle, resample=Image.Resampling.BICUBIC, expand=False)
    cx,cy=round(x-asset.width*0.5), round(y-asset.height*0.5)
    canvas.alpha_composite(asset,(cx,cy))


def gear_frame(base, rig, reference, row, column):
    mx, uy = subjects(base)
    base_x, base_y = subjects(reference)
    phase = tau * column / 8
    drop = min(1.0, column / 6) if row==4 else 0
    px = rig.face[0] + (mx-base_x)*.75 + 11*drop
    py = rig.face[1] + (uy-base_y)*(.80 if drop else .67)
    head = find_head(base, reference, rig.face, (px,py), 11) if drop < .53 else (px,py)
    if row==0 and column==0:
        head=rig.face  # First-card stable fitting oracle.
    head_x,head_y=head
    pitch = (-79*drop if row==4 else 3.2*sin(phase) if row in (1,2,5) else 0)
    prop_angle = -52*drop if row==4 else -5*sin(phase) if row in (1,2,5) else 0
    # On a fall the worn kit comes down with the body; shields and pouches
    # don't end up floating at their standing offsets above/below the actor.
    off_x,off_y=rig.offset
    prop_x=head_x + off_x*(1-.39*drop) - (off_y*.22*drop)
    prop_y=head_y + off_y*(1-.86*drop) + 1.65*sin(phase) * (row in (1,2,5))
    prop_y=min(prop_y,109 - rig.prop_size*.17) if drop > 0 else prop_y
    # Use a padded authoring canvas. Fit once per role, including the widest
    # attack so no frame loses a wide cap, shield, or tip to an atlas boundary.
    image=Image.new("RGBA",(256,256))
    image.alpha_composite(base,(64,64))
    prop=plate(rig.outfit, rig.prop)
    position_plate(image,prop,prop_x+64,prop_y+64,rig.prop_size*(1-.09*drop),prop_angle)
    hat=plate(rig.outfit,"head")
    # The Lantern kit is a full helmet; other hats sit above, leaving the
    # painter's original eyes/beard available instead of swapping the face.
    crown_y=head_y+(1 if rig.outfit=="lantern_legion" else -4)
    position_plate(image,hat,head_x+64,crown_y+64,rig.hat*(1-.08*drop),pitch,head=True)
    return image


def pack(rig, root):
    source=root/"assets"/rig.input_name
    atlas=Image.open(source).convert("RGBA")
    if atlas.size!=(8*CELL,6*CELL):
        raise ValueError(f"{source.name}: requires a 6-action 8-frame atlas")
    cells=[]
    original=[]
    reference=atlas.crop((0,0,CELL,CELL))
    for row in range(6):
        for column in range(8):
            base=atlas.crop((column*CELL,row*CELL,(column+1)*CELL,(row+1)*CELL))
            raw=np.asarray(base).copy()
            raw[raw[...,3]<8]=0
            base=Image.fromarray(raw)
            original.append(base)
            cells.append(gear_frame(base,rig,reference,row,column))
    extents=[cell.getchannel("A").point(lambda x: 255 if x>40 else 0).getbbox() for cell in cells]
    left,top,right,bottom=(min(e[0] for e in extents)-64,min(e[1] for e in extents)-64,
                           max(e[2] for e in extents)-64,max(e[3] for e in extents)-64)
    fit=min(.97,59/max(1,64-left,right-64),109/max(1,112-top),12/max(1,bottom-112))
    inv=1/fit
    crop=(inv,0,128-64*inv,0,inv,176-112*inv)
    output=Image.new("RGBA",(CELL*8,CELL*6))
    silhouette=[]
    for index,(cell,old) in enumerate(zip(cells,original)):
        baked=cell.transform((CELL,CELL),Image.Transform.AFFINE,crop,Image.Resampling.BICUBIC)
        # The QA report counts truly new shape at equal camera scale. Compare
        # with the original passed through that same scale, not a rescale itself.
        baseline=Image.new("RGBA",(256,256));baseline.alpha_composite(old,(64,64))
        baseline=baseline.transform((CELL,CELL),Image.Transform.AFFINE,crop,Image.Resampling.BICUBIC)
        new=np.asarray(baked)[...,3]>96
        old=np.asarray(baseline)[...,3]>96
        silhouette.append(int(np.count_nonzero(new & ~old)))
        if not new.any():
            raise ValueError(f"{rig.key}: empty authored frame")
        output.paste(baked,((index%8)*CELL,(index//8)*CELL))
    dest=root/"assets"/rig.file_name
    dest.parent.mkdir(parents=True,exist_ok=True)
    output.save(dest,format="WEBP",lossless=True,method=5)
    return {"outfit":rig.outfit,"role":rig.key,"source":source.relative_to(root).as_posix(),
            "path":dest.relative_to(root).as_posix(),"normalization":round(fit,4),
            "new_opaque_pixels_idle":min(silhouette[:8]),"new_opaque_pixels_walk":min(silhouette[8:16]),
            "source_sha256":hashlib.sha256(source.read_bytes()).hexdigest(),
            "sha256":hashlib.sha256(dest.read_bytes()).hexdigest(),"bytes":dest.stat().st_size}


def main():
    parser=argparse.ArgumentParser(description=__doc__)
    parser.add_argument("--root",type=Path,default=ROOT)
    parser.add_argument("--outfit",choices=sorted({rig.outfit for rig in RIGS}))
    args=parser.parse_args()
    root=args.root.resolve()
    entries=[]
    for rig in RIGS:
        if args.outfit and rig.outfit!=args.outfit: continue
        meta=pack(rig,root)
        entries.append(meta)
        print(f"{rig.outfit}/{rig.key}: shape +{meta['new_opaque_pixels_idle']}/+{meta['new_opaque_pixels_walk']} idle/walk pixels, {meta['bytes']} bytes",flush=True)
    if not args.outfit:
        manifest={"workflow":"Deterministic pose fitting and code-authored costume plates, no tinting or runtime overlays",
                  "packer":"ci/bake_festival_costumes.py","size":[1024,768],"actions":["idle","walk","attack","hit","death","deposit"],
                  "poses_per_action":8,"assets":entries}
        (root/"art_sources/festival-costumes.json").write_text(json.dumps(manifest,indent=2)+"\n",encoding="utf-8")
        print(f"Festival wardrobe: {len(entries)} standalone sheets, {sum(x['bytes'] for x in entries)} bytes")


if __name__=="__main__":
    main()
