#!/usr/bin/env python3
"""Offline packer for the twelve 8x6 hand-painted source sheets. Not run in the game.

Input: sentinel.png etc. for the violet faction sheets; namescribe_<role>.png
and eclipse_witness_<role>.png for mission rewards. Use the already packed PNGs
for a normal build. No generated frames, synthetic character painting, API calls
or per-frame upscaling here: only alpha-aware separation and registration.
"""
import argparse
import hashlib
import json
from pathlib import Path
import numpy as np
from PIL import Image

ROLES = ("sentinel", "stalker", "collector", "weaver")
OUTFITS = ("regalia", "namescribe", "eclipse_witness")
ACTIONS = ("idle", "walk", "attack", "hit", "death", "deposit")
CELL = 128
FOOT = 112


def seam(mask, middle, radius):
    """Minimum-alpha path inside a corridor, preferring the nominal grid seam."""
    h, w = mask.shape
    xlo, xhi = max(1, middle-radius), min(w-1, middle+radius+1)
    xs = np.arange(xlo, xhi)
    # Thin straps and weapon tips matter. Walk around opaque paint rather than
    # clipping a fixed square and introducing a neighbour's stray pixels.
    weights = (mask[:, xlo:xhi].astype(float)/255)**1.25 * 14
    weights += ((xs-middle)/max(radius, 1))**2 * .10
    scores = weights[0].copy()
    offsets = np.zeros_like(weights, dtype=np.int16)
    for y in range(1, h):
        padded = np.pad(scores, (1, 1), constant_values=np.inf)
        choices = np.stack((padded[:-2] + .03, padded[1:-1], padded[2:] + .03))
        best = choices.argmin(axis=0)
        offsets[y] = best-1
        scores = weights[y]+choices[best, np.arange(len(xs))]
    at = int(scores.argmin())
    result = np.empty(h, dtype=int)
    for y in reversed(range(h)):
        result[y] = xs[at]
        at += offsets[y,at]
    return result


def pack(source, destination):
    with Image.open(source) as image:
        if image.mode != "RGBA" or image.width*3 != image.height*4:
            raise ValueError(f"{source}: expected transparent 4:3 source sheet")
        pix = np.array(image)
    h,w,_ = pix.shape
    # Remove sub-visible alpha speckling left by the painting export. Leave all
    # anti-aliased visible pixels and the art's actual materials untouched.
    pix[pix[:,:,3] < 14] = 0
    alpha = pix[:,:,3]
    rh,cw=h/6,w/8
    # The artist's six action rows have slightly different gutter positions.
    rows = [0]
    for i in range(1,6):
        center=round(rh*i); band=max(2,round(rh*.13))
        yy=np.arange(center-band,center+band+1)
        costs=(alpha[yy].astype(float)/255).sum(axis=1)+np.abs(yy-center)*.40
        rows.append(int(yy[costs.argmin()]))
    rows.append(h)
    poses=[]
    for row,(y0,y1) in enumerate(zip(rows,rows[1:])):
        height=y1-y0
        bounds=[np.zeros(height,dtype=int)]
        for col in range(1,8):
            bounds.append(seam(alpha[y0:y1],round(cw*col),round(cw*.34)))
        bounds.append(np.full(height,w,dtype=int))
        for col in range(8):
            left,right=bounds[col:col+2]
            origin=int(left.min())
            xx=np.arange(origin,int(right.max()))[None,:]
            cut=pix[y0:y1,origin:int(right.max())].copy()
            cut[(xx < left[:,None]) | (xx >= right[:,None])] = 0
            ink=cut[:,:,3] >= 22
            ys,xs=np.where(ink)
            if len(xs) < 400: raise ValueError(f"Empty pose at {row},{col} in {source}")
            x0,x1=max(0,int(xs.min())-1),min(cut.shape[1],int(xs.max())+2)
            t,b=max(0,int(ys.min())-1),min(cut.shape[0],int(ys.max())+2)
            pose=Image.fromarray(cut[t:b,x0:x1])
            poses.append((row,col,pose,origin+x0,y0+t))
    # One scale for all 48 phases; no pulsating enlargements. Use a constant
    # ground plane per row rather than forcing each animated foot to the ground.
    scale=min(.64*181/cw,116/max(p[2].width for p in poses),108/max(p[2].height for p in poses))
    atlas=Image.new("RGBA",(8*CELL,6*CELL))
    for row in range(6):
        rr=poses[row*8:row*8+8]
        level=float(np.median([y+pose.height for _,_,pose,_,y in rr]))
        hashes=set()
        for _,col,pose,x,y in rr:
            iw,ih=max(1,round(pose.width*scale)),max(1,round(pose.height*scale))
            dx=round(CELL/2+(x-(col+.5)*cw)*scale)
            dy=round(FOOT+(y-level)*scale)
            dx=max(4,min(CELL-4-iw,dx))
            dy=max(3,min(CELL-5-ih,dy))
            im=pose.resize((iw,ih),Image.Resampling.LANCZOS)
            atlas.paste(im,(col*CELL+dx,row*CELL+dy))
            hashes.add(hashlib.sha256(im.tobytes()).digest())
        if len(hashes)!=8: raise ValueError(f"Repeated {ACTIONS[row]} frame in {source}")
    destination.parent.mkdir(parents=True,exist_ok=True)
    atlas.save(destination,compress_level=9)
    return {"source":source.name,"asset":"assets/epic/skins/"+destination.name,
            "source_sha256":hashlib.sha256(source.read_bytes()).hexdigest(),
            "sha256":hashlib.sha256(destination.read_bytes()).hexdigest(),
            "size":list(atlas.size),"frames":48,"bytes":destination.stat().st_size}


def main():
    parser=argparse.ArgumentParser(description=__doc__)
    parser.add_argument("sources",type=Path)
    parser.add_argument("--root",type=Path,default=Path(__file__).resolve().parents[1])
    parser.add_argument("--only",choices=OUTFITS)
    args=parser.parse_args()
    assets=[]
    for skin in OUTFITS:
        if args.only and args.only!=skin:continue
        for role in ROLES:
            src=(role if skin=="regalia" else skin+"_"+role)+".png"
            target=args.root/"assets"/"epic"/"skins"/(skin+"_"+role+".png")
            assets.append(pack(args.sources/src,target))
            print(target.name,assets[-1]["bytes"],flush=True)
    if not args.only:
        meta={"artist_tool":"OpenAI image generation","reference_identity":"assets/ui/lobby/hero_voidborn.jpg",
              "pose_references":"assets/epic/skins/sun_<role>.png (preserved)",
              "registration":"8 columns x 6 action rows, shared role scale, ground y=112, RGBA",
              "actions":list(ACTIONS),"assets":assets}
        path=args.root/"art_sources"/"voidborn-regalia-2026-12-02.json"
        path.write_text(json.dumps(meta,indent=2)+"\n",encoding="utf-8")


if __name__=="__main__":main()
