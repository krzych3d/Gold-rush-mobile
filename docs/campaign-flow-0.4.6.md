# Vault Wars 0.4.6 — campaign flow and faction costumes

The chronicle now opens a choice of stories, followed by one chapter page with
numbered chapter navigation. Start/replay and the previous/next arrows remain
visible while the description scrolls. Continue remembers the last story and
selects its next unlocked chapter. Completing an arc stays within that story;
it never silently starts another faction's campaign.

The result screen advances directly to the next briefing after a saved victory.
A defeat offers a fresh attempt at the same chapter. Mandatory decisions and
failed saves still block advancement. Android Back returns through the story
selection, and chapter selection remains available after the result.

## Implemented campaign changes

| Chapter | Playable rule | Illustration |
| --- | --- | --- |
| III — The Price of One Coin | Only the middle bridge is open to both armies, including purchases and free units. Existing spending debt remains. | New collapsed mint |
| IV — A Feast Without Faces | Up to four defeated ordinary enemies return next wave at 65% HP and 85% speed. Each returns once; bosses do not join this queue. The queue is shown in the HUD. | New ancestral feast hall |
| Goblins III — The Market of Lost Names | Deliver all 180 coins from a finite treasury in two 60-second attack waves. The auction AI cannot spend its coins or replenish the treasury. Emptying it is insufficient until the loot is home. | New white-root auction market |

The new goblin chapter has original PL/EN introduction, recap, briefing,
mid-mission dialogue and ending. It continues Nix's family story and connects
the tomorrow-dated signatures with the dwarven chapters. Existing completion
IDs, account schema, first-victory EXP and immutable decisions are preserved.

There are **ten playable chapters: seven dwarven and three goblin chapters**.
Elven and Voidborn campaigns are visibly marked as stories in preparation.
The proposed 40 main missions, hidden missions and grand finale are not complete.

## Character art

Three separate base elf sheets replace the shared carrier/saboteur/defender
models. White Grove Vigil has four authored outfits. Voidborn have four distinct
Black Sun roles and four separate ivory Forgotten outfits. Legacy Voidborn
loadouts resolve to Black Sun; the original IDs remain valid for old saves.

The fifteen new 1024x768 transparent sheets contain **720 authored cells**:
eight poses each for idle, walk, attack, hit, death and deposit. Carry uses the
walking cycle with the existing cargo presentation. Combat clocks and stat
tables are unchanged. Art is loaded through the existing atlas caches; there
are no per-character new nodes, shaders or particle systems.

Prompts, output paths and source/output hashes are recorded in
`art_sources/faction-refresh-2026-11-29.json`. The alpha cleanup of the Forgotten
stalker was checked in the live wardrobe on its dark background.

## Validation

- Godot 4.2.2 import and 19 automated smoke suites passed locally.
- 198 real-simulator campaign battles: three seeds and at least two winning
  strategies per chapter and seed. Boss focus uses the announced boss lane;
  escort and artifact raids also exercise route-specific strategies.
- 1892 duel records exactly match the previous baseline, including RNG-driven
  results, final vault amounts and ending waves.
- Navigation tests exercise touch dragging over real buttons, tap cancellation,
  chapter locks, saved continuation, real scene reload, defeat/retry and EXP.
- Actual rendered wardrobe, new battle maps and chapter pages inspected in
  portrait and landscape. Native clicks through story selection and the new
  goblin briefing checked at 540x960.
- No physical Android installation or phone FPS measurement was performed.

The Preview APK uses `com.krzych3d.goldrushmobile.preview` and the existing
Preview signer. It updates Preview 0.4.5 and keeps that app's progress. It can
also coexist with the original application, whose separate save is untouched.
The publisher APK remains guarded by the existing certificate pin; this change
does not replace it with a differently signed update.
