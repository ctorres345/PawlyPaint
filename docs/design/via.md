# Design decisions and Via ledger

<!-- via:ledger:start -->
```json
{
  "findings": [
    {
      "id": "VIA-assets-0a6901df",
      "status": "rejected",
      "first_seen": "2026-12-01T20:14:04",
      "screen": "assets",
      "rule": "missing",
      "severity": "high",
      "file": "build/via-puzzle-art/puzzle_garden_acorn.webp",
      "line": null,
      "issue": "Web for puzzle_garden_acorn is missing.",
      "last_seen": "2026-12-01T20:14:04",
      "run": "20261202T011210Z",
      "reason": "build/via-puzzle-art is a git-ignored preview sink; the app ships assets/pictures/garden from art_to_puzzle (20 ok).",
      "rejected_at": "2026-12-01T20:14:38"
    },
    {
      "id": "VIA-assets-0addfe6b",
      "status": "rejected",
      "first_seen": "2026-11-23T09:18:52",
      "screen": "assets",
      "rule": "asset-quality",
      "severity": "med",
      "file": "design/assets/puzzle_animals_bunny.png",
      "line": null,
      "issue": "Head-only bunny, unlike the full-body animals in the set.",
      "last_seen": "2026-11-23T09:18:52",
      "run": "20261123T141110Z",
      "reason": "Obsolete: the Gemini source was replaced by pixel_gen art in PAP-79 (fawn replaced by the elephant, cover kept as is)",
      "rejected_at": "2026-11-24T14:45:20"
    },
    {
      "id": "VIA-assets-0afa21fd",
      "status": "rejected",
      "first_seen": "2026-12-01T20:14:04",
      "screen": "assets",
      "rule": "upscale",
      "severity": "med",
      "file": "design/assets/puzzle_garden_cherry_blossom.png",
      "line": null,
      "issue": "The source is 256x256 but the largest target is 512x512, so it would be upscaled.",
      "last_seen": "2026-12-01T20:14:04",
      "run": "20261202T011210Z",
      "reason": "128px source is 16-cell pixel art at scale 8; the 2x preview is an exact nearest-neighbour double, nothing shipped is upscaled.",
      "rejected_at": "2026-12-01T20:14:38"
    },
    {
      "id": "VIA-assets-0dbf2562",
      "status": "rejected",
      "first_seen": "2026-12-01T20:14:04",
      "screen": "assets",
      "rule": "upscale",
      "severity": "med",
      "file": "design/assets/puzzle_garden_sprout.png",
      "line": null,
      "issue": "The source is 128x128 but the largest target is 256x256, so it would be upscaled.",
      "last_seen": "2026-12-01T20:14:04",
      "run": "20261202T011210Z",
      "reason": "128px source is 16-cell pixel art at scale 8; the 2x preview is an exact nearest-neighbour double, nothing shipped is upscaled.",
      "rejected_at": "2026-12-01T20:14:38"
    },
    {
      "id": "VIA-assets-0faa9c2a",
      "status": "rejected",
      "first_seen": "2026-12-01T20:14:04",
      "screen": "assets",
      "rule": "upscale",
      "severity": "med",
      "file": "design/assets/puzzle_garden_rose.png",
      "line": null,
      "issue": "The source is 384x384 but the largest target is 768x768, so it would be upscaled.",
      "last_seen": "2026-12-01T20:14:04",
      "run": "20261202T011210Z",
      "reason": "128px source is 16-cell pixel art at scale 8; the 2x preview is an exact nearest-neighbour double, nothing shipped is upscaled.",
      "rejected_at": "2026-12-01T20:14:38"
    },
    {
      "id": "VIA-assets-11f37805",
      "status": "rejected",
      "first_seen": "2026-12-01T20:14:04",
      "screen": "assets",
      "rule": "missing",
      "severity": "high",
      "file": "build/via-puzzle-art/puzzle_garden_strawberry_patch.webp",
      "line": null,
      "issue": "Web for puzzle_garden_strawberry_patch is missing.",
      "last_seen": "2026-12-01T20:14:04",
      "run": "20261202T011210Z",
      "reason": "build/via-puzzle-art is a git-ignored preview sink; the app ships assets/pictures/garden from art_to_puzzle (20 ok).",
      "rejected_at": "2026-12-01T20:14:38"
    },
    {
      "id": "VIA-assets-13066752",
      "status": "rejected",
      "first_seen": "2026-12-01T20:14:04",
      "screen": "assets",
      "rule": "upscale",
      "severity": "med",
      "file": "design/assets/puzzle_garden_birdhouse.png",
      "line": null,
      "issue": "The source is 384x384 but the largest target is 768x768, so it would be upscaled.",
      "last_seen": "2026-12-01T20:14:04",
      "run": "20261202T011210Z",
      "reason": "128px source is 16-cell pixel art at scale 8; the 2x preview is an exact nearest-neighbour double, nothing shipped is upscaled.",
      "rejected_at": "2026-12-01T20:14:38"
    },
    {
      "id": "VIA-assets-1cb4198d",
      "status": "rejected",
      "first_seen": "2026-12-01T20:14:04",
      "screen": "assets",
      "rule": "missing",
      "severity": "high",
      "file": "build/via-puzzle-art/puzzle_garden_sprout@2x.webp",
      "line": null,
      "issue": "Web for puzzle_garden_sprout is missing.",
      "last_seen": "2026-12-01T20:14:04",
      "run": "20261202T011210Z",
      "reason": "build/via-puzzle-art is a git-ignored preview sink; the app ships assets/pictures/garden from art_to_puzzle (20 ok).",
      "rejected_at": "2026-12-01T20:14:38"
    },
    {
      "id": "VIA-assets-1ccb1954",
      "status": "rejected",
      "first_seen": "2026-12-01T20:14:04",
      "screen": "assets",
      "rule": "upscale",
      "severity": "med",
      "file": "design/assets/puzzle_garden_cactus.png",
      "line": null,
      "issue": "The source is 128x128 but the largest target is 256x256, so it would be upscaled.",
      "last_seen": "2026-12-01T20:14:04",
      "run": "20261202T011210Z",
      "reason": "128px source is 16-cell pixel art at scale 8; the 2x preview is an exact nearest-neighbour double, nothing shipped is upscaled.",
      "rejected_at": "2026-12-01T20:14:38"
    },
    {
      "id": "VIA-assets-209a1cbc",
      "status": "rejected",
      "first_seen": "2026-12-01T20:14:04",
      "screen": "assets",
      "rule": "upscale",
      "severity": "med",
      "file": "design/assets/puzzle_garden_strawberry_patch.png",
      "line": null,
      "issue": "The source is 256x256 but the largest target is 512x512, so it would be upscaled.",
      "last_seen": "2026-12-01T20:14:04",
      "run": "20261202T011210Z",
      "reason": "128px source is 16-cell pixel art at scale 8; the 2x preview is an exact nearest-neighbour double, nothing shipped is upscaled.",
      "rejected_at": "2026-12-01T20:14:38"
    },
    {
      "id": "VIA-assets-20c7c229",
      "status": "rejected",
      "first_seen": "2026-12-01T20:14:04",
      "screen": "assets",
      "rule": "missing",
      "severity": "high",
      "file": "build/via-puzzle-art/puzzle_garden_mushroom_cottage@2x.webp",
      "line": null,
      "issue": "Web for puzzle_garden_mushroom_cottage is missing.",
      "last_seen": "2026-12-01T20:14:04",
      "run": "20261202T011210Z",
      "reason": "build/via-puzzle-art is a git-ignored preview sink; the app ships assets/pictures/garden from art_to_puzzle (20 ok).",
      "rejected_at": "2026-12-01T20:14:38"
    },
    {
      "id": "VIA-assets-2e8eef3c",
      "status": "rejected",
      "first_seen": "2026-12-01T20:14:04",
      "screen": "assets",
      "rule": "missing",
      "severity": "high",
      "file": "build/via-puzzle-art/puzzle_garden_sunflower@2x.webp",
      "line": null,
      "issue": "Web for puzzle_garden_sunflower is missing.",
      "last_seen": "2026-12-01T20:14:04",
      "run": "20261202T011210Z",
      "reason": "build/via-puzzle-art is a git-ignored preview sink; the app ships assets/pictures/garden from art_to_puzzle (20 ok).",
      "rejected_at": "2026-12-01T20:14:38"
    },
    {
      "id": "VIA-assets-30a722bd",
      "status": "rejected",
      "first_seen": "2026-12-01T20:14:04",
      "screen": "assets",
      "rule": "missing",
      "severity": "high",
      "file": "build/via-puzzle-art/puzzle_garden_rose.webp",
      "line": null,
      "issue": "Web for puzzle_garden_rose is missing.",
      "last_seen": "2026-12-01T20:14:04",
      "run": "20261202T011210Z",
      "reason": "build/via-puzzle-art is a git-ignored preview sink; the app ships assets/pictures/garden from art_to_puzzle (20 ok).",
      "rejected_at": "2026-12-01T20:14:38"
    },
    {
      "id": "VIA-assets-312fae65",
      "status": "rejected",
      "first_seen": "2026-12-01T20:14:04",
      "screen": "assets",
      "rule": "missing",
      "severity": "high",
      "file": "build/via-puzzle-art/puzzle_garden_cherry_blossom.webp",
      "line": null,
      "issue": "Web for puzzle_garden_cherry_blossom is missing.",
      "last_seen": "2026-12-01T20:14:04",
      "run": "20261202T011210Z",
      "reason": "build/via-puzzle-art is a git-ignored preview sink; the app ships assets/pictures/garden from art_to_puzzle (20 ok).",
      "rejected_at": "2026-12-01T20:14:38"
    },
    {
      "id": "VIA-assets-356aeaea",
      "status": "rejected",
      "first_seen": "2026-12-01T20:14:04",
      "screen": "assets",
      "rule": "missing",
      "severity": "high",
      "file": "build/via-puzzle-art/puzzle_garden_cherry_blossom@2x.webp",
      "line": null,
      "issue": "Web for puzzle_garden_cherry_blossom is missing.",
      "last_seen": "2026-12-01T20:14:04",
      "run": "20261202T011210Z",
      "reason": "build/via-puzzle-art is a git-ignored preview sink; the app ships assets/pictures/garden from art_to_puzzle (20 ok).",
      "rejected_at": "2026-12-01T20:14:38"
    },
    {
      "id": "VIA-assets-375697c1",
      "status": "rejected",
      "first_seen": "2026-11-23T09:18:52",
      "screen": "assets",
      "rule": "asset-quality",
      "severity": "low",
      "file": "design/assets/puzzle_animals_koala.png",
      "line": null,
      "issue": "Branch runs off the bottom edge.",
      "last_seen": "2026-11-23T09:18:52",
      "run": "20261123T141110Z",
      "reason": "Obsolete: the Gemini source was replaced by pixel_gen art in PAP-79 (fawn replaced by the elephant, cover kept as is)",
      "rejected_at": "2026-11-24T14:45:20"
    },
    {
      "id": "VIA-assets-38f997a1",
      "status": "rejected",
      "first_seen": "2026-12-01T20:14:04",
      "screen": "assets",
      "rule": "missing",
      "severity": "high",
      "file": "build/via-puzzle-art/puzzle_garden_carrot.webp",
      "line": null,
      "issue": "Web for puzzle_garden_carrot is missing.",
      "last_seen": "2026-12-01T20:14:04",
      "run": "20261202T011210Z",
      "reason": "build/via-puzzle-art is a git-ignored preview sink; the app ships assets/pictures/garden from art_to_puzzle (20 ok).",
      "rejected_at": "2026-12-01T20:14:38"
    },
    {
      "id": "VIA-assets-41a2a1b7",
      "status": "rejected",
      "first_seen": "2026-12-01T20:14:04",
      "screen": "assets",
      "rule": "missing",
      "severity": "high",
      "file": "build/via-puzzle-art/puzzle_garden_sunflower_fence@2x.webp",
      "line": null,
      "issue": "Web for puzzle_garden_sunflower_fence is missing.",
      "last_seen": "2026-12-01T20:14:04",
      "run": "20261202T011210Z",
      "reason": "build/via-puzzle-art is a git-ignored preview sink; the app ships assets/pictures/garden from art_to_puzzle (20 ok).",
      "rejected_at": "2026-12-01T20:14:38"
    },
    {
      "id": "VIA-assets-431b9d25",
      "status": "rejected",
      "first_seen": "2026-11-23T09:18:52",
      "screen": "assets",
      "rule": "asset-quality",
      "severity": "low",
      "file": "design/assets/puzzle_animals_frog.png",
      "line": null,
      "issue": "Front legs share the lily pad green and blend into it.",
      "last_seen": "2026-11-23T09:18:52",
      "run": "20261123T141110Z",
      "reason": "Obsolete: the Gemini source was replaced by pixel_gen art in PAP-79 (fawn replaced by the elephant, cover kept as is)",
      "rejected_at": "2026-11-24T14:45:20"
    },
    {
      "id": "VIA-assets-5541f483",
      "status": "rejected",
      "first_seen": "2026-12-01T20:14:04",
      "screen": "assets",
      "rule": "upscale",
      "severity": "med",
      "file": "design/assets/puzzle_garden_sunflower.png",
      "line": null,
      "issue": "The source is 192x192 but the largest target is 384x384, so it would be upscaled.",
      "last_seen": "2026-12-01T20:14:04",
      "run": "20261202T011210Z",
      "reason": "128px source is 16-cell pixel art at scale 8; the 2x preview is an exact nearest-neighbour double, nothing shipped is upscaled.",
      "rejected_at": "2026-12-01T20:14:38"
    },
    {
      "id": "VIA-assets-58c1c6b0",
      "status": "rejected",
      "first_seen": "2026-12-01T20:14:04",
      "screen": "assets",
      "rule": "missing",
      "severity": "high",
      "file": "build/via-puzzle-art/puzzle_garden_carrot@2x.webp",
      "line": null,
      "issue": "Web for puzzle_garden_carrot is missing.",
      "last_seen": "2026-12-01T20:14:04",
      "run": "20261202T011210Z",
      "reason": "build/via-puzzle-art is a git-ignored preview sink; the app ships assets/pictures/garden from art_to_puzzle (20 ok).",
      "rejected_at": "2026-12-01T20:14:38"
    },
    {
      "id": "VIA-assets-6199ca9f",
      "status": "rejected",
      "first_seen": "2026-11-23T09:18:52",
      "screen": "assets",
      "rule": "asset-quality",
      "severity": "low",
      "file": "design/assets/puzzle_animals_owl.png",
      "line": null,
      "issue": "Wings are asymmetric and the branch tips have no outline.",
      "last_seen": "2026-11-23T09:18:52",
      "run": "20261123T141110Z",
      "reason": "Obsolete: the Gemini source was replaced by pixel_gen art in PAP-79 (fawn replaced by the elephant, cover kept as is)",
      "rejected_at": "2026-11-24T14:45:20"
    },
    {
      "id": "VIA-assets-6500ed49",
      "status": "rejected",
      "first_seen": "2026-12-01T20:14:04",
      "screen": "assets",
      "rule": "missing",
      "severity": "high",
      "file": "build/via-puzzle-art/puzzle_garden_birdhouse.webp",
      "line": null,
      "issue": "Web for puzzle_garden_birdhouse is missing.",
      "last_seen": "2026-12-01T20:14:04",
      "run": "20261202T011210Z",
      "reason": "build/via-puzzle-art is a git-ignored preview sink; the app ships assets/pictures/garden from art_to_puzzle (20 ok).",
      "rejected_at": "2026-12-01T20:14:38"
    },
    {
      "id": "VIA-assets-66b96eae",
      "status": "rejected",
      "first_seen": "2026-12-01T20:14:04",
      "screen": "assets",
      "rule": "upscale",
      "severity": "med",
      "file": "design/assets/puzzle_garden_carrot.png",
      "line": null,
      "issue": "The source is 192x192 but the largest target is 384x384, so it would be upscaled.",
      "last_seen": "2026-12-01T20:14:04",
      "run": "20261202T011210Z",
      "reason": "128px source is 16-cell pixel art at scale 8; the 2x preview is an exact nearest-neighbour double, nothing shipped is upscaled.",
      "rejected_at": "2026-12-01T20:14:38"
    },
    {
      "id": "VIA-assets-685d4fdb",
      "status": "rejected",
      "first_seen": "2026-12-01T20:14:04",
      "screen": "assets",
      "rule": "missing",
      "severity": "high",
      "file": "build/via-puzzle-art/puzzle_garden_snail_leaf.webp",
      "line": null,
      "issue": "Web for puzzle_garden_snail_leaf is missing.",
      "last_seen": "2026-12-01T20:14:04",
      "run": "20261202T011210Z",
      "reason": "build/via-puzzle-art is a git-ignored preview sink; the app ships assets/pictures/garden from art_to_puzzle (20 ok).",
      "rejected_at": "2026-12-01T20:14:38"
    },
    {
      "id": "VIA-assets-6d6cab4f",
      "status": "rejected",
      "first_seen": "2026-12-01T20:14:04",
      "screen": "assets",
      "rule": "upscale",
      "severity": "med",
      "file": "design/assets/puzzle_garden_snail_leaf.png",
      "line": null,
      "issue": "The source is 512x512 but the largest target is 1024x1024, so it would be upscaled.",
      "last_seen": "2026-12-01T20:14:04",
      "run": "20261202T011210Z",
      "reason": "128px source is 16-cell pixel art at scale 8; the 2x preview is an exact nearest-neighbour double, nothing shipped is upscaled.",
      "rejected_at": "2026-12-01T20:14:38"
    },
    {
      "id": "VIA-assets-703e9f31",
      "status": "rejected",
      "first_seen": "2026-11-23T09:18:52",
      "screen": "assets",
      "rule": "asset-quality",
      "severity": "low",
      "file": "design/assets/puzzle_animals_fawn.png",
      "line": null,
      "issue": "Fawn stands on a grass tuft; the others float on a plain background.",
      "last_seen": "2026-11-23T09:18:52",
      "run": "20261123T141110Z",
      "reason": "Obsolete: the Gemini source was replaced by pixel_gen art in PAP-79 (fawn replaced by the elephant, cover kept as is)",
      "rejected_at": "2026-11-24T14:45:20"
    },
    {
      "id": "VIA-assets-77bf8ef3",
      "status": "rejected",
      "first_seen": "2026-12-01T20:14:04",
      "screen": "assets",
      "rule": "missing",
      "severity": "high",
      "file": "build/via-puzzle-art/puzzle_garden_watering_can@2x.webp",
      "line": null,
      "issue": "Web for puzzle_garden_watering_can is missing.",
      "last_seen": "2026-12-01T20:14:04",
      "run": "20261202T011210Z",
      "reason": "build/via-puzzle-art is a git-ignored preview sink; the app ships assets/pictures/garden from art_to_puzzle (20 ok).",
      "rejected_at": "2026-12-01T20:14:38"
    },
    {
      "id": "VIA-assets-784a88a6",
      "status": "rejected",
      "first_seen": "2026-12-01T20:14:04",
      "screen": "assets",
      "rule": "missing",
      "severity": "high",
      "file": "build/via-puzzle-art/puzzle_garden_acorn@2x.webp",
      "line": null,
      "issue": "Web for puzzle_garden_acorn is missing.",
      "last_seen": "2026-12-01T20:14:04",
      "run": "20261202T011210Z",
      "reason": "build/via-puzzle-art is a git-ignored preview sink; the app ships assets/pictures/garden from art_to_puzzle (20 ok).",
      "rejected_at": "2026-12-01T20:14:38"
    },
    {
      "id": "VIA-assets-7badf5a9",
      "status": "rejected",
      "first_seen": "2026-12-01T20:14:04",
      "screen": "assets",
      "rule": "upscale",
      "severity": "med",
      "file": "design/assets/puzzle_garden_garden_fountain.png",
      "line": null,
      "issue": "The source is 320x320 but the largest target is 640x640, so it would be upscaled.",
      "last_seen": "2026-12-01T20:14:04",
      "run": "20261202T011210Z",
      "reason": "128px source is 16-cell pixel art at scale 8; the 2x preview is an exact nearest-neighbour double, nothing shipped is upscaled.",
      "rejected_at": "2026-12-01T20:14:38"
    },
    {
      "id": "VIA-assets-7bb07bc1",
      "status": "rejected",
      "first_seen": "2026-11-23T09:18:52",
      "screen": "assets",
      "rule": "asset-quality",
      "severity": "med",
      "file": "design/assets/puzzle_animals_ladybug.png",
      "line": null,
      "issue": "Dark head with dark eyes and muted cheeks: the face is hard to read.",
      "last_seen": "2026-11-23T09:18:52",
      "run": "20261123T141110Z",
      "reason": "Obsolete: the Gemini source was replaced by pixel_gen art in PAP-79 (fawn replaced by the elephant, cover kept as is)",
      "rejected_at": "2026-11-24T14:45:20"
    },
    {
      "id": "VIA-assets-7d64f5d2",
      "status": "rejected",
      "first_seen": "2026-12-01T20:14:04",
      "screen": "assets",
      "rule": "missing",
      "severity": "high",
      "file": "build/via-puzzle-art/puzzle_garden_strawberry_patch@2x.webp",
      "line": null,
      "issue": "Web for puzzle_garden_strawberry_patch is missing.",
      "last_seen": "2026-12-01T20:14:04",
      "run": "20261202T011210Z",
      "reason": "build/via-puzzle-art is a git-ignored preview sink; the app ships assets/pictures/garden from art_to_puzzle (20 ok).",
      "rejected_at": "2026-12-01T20:14:38"
    },
    {
      "id": "VIA-assets-84301c01",
      "status": "rejected",
      "first_seen": "2026-12-01T20:14:04",
      "screen": "assets",
      "rule": "upscale",
      "severity": "med",
      "file": "design/assets/puzzle_garden_butterfly_meadow.png",
      "line": null,
      "issue": "The source is 320x320 but the largest target is 640x640, so it would be upscaled.",
      "last_seen": "2026-12-01T20:14:04",
      "run": "20261202T011210Z",
      "reason": "128px source is 16-cell pixel art at scale 8; the 2x preview is an exact nearest-neighbour double, nothing shipped is upscaled.",
      "rejected_at": "2026-12-01T20:14:38"
    },
    {
      "id": "VIA-assets-844ab35d",
      "status": "rejected",
      "first_seen": "2026-12-01T20:14:04",
      "screen": "assets",
      "rule": "missing",
      "severity": "high",
      "file": "build/via-puzzle-art/puzzle_garden_rose@2x.webp",
      "line": null,
      "issue": "Web for puzzle_garden_rose is missing.",
      "last_seen": "2026-12-01T20:14:04",
      "run": "20261202T011210Z",
      "reason": "build/via-puzzle-art is a git-ignored preview sink; the app ships assets/pictures/garden from art_to_puzzle (20 ok).",
      "rejected_at": "2026-12-01T20:14:38"
    },
    {
      "id": "VIA-assets-88c76f02",
      "status": "rejected",
      "first_seen": "2026-12-01T20:14:04",
      "screen": "assets",
      "rule": "missing",
      "severity": "high",
      "file": "build/via-puzzle-art/puzzle_garden_sunflower_fence.webp",
      "line": null,
      "issue": "Web for puzzle_garden_sunflower_fence is missing.",
      "last_seen": "2026-12-01T20:14:04",
      "run": "20261202T011210Z",
      "reason": "build/via-puzzle-art is a git-ignored preview sink; the app ships assets/pictures/garden from art_to_puzzle (20 ok).",
      "rejected_at": "2026-12-01T20:14:38"
    },
    {
      "id": "VIA-assets-89c61184",
      "status": "rejected",
      "first_seen": "2026-12-01T20:14:04",
      "screen": "assets",
      "rule": "upscale",
      "severity": "med",
      "file": "design/assets/puzzle_garden_leaf.png",
      "line": null,
      "issue": "The source is 128x128 but the largest target is 256x256, so it would be upscaled.",
      "last_seen": "2026-12-01T20:14:04",
      "run": "20261202T011210Z",
      "reason": "128px source is 16-cell pixel art at scale 8; the 2x preview is an exact nearest-neighbour double, nothing shipped is upscaled.",
      "rejected_at": "2026-12-01T20:14:38"
    },
    {
      "id": "VIA-assets-8a1ec1f2",
      "status": "rejected",
      "first_seen": "2026-12-01T20:14:04",
      "screen": "assets",
      "rule": "missing",
      "severity": "high",
      "file": "build/via-puzzle-art/puzzle_garden_tulip@2x.webp",
      "line": null,
      "issue": "Web for puzzle_garden_tulip is missing.",
      "last_seen": "2026-12-01T20:14:04",
      "run": "20261202T011210Z",
      "reason": "build/via-puzzle-art is a git-ignored preview sink; the app ships assets/pictures/garden from art_to_puzzle (20 ok).",
      "rejected_at": "2026-12-01T20:14:38"
    },
    {
      "id": "VIA-assets-9190a143",
      "status": "open",
      "first_seen": "2026-12-03T17:30:59",
      "screen": "assets",
      "rule": "extra",
      "severity": "low",
      "file": "build/via-puzzle-art/pixel_vs_grid.png",
      "line": null,
      "issue": "pixel_vs_grid.png is not in design/assets.toml.",
      "last_seen": "2026-12-16T21:40:33",
      "run": "20261217T024033Z"
    },
    {
      "id": "VIA-assets-96526e95",
      "status": "rejected",
      "first_seen": "2026-12-01T20:14:04",
      "screen": "assets",
      "rule": "missing",
      "severity": "high",
      "file": "build/via-puzzle-art/puzzle_garden_garden_fountain@2x.webp",
      "line": null,
      "issue": "Web for puzzle_garden_garden_fountain is missing.",
      "last_seen": "2026-12-01T20:14:04",
      "run": "20261202T011210Z",
      "reason": "build/via-puzzle-art is a git-ignored preview sink; the app ships assets/pictures/garden from art_to_puzzle (20 ok).",
      "rejected_at": "2026-12-01T20:14:38"
    },
    {
      "id": "VIA-assets-96a45acf",
      "status": "rejected",
      "first_seen": "2026-12-01T20:14:04",
      "screen": "assets",
      "rule": "missing",
      "severity": "high",
      "file": "build/via-puzzle-art/puzzle_garden_leaf@2x.webp",
      "line": null,
      "issue": "Web for puzzle_garden_leaf is missing.",
      "last_seen": "2026-12-01T20:14:04",
      "run": "20261202T011210Z",
      "reason": "build/via-puzzle-art is a git-ignored preview sink; the app ships assets/pictures/garden from art_to_puzzle (20 ok).",
      "rejected_at": "2026-12-01T20:14:38"
    },
    {
      "id": "VIA-assets-9c3e7fb8",
      "status": "rejected",
      "first_seen": "2026-12-01T20:14:04",
      "screen": "assets",
      "rule": "upscale",
      "severity": "med",
      "file": "design/assets/puzzle_garden_apple_tree.png",
      "line": null,
      "issue": "The source is 256x256 but the largest target is 512x512, so it would be upscaled.",
      "last_seen": "2026-12-01T20:14:04",
      "run": "20261202T011210Z",
      "reason": "128px source is 16-cell pixel art at scale 8; the 2x preview is an exact nearest-neighbour double, nothing shipped is upscaled.",
      "rejected_at": "2026-12-01T20:14:38"
    },
    {
      "id": "VIA-assets-9e4f54fa",
      "status": "rejected",
      "first_seen": "2026-12-01T20:14:04",
      "screen": "assets",
      "rule": "missing",
      "severity": "high",
      "file": "build/via-puzzle-art/puzzle_garden_mushroom_cottage.webp",
      "line": null,
      "issue": "Web for puzzle_garden_mushroom_cottage is missing.",
      "last_seen": "2026-12-01T20:14:04",
      "run": "20261202T011210Z",
      "reason": "build/via-puzzle-art is a git-ignored preview sink; the app ships assets/pictures/garden from art_to_puzzle (20 ok).",
      "rejected_at": "2026-12-01T20:14:38"
    },
    {
      "id": "VIA-assets-a2e07957",
      "status": "rejected",
      "first_seen": "2026-12-01T20:14:04",
      "screen": "assets",
      "rule": "upscale",
      "severity": "med",
      "file": "design/assets/puzzle_garden_garden_gate.png",
      "line": null,
      "issue": "The source is 640x640 but the largest target is 1280x1280, so it would be upscaled.",
      "last_seen": "2026-12-01T20:14:04",
      "run": "20261202T011210Z",
      "reason": "128px source is 16-cell pixel art at scale 8; the 2x preview is an exact nearest-neighbour double, nothing shipped is upscaled.",
      "rejected_at": "2026-12-01T20:14:38"
    },
    {
      "id": "VIA-assets-a44cd45a",
      "status": "rejected",
      "first_seen": "2026-12-01T20:14:04",
      "screen": "assets",
      "rule": "missing",
      "severity": "high",
      "file": "build/via-puzzle-art/puzzle_garden_garden_gate.webp",
      "line": null,
      "issue": "Web for puzzle_garden_garden_gate is missing.",
      "last_seen": "2026-12-01T20:14:04",
      "run": "20261202T011210Z",
      "reason": "build/via-puzzle-art is a git-ignored preview sink; the app ships assets/pictures/garden from art_to_puzzle (20 ok).",
      "rejected_at": "2026-12-01T20:14:38"
    },
    {
      "id": "VIA-assets-a7a84e2e",
      "status": "rejected",
      "first_seen": "2026-12-01T20:14:04",
      "screen": "assets",
      "rule": "missing",
      "severity": "high",
      "file": "build/via-puzzle-art/puzzle_garden_garden_fountain.webp",
      "line": null,
      "issue": "Web for puzzle_garden_garden_fountain is missing.",
      "last_seen": "2026-12-01T20:14:04",
      "run": "20261202T011210Z",
      "reason": "build/via-puzzle-art is a git-ignored preview sink; the app ships assets/pictures/garden from art_to_puzzle (20 ok).",
      "rejected_at": "2026-12-01T20:14:38"
    },
    {
      "id": "VIA-assets-ad847935",
      "status": "rejected",
      "first_seen": "2026-12-01T20:14:04",
      "screen": "assets",
      "rule": "missing",
      "severity": "high",
      "file": "build/via-puzzle-art/puzzle_garden_tree_house@2x.webp",
      "line": null,
      "issue": "Web for puzzle_garden_tree_house is missing.",
      "last_seen": "2026-12-01T20:14:04",
      "run": "20261202T011210Z",
      "reason": "build/via-puzzle-art is a git-ignored preview sink; the app ships assets/pictures/garden from art_to_puzzle (20 ok).",
      "rejected_at": "2026-12-01T20:14:38"
    },
    {
      "id": "VIA-assets-af19917b",
      "status": "rejected",
      "first_seen": "2026-12-01T20:14:04",
      "screen": "assets",
      "rule": "missing",
      "severity": "high",
      "file": "build/via-puzzle-art/puzzle_garden_apple_tree@2x.webp",
      "line": null,
      "issue": "Web for puzzle_garden_apple_tree is missing.",
      "last_seen": "2026-12-01T20:14:04",
      "run": "20261202T011210Z",
      "reason": "build/via-puzzle-art is a git-ignored preview sink; the app ships assets/pictures/garden from art_to_puzzle (20 ok).",
      "rejected_at": "2026-12-01T20:14:38"
    },
    {
      "id": "VIA-assets-b1a1d115",
      "status": "rejected",
      "first_seen": "2026-12-01T20:14:04",
      "screen": "assets",
      "rule": "upscale",
      "severity": "med",
      "file": "design/assets/puzzle_garden_mushroom_cottage.png",
      "line": null,
      "issue": "The source is 640x640 but the largest target is 1280x1280, so it would be upscaled.",
      "last_seen": "2026-12-01T20:14:04",
      "run": "20261202T011210Z",
      "reason": "128px source is 16-cell pixel art at scale 8; the 2x preview is an exact nearest-neighbour double, nothing shipped is upscaled.",
      "rejected_at": "2026-12-01T20:14:38"
    },
    {
      "id": "VIA-assets-b336f381",
      "status": "rejected",
      "first_seen": "2026-12-01T20:14:04",
      "screen": "assets",
      "rule": "missing",
      "severity": "high",
      "file": "build/via-puzzle-art/puzzle_garden_apple_tree.webp",
      "line": null,
      "issue": "Web for puzzle_garden_apple_tree is missing.",
      "last_seen": "2026-12-01T20:14:04",
      "run": "20261202T011210Z",
      "reason": "build/via-puzzle-art is a git-ignored preview sink; the app ships assets/pictures/garden from art_to_puzzle (20 ok).",
      "rejected_at": "2026-12-01T20:14:38"
    },
    {
      "id": "VIA-assets-b614e36a",
      "status": "rejected",
      "first_seen": "2026-12-01T20:14:04",
      "screen": "assets",
      "rule": "missing",
      "severity": "high",
      "file": "build/via-puzzle-art/puzzle_garden_birdhouse@2x.webp",
      "line": null,
      "issue": "Web for puzzle_garden_birdhouse is missing.",
      "last_seen": "2026-12-01T20:14:04",
      "run": "20261202T011210Z",
      "reason": "build/via-puzzle-art is a git-ignored preview sink; the app ships assets/pictures/garden from art_to_puzzle (20 ok).",
      "rejected_at": "2026-12-01T20:14:38"
    },
    {
      "id": "VIA-assets-b7831643",
      "status": "rejected",
      "first_seen": "2026-12-01T20:14:04",
      "screen": "assets",
      "rule": "upscale",
      "severity": "med",
      "file": "design/assets/puzzle_garden_tulip.png",
      "line": null,
      "issue": "The source is 128x128 but the largest target is 256x256, so it would be upscaled.",
      "last_seen": "2026-12-01T20:14:04",
      "run": "20261202T011210Z",
      "reason": "128px source is 16-cell pixel art at scale 8; the 2x preview is an exact nearest-neighbour double, nothing shipped is upscaled.",
      "rejected_at": "2026-12-01T20:14:38"
    },
    {
      "id": "VIA-assets-bc8374bc",
      "status": "rejected",
      "first_seen": "2026-12-01T20:14:04",
      "screen": "assets",
      "rule": "missing",
      "severity": "high",
      "file": "build/via-puzzle-art/puzzle_garden_butterfly_meadow@2x.webp",
      "line": null,
      "issue": "Web for puzzle_garden_butterfly_meadow is missing.",
      "last_seen": "2026-12-01T20:14:04",
      "run": "20261202T011210Z",
      "reason": "build/via-puzzle-art is a git-ignored preview sink; the app ships assets/pictures/garden from art_to_puzzle (20 ok).",
      "rejected_at": "2026-12-01T20:14:38"
    },
    {
      "id": "VIA-assets-bfe6d1a6",
      "status": "rejected",
      "first_seen": "2026-12-01T20:14:04",
      "screen": "assets",
      "rule": "upscale",
      "severity": "med",
      "file": "design/assets/puzzle_garden_watering_can.png",
      "line": null,
      "issue": "The source is 192x192 but the largest target is 384x384, so it would be upscaled.",
      "last_seen": "2026-12-01T20:14:04",
      "run": "20261202T011210Z",
      "reason": "128px source is 16-cell pixel art at scale 8; the 2x preview is an exact nearest-neighbour double, nothing shipped is upscaled.",
      "rejected_at": "2026-12-01T20:14:38"
    },
    {
      "id": "VIA-assets-c06783c7",
      "status": "rejected",
      "first_seen": "2026-11-23T09:18:52",
      "screen": "assets",
      "rule": "asset-quality",
      "severity": "med",
      "file": "design/assets/puzzle_animals_turtle.png",
      "line": null,
      "issue": "Possibly five limbs.",
      "last_seen": "2026-11-23T09:18:52",
      "run": "20261123T141110Z",
      "reason": "Obsolete: the Gemini source was replaced by pixel_gen art in PAP-79 (fawn replaced by the elephant, cover kept as is)",
      "rejected_at": "2026-11-24T14:45:20"
    },
    {
      "id": "VIA-assets-c0aef200",
      "status": "rejected",
      "first_seen": "2026-12-01T20:14:04",
      "screen": "assets",
      "rule": "missing",
      "severity": "high",
      "file": "build/via-puzzle-art/puzzle_garden_garden_gate@2x.webp",
      "line": null,
      "issue": "Web for puzzle_garden_garden_gate is missing.",
      "last_seen": "2026-12-01T20:14:04",
      "run": "20261202T011210Z",
      "reason": "build/via-puzzle-art is a git-ignored preview sink; the app ships assets/pictures/garden from art_to_puzzle (20 ok).",
      "rejected_at": "2026-12-01T20:14:38"
    },
    {
      "id": "VIA-assets-c26fab08",
      "status": "rejected",
      "first_seen": "2026-12-01T20:14:04",
      "screen": "assets",
      "rule": "missing",
      "severity": "high",
      "file": "build/via-puzzle-art/puzzle_garden_butterfly_meadow.webp",
      "line": null,
      "issue": "Web for puzzle_garden_butterfly_meadow is missing.",
      "last_seen": "2026-12-01T20:14:04",
      "run": "20261202T011210Z",
      "reason": "build/via-puzzle-art is a git-ignored preview sink; the app ships assets/pictures/garden from art_to_puzzle (20 ok).",
      "rejected_at": "2026-12-01T20:14:38"
    },
    {
      "id": "VIA-assets-c3ec5e1a",
      "status": "rejected",
      "first_seen": "2026-12-01T20:14:04",
      "screen": "assets",
      "rule": "upscale",
      "severity": "med",
      "file": "design/assets/puzzle_garden_acorn.png",
      "line": null,
      "issue": "The source is 128x128 but the largest target is 256x256, so it would be upscaled.",
      "last_seen": "2026-12-01T20:14:04",
      "run": "20261202T011210Z",
      "reason": "128px source is 16-cell pixel art at scale 8; the 2x preview is an exact nearest-neighbour double, nothing shipped is upscaled.",
      "rejected_at": "2026-12-01T20:14:38"
    },
    {
      "id": "VIA-assets-c6c49aca",
      "status": "rejected",
      "first_seen": "2026-12-01T20:14:04",
      "screen": "assets",
      "rule": "missing",
      "severity": "high",
      "file": "build/via-puzzle-art/puzzle_garden_cactus@2x.webp",
      "line": null,
      "issue": "Web for puzzle_garden_cactus is missing.",
      "last_seen": "2026-12-01T20:14:04",
      "run": "20261202T011210Z",
      "reason": "build/via-puzzle-art is a git-ignored preview sink; the app ships assets/pictures/garden from art_to_puzzle (20 ok).",
      "rejected_at": "2026-12-01T20:14:38"
    },
    {
      "id": "VIA-assets-c772960c",
      "status": "rejected",
      "first_seen": "2026-11-23T09:18:52",
      "screen": "assets",
      "rule": "converter-fidelity",
      "severity": "high",
      "file": "design/assets/puzzle_animals_bunny.png",
      "line": null,
      "issue": "Easy 16x16 conversions lose key detail: bunny body merges into the background, ladybug spots and chick eye vanish, fish face is gone. Gemini drew them at about 32-40 px, so the shrink to 16 drops features.",
      "last_seen": "2026-11-23T09:18:52",
      "run": "20261123T141110Z",
      "reason": "Obsolete: the Gemini source was replaced by pixel_gen art in PAP-79 (fawn replaced by the elephant, cover kept as is)",
      "rejected_at": "2026-11-24T14:45:20"
    },
    {
      "id": "VIA-assets-c951add8",
      "status": "rejected",
      "first_seen": "2026-11-23T09:18:52",
      "screen": "assets",
      "rule": "asset-quality",
      "severity": "med",
      "file": "design/assets/puzzle_animals_snail.png",
      "line": null,
      "issue": "Eye-stalk tips float above the head with background between.",
      "last_seen": "2026-11-23T09:18:52",
      "run": "20261123T141110Z",
      "reason": "Obsolete: the Gemini source was replaced by pixel_gen art in PAP-79 (fawn replaced by the elephant, cover kept as is)",
      "rejected_at": "2026-11-24T14:45:20"
    },
    {
      "id": "VIA-assets-cee73eee",
      "status": "rejected",
      "first_seen": "2026-11-23T09:18:52",
      "screen": "assets",
      "rule": "asset-quality",
      "severity": "high",
      "file": "design/assets/course_animals_cover.png",
      "line": null,
      "issue": "Green key patches stay inside the keyed cutout around the fox (enclosed areas and off-key greens survive the key-out); checked on a keyed preview.",
      "last_seen": "2026-11-23T09:18:52",
      "run": "20261123T141110Z",
      "reason": "Obsolete: the Gemini source was replaced by pixel_gen art in PAP-79 (fawn replaced by the elephant, cover kept as is)",
      "rejected_at": "2026-11-24T14:45:20"
    },
    {
      "id": "VIA-assets-cee73eee-2",
      "status": "rejected",
      "first_seen": "2026-11-23T09:18:52",
      "screen": "assets",
      "rule": "asset-quality",
      "severity": "low",
      "file": "design/assets/course_animals_cover.png",
      "line": null,
      "issue": "Panda mouth reads as two nostrils or a frown.",
      "last_seen": "2026-11-23T09:18:52",
      "run": "20261123T141110Z",
      "reason": "Obsolete: the Gemini source was replaced by pixel_gen art in PAP-79 (fawn replaced by the elephant, cover kept as is)",
      "rejected_at": "2026-11-24T14:45:20"
    },
    {
      "id": "VIA-assets-d05524e3",
      "status": "rejected",
      "first_seen": "2026-12-01T20:14:04",
      "screen": "assets",
      "rule": "missing",
      "severity": "high",
      "file": "build/via-puzzle-art/puzzle_garden_leaf.webp",
      "line": null,
      "issue": "Web for puzzle_garden_leaf is missing.",
      "last_seen": "2026-12-01T20:14:04",
      "run": "20261202T011210Z",
      "reason": "build/via-puzzle-art is a git-ignored preview sink; the app ships assets/pictures/garden from art_to_puzzle (20 ok).",
      "rejected_at": "2026-12-01T20:14:38"
    },
    {
      "id": "VIA-assets-d21014d9",
      "status": "rejected",
      "first_seen": "2026-12-01T20:14:04",
      "screen": "assets",
      "rule": "missing",
      "severity": "high",
      "file": "build/via-puzzle-art/puzzle_garden_tree_house.webp",
      "line": null,
      "issue": "Web for puzzle_garden_tree_house is missing.",
      "last_seen": "2026-12-01T20:14:04",
      "run": "20261202T011210Z",
      "reason": "build/via-puzzle-art is a git-ignored preview sink; the app ships assets/pictures/garden from art_to_puzzle (20 ok).",
      "rejected_at": "2026-12-01T20:14:38"
    },
    {
      "id": "VIA-assets-e02658a0",
      "status": "rejected",
      "first_seen": "2026-12-01T20:14:04",
      "screen": "assets",
      "rule": "missing",
      "severity": "high",
      "file": "build/via-puzzle-art/puzzle_garden_sprout.webp",
      "line": null,
      "issue": "Web for puzzle_garden_sprout is missing.",
      "last_seen": "2026-12-01T20:14:04",
      "run": "20261202T011210Z",
      "reason": "build/via-puzzle-art is a git-ignored preview sink; the app ships assets/pictures/garden from art_to_puzzle (20 ok).",
      "rejected_at": "2026-12-01T20:14:38"
    },
    {
      "id": "VIA-assets-e1874fa1",
      "status": "rejected",
      "first_seen": "2026-11-23T09:18:52",
      "screen": "assets",
      "rule": "asset-quality",
      "severity": "low",
      "file": "design/assets/puzzle_animals_hedgehog.png",
      "line": null,
      "issue": "Left foot lacks the top outline the other feet have.",
      "last_seen": "2026-11-23T09:18:52",
      "run": "20261123T141110Z",
      "reason": "Obsolete: the Gemini source was replaced by pixel_gen art in PAP-79 (fawn replaced by the elephant, cover kept as is)",
      "rejected_at": "2026-11-24T14:45:20"
    },
    {
      "id": "VIA-assets-e99222d8",
      "status": "rejected",
      "first_seen": "2026-12-01T20:14:04",
      "screen": "assets",
      "rule": "missing",
      "severity": "high",
      "file": "build/via-puzzle-art/puzzle_garden_sunflower.webp",
      "line": null,
      "issue": "Web for puzzle_garden_sunflower is missing.",
      "last_seen": "2026-12-01T20:14:04",
      "run": "20261202T011210Z",
      "reason": "build/via-puzzle-art is a git-ignored preview sink; the app ships assets/pictures/garden from art_to_puzzle (20 ok).",
      "rejected_at": "2026-12-01T20:14:38"
    },
    {
      "id": "VIA-assets-f2dcecb3",
      "status": "rejected",
      "first_seen": "2026-12-01T20:14:04",
      "screen": "assets",
      "rule": "missing",
      "severity": "high",
      "file": "build/via-puzzle-art/puzzle_garden_snail_leaf@2x.webp",
      "line": null,
      "issue": "Web for puzzle_garden_snail_leaf is missing.",
      "last_seen": "2026-12-01T20:14:04",
      "run": "20261202T011210Z",
      "reason": "build/via-puzzle-art is a git-ignored preview sink; the app ships assets/pictures/garden from art_to_puzzle (20 ok).",
      "rejected_at": "2026-12-01T20:14:38"
    },
    {
      "id": "VIA-assets-f6bd5ad7",
      "status": "rejected",
      "first_seen": "2026-12-01T20:14:04",
      "screen": "assets",
      "rule": "upscale",
      "severity": "med",
      "file": "design/assets/puzzle_garden_tree_house.png",
      "line": null,
      "issue": "The source is 640x640 but the largest target is 1280x1280, so it would be upscaled.",
      "last_seen": "2026-12-01T20:14:04",
      "run": "20261202T011210Z",
      "reason": "128px source is 16-cell pixel art at scale 8; the 2x preview is an exact nearest-neighbour double, nothing shipped is upscaled.",
      "rejected_at": "2026-12-01T20:14:38"
    },
    {
      "id": "VIA-assets-f6c18f76",
      "status": "rejected",
      "first_seen": "2026-12-01T20:14:04",
      "screen": "assets",
      "rule": "missing",
      "severity": "high",
      "file": "build/via-puzzle-art/puzzle_garden_watering_can.webp",
      "line": null,
      "issue": "Web for puzzle_garden_watering_can is missing.",
      "last_seen": "2026-12-01T20:14:04",
      "run": "20261202T011210Z",
      "reason": "build/via-puzzle-art is a git-ignored preview sink; the app ships assets/pictures/garden from art_to_puzzle (20 ok).",
      "rejected_at": "2026-12-01T20:14:38"
    },
    {
      "id": "VIA-assets-f7e22bb5",
      "status": "rejected",
      "first_seen": "2026-12-01T20:14:04",
      "screen": "assets",
      "rule": "upscale",
      "severity": "med",
      "file": "design/assets/puzzle_garden_sunflower_fence.png",
      "line": null,
      "issue": "The source is 512x512 but the largest target is 1024x1024, so it would be upscaled.",
      "last_seen": "2026-12-01T20:14:04",
      "run": "20261202T011210Z",
      "reason": "128px source is 16-cell pixel art at scale 8; the 2x preview is an exact nearest-neighbour double, nothing shipped is upscaled.",
      "rejected_at": "2026-12-01T20:14:38"
    },
    {
      "id": "VIA-assets-f9015d37",
      "status": "rejected",
      "first_seen": "2026-12-01T20:14:04",
      "screen": "assets",
      "rule": "missing",
      "severity": "high",
      "file": "build/via-puzzle-art/puzzle_garden_cactus.webp",
      "line": null,
      "issue": "Web for puzzle_garden_cactus is missing.",
      "last_seen": "2026-12-01T20:14:04",
      "run": "20261202T011210Z",
      "reason": "build/via-puzzle-art is a git-ignored preview sink; the app ships assets/pictures/garden from art_to_puzzle (20 ok).",
      "rejected_at": "2026-12-01T20:14:38"
    },
    {
      "id": "VIA-assets-fc4ac4f6",
      "status": "rejected",
      "first_seen": "2026-12-01T20:14:04",
      "screen": "assets",
      "rule": "missing",
      "severity": "high",
      "file": "build/via-puzzle-art/puzzle_garden_tulip.webp",
      "line": null,
      "issue": "Web for puzzle_garden_tulip is missing.",
      "last_seen": "2026-12-01T20:14:04",
      "run": "20261202T011210Z",
      "reason": "build/via-puzzle-art is a git-ignored preview sink; the app ships assets/pictures/garden from art_to_puzzle (20 ok).",
      "rejected_at": "2026-12-01T20:14:38"
    },
    {
      "id": "VIA-badges-35bfaa7f",
      "status": "fixed",
      "first_seen": "2026-11-19T01:03:54",
      "screen": "badges",
      "rule": "rainbow-medal-flat",
      "severity": "low",
      "file": "lib/ui/theme/paw_widgets.dart",
      "line": 375,
      "issue": "A chosen rainbow title would show a flat beige medal on the nameplate instead of the rainbow ring.",
      "last_seen": "2026-11-19T01:03:54",
      "run": "20261119T060321Z",
      "fixed_in": "20261206T195841Z"
    },
    {
      "id": "VIA-badges-82d5e463",
      "status": "fixed",
      "first_seen": "2026-11-18T19:04:51",
      "screen": "badges",
      "rule": "badge-progress",
      "severity": "low",
      "file": "lib/ui/badges_screen.dart",
      "line": 227,
      "issue": "Locked badges show no progress counter and tier names are plain text.",
      "last_seen": "2026-11-18T19:04:51",
      "run": "20261118T234807Z",
      "fixed_in": "20261119T034952Z"
    },
    {
      "id": "VIA-badges-a8faa03e",
      "status": "fixed",
      "first_seen": "2026-11-19T01:03:54",
      "screen": "badges",
      "rule": "spec-nameplate-caption",
      "severity": "low",
      "file": "lib/ui/badges_screen.dart",
      "line": 54,
      "issue": "Prototype caption mentions multiplayer; the app says \"Your nameplate. It shows on Home.\" because multiplayer does not exist yet.",
      "last_seen": "2026-11-19T01:03:54",
      "run": "20261119T060321Z",
      "fixed_in": "20261206T195841Z"
    },
    {
      "id": "VIA-badges-adeeb7fd",
      "status": "new",
      "first_seen": "2026-12-17T01:42:39",
      "screen": "badges",
      "rule": "title-list-alignment",
      "severity": "low",
      "file": "lib/ui/badges_screen.dart",
      "line": 1,
      "issue": "Selected title row aligns unlock text differently; nav bar overlaps rows.",
      "last_seen": "2026-12-17T02:03:02",
      "run": "20261217T063657Z"
    },
    {
      "id": "VIA-badges-db3fe00a",
      "status": "fixed",
      "first_seen": "2026-11-19T01:03:54",
      "screen": "badges",
      "rule": "spec-combo-count-format",
      "severity": "low",
      "file": "lib/ui/badges_screen.dart",
      "line": 458,
      "issue": "Prototype shows Sort combo as \"x72 / x60\" with her best above target; the app shows \"30 / 30\" capped, with no x prefix.",
      "last_seen": "2026-11-19T01:03:54",
      "run": "20261119T060321Z",
      "fixed_in": "20261206T195841Z"
    },
    {
      "id": "VIA-badges-f2ac400e",
      "status": "fixed",
      "first_seen": "2026-11-19T01:03:54",
      "screen": "badges",
      "rule": "gold-frame-contrast",
      "severity": "low",
      "file": "lib/ui/theme/tokens.dart",
      "line": 94,
      "issue": "Light-theme gold medal frame #C48F12 on surface is 2.84:1, under 3:1 for non-text. The tier label beside it (#7D5A00, 6.2:1) carries the meaning, and the frame is the prototype --gold token.",
      "last_seen": "2026-11-19T01:03:54",
      "run": "20261119T060321Z",
      "fixed_in": "20261206T195841Z"
    },
    {
      "id": "VIA-badges-fc5dea80",
      "status": "fixed",
      "first_seen": "2026-11-18T22:50:09",
      "screen": "badges",
      "rule": "nameplate-not-tappable",
      "severity": "low",
      "file": "lib/ui/badges_screen.dart",
      "line": 58,
      "issue": "The nameplate pill on Badges does nothing when tapped; only the Name button edits.",
      "last_seen": "2026-11-18T22:50:09",
      "run": "20261119T034952Z",
      "fixed_in": "20261119T060321Z"
    },
    {
      "id": "VIA-catcafe-course-5688ea84",
      "status": "rejected",
      "first_seen": "2026-12-03T10:38:59",
      "screen": "catcafe-course",
      "rule": "dark-selected-segment-contrast",
      "severity": "med",
      "file": "lib/ui/theme/paw_widgets.dart",
      "line": 787,
      "issue": "In dark mode the selected Paint segment (raised #4a3b35) is close to its track, weaker than the light mode selection.",
      "last_seen": "2026-12-03T10:38:59",
      "run": "20261203T153415Z",
      "reason": "PAP-106 set the dark raised token for the selected segment deliberately",
      "rejected_at": "2026-12-03T10:39:33"
    },
    {
      "id": "VIA-catcafe-course-60306904",
      "status": "fixed",
      "first_seen": "2026-12-03T10:38:59",
      "screen": "catcafe-course",
      "rule": "tea-party-style-mismatch",
      "severity": "med",
      "file": "lib/data/art/catcafe.dart",
      "line": 63,
      "issue": "The Tea Party tile (Extreme) is still the older lineless shape art: pale pastels with no dark outline, so the cream cat and tablecloth fade into the pink background next to 19 outlined pixel art tiles.",
      "last_seen": "2026-12-03T10:38:59",
      "run": "20261203T153415Z",
      "ticket": "PAP-114",
      "fixed_in": "20261203T171600Z"
    },
    {
      "id": "VIA-catcafe-course-6c1784b5",
      "status": "rejected",
      "first_seen": "2026-12-03T10:38:59",
      "screen": "catcafe-course",
      "rule": "spec-picture-tile-border",
      "severity": "med",
      "file": "lib/ui/theme/tokens.dart",
      "line": 111,
      "issue": "Picture tile border: the spec says --outline = #e7d7c7 light, #4a3b35 dark; the theme now has #e7d7c7 light, #5e4c44 dark.",
      "last_seen": "2026-12-03T10:38:59",
      "run": "20261203T153415Z",
      "reason": "PAP-106 darkened-surface work changed the dark outline to #5e4c44 on purpose; the PAP-82 spec predates it",
      "rejected_at": "2026-12-03T10:39:33"
    },
    {
      "id": "VIA-catcafe-course-806238af",
      "status": "fixed",
      "first_seen": "2026-12-03T10:38:59",
      "screen": "catcafe-course",
      "rule": "header-scrolls-away",
      "severity": "med",
      "file": "lib/ui/course_screen.dart",
      "line": 53,
      "issue": "Scrolled to Hard and Extreme, the header with Back, title and star count scrolls off, and tiles pass under the status bar with only a light blur.",
      "last_seen": "2026-12-03T10:38:59",
      "run": "20261203T153415Z",
      "ticket": "PAP-115",
      "fixed_in": "20261207T020124Z"
    },
    {
      "id": "VIA-catcafe-course-eb869ea2",
      "status": "rejected",
      "first_seen": "2026-12-03T10:38:59",
      "screen": "catcafe-course",
      "rule": "tile-art-touches-edge",
      "severity": "low",
      "file": "design/assets.toml",
      "line": 1,
      "issue": "Some picked pictures run to the tile edge, so the rounded mask trims outline cells (Paw Latte mug, Milk Time bowl, Yarn Ball kitten, Calico).",
      "last_seen": "2026-12-03T10:38:59",
      "run": "20261203T153415Z",
      "reason": "Cesar picked these pictures on the converted previews; framing is accepted as-is",
      "rejected_at": "2026-12-03T10:39:33"
    },
    {
      "id": "VIA-catch-up-summary-c7b9b25c",
      "status": "new",
      "first_seen": "2026-11-18T17:37:35",
      "screen": "catch-up-summary",
      "rule": "dialog-style-mismatch",
      "severity": "low",
      "file": "lib/ui/unlock_ui.dart",
      "line": 116,
      "issue": "The welcome-back summary (PAP-41 AlertDialog) and the new celebration card look different: tint, title weight, button width.",
      "last_seen": "2026-11-18T17:54:40",
      "run": "20261118T223303Z"
    },
    {
      "id": "VIA-christmas-course-3cb0028e",
      "status": "open",
      "first_seen": "2026-12-03T22:21:07",
      "screen": "christmas-course",
      "rule": "so-dark-segment-contrast",
      "severity": "med",
      "file": "lib/ui/course_screen.dart",
      "line": null,
      "issue": "In dark mode the active Paint segment is close in value to its track (pre-existing, every course).",
      "last_seen": "2026-12-03T23:11:51",
      "run": "20261204T040937Z",
      "ticket": "PAP-121"
    },
    {
      "id": "VIA-christmas-course-976ae685",
      "status": "rejected",
      "first_seen": "2026-12-03T22:21:07",
      "screen": "christmas-course",
      "rule": "course-header-scrolls-away",
      "severity": "med",
      "file": "lib/ui/course_screen.dart",
      "line": null,
      "issue": "Scrolled to Hard and Extreme, the header scrolls off and tiles pass under the status bar with only a light blur (all courses, pre-existing; PAP-112).",
      "last_seen": "2026-12-03T23:11:51",
      "run": "20261204T040937Z",
      "reason": "Duplicate: already tracked in PAP-112.",
      "rejected_at": "2026-12-03T22:38:15"
    },
    {
      "id": "VIA-christmas-course-bbe1c38e",
      "status": "open",
      "first_seen": "2026-12-03T22:21:07",
      "screen": "christmas-course",
      "rule": "so-dark-card-surface",
      "severity": "med",
      "file": "lib/ui/course_screen.dart",
      "line": null,
      "issue": "In dark mode the card fill is close to the page background, so dark-background tiles sink in (pre-existing, every course).",
      "last_seen": "2026-12-03T23:11:51",
      "run": "20261204T040937Z",
      "ticket": "PAP-121"
    },
    {
      "id": "VIA-classics-course-84d92596",
      "status": "new",
      "first_seen": "2026-12-03T13:13:00",
      "screen": "classics-course",
      "rule": "scroll-under-status-bar",
      "severity": "med",
      "file": "lib/ui/course_screen.dart",
      "line": 53,
      "issue": "Scrolled down, the Easy header and tiles pass under the status bar with only a light blur (all courses, pre-existing; PAP-112).",
      "last_seen": "2026-12-03T13:13:00",
      "run": "20261203T180907Z",
      "ticket": "PAP-112"
    },
    {
      "id": "VIA-completion-12e93899",
      "status": "open",
      "first_seen": "2026-12-16T22:08:06",
      "screen": "completion",
      "rule": "primary-button-below-fold",
      "severity": "med",
      "file": "lib/ui/completion_sheet.dart",
      "line": null,
      "issue": "On small phones the completion sheet scrolls: the frame picker and the main button sit below the fold.",
      "last_seen": "2026-12-17T03:24:11",
      "run": "20261217T082142Z"
    },
    {
      "id": "VIA-completion-eea9255a",
      "status": "fixed",
      "first_seen": "2026-12-17T01:42:39",
      "screen": "completion",
      "rule": "secret-cards-height",
      "severity": "low",
      "file": "lib/ui/completion_sheet.dart",
      "line": 248,
      "issue": "Two secret cards take much of the finish sheet height.",
      "last_seen": "2026-12-17T02:03:02",
      "run": "20261217T063657Z",
      "fixed_in": "20261217T082142Z"
    },
    {
      "id": "VIA-completion-sheet-56b8f47f",
      "status": "new",
      "first_seen": "2026-11-18T15:42:45",
      "screen": "completion-sheet",
      "rule": "locked-tile-no-marker",
      "severity": "low",
      "file": "lib/ui/frame_picker.dart",
      "line": 211,
      "issue": "After tapping a locked frame, its tile shows no mark linking it to the hint below.",
      "last_seen": "2026-11-18T15:42:45",
      "run": "20261118T204245Z"
    },
    {
      "id": "VIA-completion-sheet-7a4daff4",
      "status": "open",
      "first_seen": "2026-11-18T14:12:34",
      "screen": "completion-sheet",
      "rule": "mascot-contrast",
      "severity": "low",
      "file": "lib/ui/completion_sheet.dart",
      "line": 46,
      "issue": "White Mochi has little contrast on the pale sheet (unchanged from main).",
      "last_seen": "2026-11-18T15:42:45",
      "run": "20261118T204245Z"
    },
    {
      "id": "VIA-completion-sheet-b8d5f5eb",
      "status": "open",
      "first_seen": "2026-11-18T14:12:34",
      "screen": "completion-sheet",
      "rule": "save-low-emphasis",
      "severity": "low",
      "file": "lib/ui/picture_export.dart",
      "line": 207,
      "issue": "Save to Photos is a plain text button (unchanged from main).",
      "last_seen": "2026-11-18T15:42:45",
      "run": "20261118T204245Z"
    },
    {
      "id": "VIA-completion-sheet-ca163f7b",
      "status": "new",
      "first_seen": "2026-11-18T15:42:45",
      "screen": "completion-sheet",
      "rule": "secret-frame-label",
      "severity": "low",
      "file": "lib/logic/photo_frames.dart",
      "line": 28,
      "issue": "The hidden frame is labelled \"Secret\", which reads like a placeholder next to Wood or Lace.",
      "last_seen": "2026-11-18T15:42:45",
      "run": "20261118T204245Z"
    },
    {
      "id": "VIA-completion-sheet-d2363e50",
      "status": "open",
      "first_seen": "2026-11-18T14:12:34",
      "screen": "completion-sheet",
      "rule": "hint-shifts-buttons",
      "severity": "low",
      "file": "lib/ui/frame_picker.dart",
      "line": 150,
      "issue": "The unlock hint appearing pushes Save to Photos and the main button down (animated by AnimatedSize).",
      "last_seen": "2026-11-18T15:42:45",
      "run": "20261118T204245Z"
    },
    {
      "id": "VIA-completion-sheet-e71bc830",
      "status": "fixed",
      "first_seen": "2026-11-18T14:12:34",
      "screen": "completion-sheet",
      "rule": "frame-preview",
      "severity": "med",
      "file": "lib/ui/completion_sheet.dart",
      "line": 56,
      "issue": "Picking a frame changes only the tile outline; the picture preview above (and the gallery viewer, lib/ui/gallery_screen.dart:172) still shows no frame, so she sees the frame only in Photos.",
      "last_seen": "2026-11-18T14:12:34",
      "run": "20261118T190747Z",
      "fixed_in": "20261118T195952Z"
    },
    {
      "id": "VIA-course-2e3f0ddc",
      "status": "fixed",
      "first_seen": "2026-12-05T11:28:07",
      "screen": "course",
      "rule": "locked-level-double-lock",
      "severity": "low",
      "file": "lib/ui/course_screen.dart",
      "line": 236,
      "issue": "A locked difficulty shows a Locked chip with a lock and a second lock icon in the dashed card right below it. Pre-existing.",
      "last_seen": "2026-12-05T11:28:07",
      "run": "20261205T162433Z",
      "fixed_in": "20261206T004248Z"
    },
    {
      "id": "VIA-course-49ab48ad",
      "status": "fixed",
      "first_seen": "2026-12-05T11:28:07",
      "screen": "course",
      "rule": "segmented-selected-contrast-dark",
      "severity": "low",
      "file": "lib/ui/theme/paw_widgets.dart",
      "line": 779,
      "issue": "In dark mode the selected Paint/Sort pill is a slightly lighter brown on the track, so the pill shape barely reads; the pink label and icon still mark the selection. Pre-existing shared component.",
      "last_seen": "2026-12-05T11:28:07",
      "run": "20261205T162433Z",
      "fixed_in": "20261206T004248Z"
    },
    {
      "id": "VIA-course-57f9c3be",
      "status": "fixed",
      "first_seen": "2026-12-05T11:28:07",
      "screen": "course",
      "rule": "sort-tab-icon",
      "severity": "low",
      "file": "lib/ui/course_screen.dart",
      "line": 88,
      "issue": "Swap arrows may not say 'sort' to young players. Out of PAP-133 scope.",
      "last_seen": "2026-12-06T01:52:09",
      "run": "20261206T065006Z",
      "fixed_in": "20261206T195841Z"
    },
    {
      "id": "VIA-course-65d0d4fb",
      "status": "fixed",
      "first_seen": "2026-11-18T22:50:09",
      "screen": "course",
      "rule": "filled-star-contrast",
      "severity": "med",
      "file": "lib/ui/theme/tokens.dart",
      "line": 87,
      "issue": "Light-theme star #E0A21B on surface #FFFDF9 is about 2.25:1, under the 3:1 non-text minimum. Still present; PAP-63 owns it.",
      "last_seen": "2026-12-06T01:52:09",
      "run": "20261206T065006Z",
      "ticket": "PAP-63",
      "fixed_in": "20261206T195841Z"
    },
    {
      "id": "VIA-course-70c78701",
      "status": "fixed",
      "first_seen": "2026-11-18T19:04:51",
      "screen": "course",
      "rule": "empty-star-contrast",
      "severity": "med",
      "file": "lib/ui/course_screen.dart",
      "line": 321,
      "issue": "Unearned stars used the outline color and almost vanished on dark tiles.",
      "last_seen": "2026-11-18T19:04:51",
      "run": "20261118T234807Z",
      "fixed_in": "20261119T002037Z"
    },
    {
      "id": "VIA-course-941196d2",
      "status": "fixed",
      "first_seen": "2026-12-05T11:28:07",
      "screen": "course",
      "rule": "mystery-cards-lock-state",
      "severity": "low",
      "file": "lib/ui/course_screen.dart",
      "line": 157,
      "issue": "On a fresh install cards 2-5 are locked (isPuzzleUnlocked opens them one by one) but look like the open first card apart from its border; only the semantics label says locked. Pre-existing, not from this change.",
      "last_seen": "2026-12-05T11:28:07",
      "run": "20261205T162433Z",
      "fixed_in": "20261206T004248Z"
    },
    {
      "id": "VIA-course-a4ceab64",
      "status": "fixed",
      "first_seen": "2026-12-05T12:24:54",
      "screen": "course",
      "rule": "play-next-card-neutral",
      "severity": "low",
      "file": "lib/ui/course_screen.dart",
      "line": 343,
      "issue": "The Play next card's inner box and '?' are neutral like the locked cards; it relies on the accent ring and accent label. Argon sees it too. Pre-existing; not in PAP-133's criteria.",
      "last_seen": "2026-12-06T01:52:09",
      "run": "20261206T065006Z",
      "fixed_in": "20261206T195841Z"
    },
    {
      "id": "VIA-course-ab103da4",
      "status": "fixed",
      "first_seen": "2026-12-05T12:24:54",
      "screen": "course",
      "rule": "level-chip-format-and-hard-contrast",
      "severity": "low",
      "file": "lib/ui/course_screen.dart",
      "line": 211,
      "issue": "Argon suggests a terser level chip ('5 / 5 · star 15 / 15'). Fractions are now one 'a / b' format (PAP-133); the remaining prose part is a wording choice.",
      "last_seen": "2026-12-06T01:52:09",
      "run": "20261206T065006Z",
      "fixed_in": "20261206T195841Z"
    },
    {
      "id": "VIA-course-bfeff287",
      "status": "fixed",
      "first_seen": "2026-12-05T12:24:54",
      "screen": "course",
      "rule": "locked-chip-loud",
      "severity": "low",
      "file": "lib/ui/course_screen.dart",
      "line": 214,
      "issue": "The header 'Locked' chip uses ink on surface, louder than the grayed difficulty sticker. PAP-133 kept it as the one lock cue (criterion 5). Argon's claim that the locked labels miss 4.5:1 is wrong: muted on tint is checked at 4.5:1 or more by test/course_polish_test.dart.",
      "last_seen": "2026-12-06T01:52:09",
      "run": "20261206T065006Z",
      "fixed_in": "20261206T195841Z"
    },
    {
      "id": "VIA-course-covers-85e58908",
      "status": "rejected",
      "first_seen": "2026-12-15T12:16:48",
      "screen": "course-covers",
      "rule": "course-name-overlap",
      "severity": "med",
      "file": "assets/art/courses/gardening.png",
      "line": null,
      "issue": "Gardening may be confused with the existing Garden course.",
      "last_seen": "2026-12-15T12:16:48",
      "run": "20261215T171414Z",
      "reason": "Course names belong to PAP-103, and the cover keeps Garden's tulips and watering can out.",
      "rejected_at": "2026-12-15T21:11:27"
    },
    {
      "id": "VIA-course-dc07034a",
      "status": "fixed",
      "first_seen": "2026-12-05T11:28:07",
      "screen": "course",
      "rule": "fraction-spacing",
      "severity": "low",
      "file": "lib/ui/course_screen.dart",
      "line": 207,
      "issue": "Counters mix '0/5' (level chip) with '0 / 120' and '0 / 3'. Pre-existing. The back-button part of this item is wrong: it is a standard 48dp BackButton.",
      "last_seen": "2026-12-05T11:28:07",
      "run": "20261205T162433Z",
      "fixed_in": "20261206T004248Z"
    },
    {
      "id": "VIA-course-f4145d0d",
      "status": "fixed",
      "first_seen": "2026-12-05T19:45:55",
      "screen": "course",
      "rule": "segmented-dark-fill",
      "severity": "low",
      "file": "lib/ui/theme/paw_widgets.dart",
      "line": 818,
      "issue": "In dark mode the selected pill's fill (raised #4A3B35) is close to the track (tint #372B26); the 1.5 px accent ring and accent label carry the selection. These are the ticket's verified values (criterion 1, chosen after two Argon passes); a brighter fill would be a new ticket.",
      "last_seen": "2026-12-06T01:52:09",
      "run": "20261206T065006Z",
      "fixed_in": "20261206T195841Z"
    },
    {
      "id": "VIA-course-jungle-9da9fe4d",
      "status": "new",
      "first_seen": "2026-12-16T10:26:07",
      "screen": "course-jungle",
      "rule": "palette-consistency",
      "severity": "med",
      "file": "design/assets.toml",
      "line": null,
      "issue": "Easy and Medium use saturated backgrounds and outlines; Hard and Extreme are softer and partly lineless.",
      "last_seen": "2026-12-16T10:26:07",
      "run": "20261216T152305Z"
    },
    {
      "id": "VIA-course-jungle-a9b8843d",
      "status": "new",
      "first_seen": "2026-12-16T10:26:07",
      "screen": "course-jungle",
      "rule": "sprite-defects",
      "severity": "med",
      "file": "design/assets.toml",
      "line": null,
      "issue": "Stray red pixels on the banana, hollow-looking elephant ears, plain snake, owl merging with the moon, a pale patch on the waterfall.",
      "last_seen": "2026-12-16T10:26:07",
      "run": "20261216T152305Z"
    },
    {
      "id": "VIA-course-jungle-cad8c3b2",
      "status": "new",
      "first_seen": "2026-12-16T10:26:07",
      "screen": "course-jungle",
      "rule": "subject-repeats",
      "severity": "med",
      "file": "design/assets.toml",
      "line": null,
      "issue": "Frog, toucan, elephant and tiger each appear twice (face at Easy/Medium, scene later); red panda is not a jungle animal.",
      "last_seen": "2026-12-16T10:26:07",
      "run": "20261216T152305Z"
    },
    {
      "id": "VIA-course-retro-353f7953",
      "status": "new",
      "first_seen": "2026-12-16T11:55:56",
      "screen": "course-retro",
      "rule": "retro-art-flat-blocks",
      "severity": "low",
      "file": "design/assets/puzzle_retro_arcade_hall.png",
      "line": null,
      "issue": "Arcade Hall screens and the Home Computer screen are large flat blocks at 40x40.",
      "last_seen": "2026-12-16T11:55:56",
      "run": "20261216T165031Z"
    },
    {
      "id": "VIA-course-retro-93c2cae6",
      "status": "new",
      "first_seen": "2026-12-16T11:55:56",
      "screen": "course-retro",
      "rule": "retro-art-space-level",
      "severity": "med",
      "file": "design/assets/puzzle_retro_space_level.png",
      "line": null,
      "issue": "Space Level (extreme) is a ringed planet with a bump on its left edge and a mostly flat background, so it reads as a planet rather than a level.",
      "last_seen": "2026-12-16T11:55:56",
      "run": "20261216T165031Z"
    },
    {
      "id": "VIA-course-retro-941e6a02",
      "status": "new",
      "first_seen": "2026-12-16T11:55:56",
      "screen": "course-retro",
      "rule": "retro-art-duplicate-tv",
      "severity": "med",
      "file": "design/assets/puzzle_retro_game_room.png",
      "line": null,
      "issue": "Game Room (extreme) is another CRT TV, close to Old TV Set (hard), and reads as a TV more than a room.",
      "last_seen": "2026-12-16T11:55:56",
      "run": "20261216T165031Z"
    },
    {
      "id": "VIA-course-retro-ca95a578",
      "status": "new",
      "first_seen": "2026-12-16T11:55:56",
      "screen": "course-retro",
      "rule": "retro-art-sprite-cues",
      "severity": "med",
      "file": "design/assets/puzzle_retro_cartridge.png",
      "line": null,
      "issue": "Game Cartridge (easy) lacks cartridge cues and can read as a framed square; Joystick has a dark nub on the ball.",
      "last_seen": "2026-12-16T11:55:56",
      "run": "20261216T165031Z"
    },
    {
      "id": "VIA-course-seaworld-618b17ce",
      "status": "open",
      "first_seen": "2026-12-15T11:19:57",
      "screen": "course-seaworld",
      "rule": "header-warm-on-cool",
      "severity": "med",
      "file": "lib/ui/course_screen.dart",
      "line": 133,
      "issue": "The Paint/Sort track and star pill keep warm beige/brown surfaces on the first cool (blue) course header tint.",
      "last_seen": "2026-12-15T11:30:53",
      "run": "20261215T162819Z"
    },
    {
      "id": "VIA-finish-sheet-1f1f0fbf",
      "status": "open",
      "first_seen": "2026-12-04T22:49:06",
      "screen": "finish-sheet",
      "rule": "stats-off-center",
      "severity": "low",
      "file": "lib/ui/completion_sheet.dart",
      "line": 116,
      "issue": "Stats use spaceEvenly with different label widths, so the middle stat sits slightly off the centre axis (pre-existing).",
      "last_seen": "2026-12-06T17:43:40",
      "run": "20261206T224126Z"
    },
    {
      "id": "VIA-finish-sheet-ac5f9a53",
      "status": "fixed",
      "first_seen": "2026-12-04T22:49:06",
      "screen": "finish-sheet",
      "rule": "best-score-chip-contrast",
      "severity": "med",
      "file": "lib/ui/completion_sheet.dart",
      "line": 100,
      "issue": "The 'New best score' chip uses the default chip label color on tertiaryContainer, so its text and trophy icon are low contrast, worst in dark mode (pre-existing, not changed by PAP-124).",
      "last_seen": "2026-12-04T22:49:06",
      "run": "20261205T034637Z",
      "fixed_in": "20261205T035440Z"
    },
    {
      "id": "VIA-finish-sheet-ca6ba1f1",
      "status": "open",
      "first_seen": "2026-12-04T22:49:06",
      "screen": "finish-sheet",
      "rule": "locked-frames-faint",
      "severity": "low",
      "file": "lib/ui/frame_picker.dart",
      "line": null,
      "issue": "Locked frame thumbnails are faint in light mode and 'Save to Photos' is a bare text button (pre-existing).",
      "last_seen": "2026-12-06T17:43:40",
      "run": "20261206T224126Z"
    },
    {
      "id": "VIA-finish-sheet-d62a6b7a",
      "status": "rejected",
      "first_seen": "2026-12-04T22:49:06",
      "screen": "finish-sheet",
      "rule": "mochi-pose-style",
      "severity": "med",
      "file": "assets/art/mochi/trophy.png",
      "line": null,
      "issue": "The trophy and stopwatch poses differ in line weight and shading. Both are Cesar's supplied Mochi art, used as-is.",
      "last_seen": "2026-12-04T22:54:40",
      "run": "20261205T035440Z",
      "reason": "Cesar's supplied Mochi art is used unchanged (Cesar, 2026-12-04)",
      "rejected_at": "2026-12-04T23:19:28"
    },
    {
      "id": "VIA-finish-sheet-da55eace",
      "status": "open",
      "first_seen": "2026-12-04T22:49:06",
      "screen": "finish-sheet",
      "rule": "best-score-chip-looks-tappable",
      "severity": "low",
      "file": "lib/ui/completion_sheet.dart",
      "line": 107,
      "issue": "The 'New best score' chip has a filled, shadowed button-like look (pre-existing).",
      "last_seen": "2026-12-06T17:43:40",
      "run": "20261206T224126Z"
    },
    {
      "id": "VIA-gallery-8dbee3aa",
      "status": "rejected",
      "first_seen": "2026-12-02T14:16:53",
      "screen": "gallery",
      "rule": "section-pill-course-colour",
      "severity": "low",
      "file": "lib/ui/gallery_screen.dart",
      "line": 125,
      "issue": "Gallery section pills are pink for every course, like the active filter chip, not the course colour (pre-existing).",
      "last_seen": "2026-12-02T14:24:08",
      "run": "20261202T191108Z",
      "reason": "the pink sticker style is deliberate",
      "rejected_at": "2026-12-02T14:51:57"
    },
    {
      "id": "VIA-gallery-e3d229d0",
      "status": "fixed",
      "first_seen": "2026-12-02T14:16:53",
      "screen": "gallery",
      "rule": "header-title-alignment",
      "severity": "low",
      "file": "lib/ui/gallery_screen.dart",
      "line": 74,
      "issue": "Gallery centres its title on a flat app bar; course screens left-align it in a tinted rounded header (pre-existing).",
      "last_seen": "2026-12-02T14:24:08",
      "run": "20261202T191108Z",
      "ticket": "PAP-107",
      "fixed_in": "20261206T195841Z"
    },
    {
      "id": "VIA-gallery-fdbb613c",
      "status": "fixed",
      "first_seen": "2026-11-18T19:04:51",
      "screen": "gallery",
      "rule": "gallery-footer-copy",
      "severity": "low",
      "file": "lib/ui/gallery_screen.dart",
      "line": 150,
      "issue": "Footer said gray tiles are unfinished pictures, but they are grouped in one ? tile.",
      "last_seen": "2026-11-18T19:04:51",
      "run": "20261118T234807Z",
      "fixed_in": "20261119T002037Z"
    },
    {
      "id": "VIA-garden-course-0baaeed4",
      "status": "fixed",
      "first_seen": "2026-12-01T20:14:04",
      "screen": "garden-course",
      "rule": "thumb-gap-dark",
      "severity": "low",
      "file": "lib/ui/gem_style.dart",
      "line": 274,
      "issue": "Finished small-grid tiles show the dark tile surface between cells in dark mode, so Easy and Medium look noisy (pre-existing, all courses).",
      "last_seen": "2026-12-01T20:14:04",
      "run": "20261202T011210Z",
      "ticket": "PAP-105",
      "fixed_in": "20261202T191108Z"
    },
    {
      "id": "VIA-garden-course-13964b51",
      "status": "rejected",
      "first_seen": "2026-12-01T20:14:04",
      "screen": "garden-course",
      "rule": "art-garden-gate-contrast",
      "severity": "med",
      "file": "design/assets/puzzle_garden_garden_gate.png",
      "line": null,
      "issue": "Green gate in a green hedge: the subject barely stands out.",
      "last_seen": "2026-12-01T20:14:04",
      "run": "20261202T011210Z",
      "reason": "Cesar picked this picture for PAP-80; kept as approved.",
      "rejected_at": "2026-12-01T20:14:38"
    },
    {
      "id": "VIA-garden-course-241a65df",
      "status": "rejected",
      "first_seen": "2026-12-01T20:14:04",
      "screen": "garden-course",
      "rule": "art-tree-house-scale",
      "severity": "low",
      "file": "design/assets/puzzle_garden_tree_house.png",
      "line": null,
      "issue": "The house is a few pixels wide and reads like the Medium birdhouse.",
      "last_seen": "2026-12-01T20:14:04",
      "run": "20261202T011210Z",
      "reason": "Cesar picked this picture for PAP-80; kept as approved.",
      "rejected_at": "2026-12-01T20:14:38"
    },
    {
      "id": "VIA-garden-course-24ad7015",
      "status": "new",
      "first_seen": "2026-12-02T14:16:53",
      "screen": "garden-course",
      "rule": "pale-thumb-edge",
      "severity": "low",
      "file": "lib/ui/course_screen.dart",
      "line": 347,
      "issue": "Finished thumbs with very pale backgrounds (carrot, birdhouse, cookie jar) lose their rounded edge on the light card (pre-existing).",
      "last_seen": "2026-12-02T14:24:08",
      "run": "20261202T191108Z",
      "ticket": "PAP-109"
    },
    {
      "id": "VIA-garden-course-832f81a4",
      "status": "rejected",
      "first_seen": "2026-12-01T20:14:04",
      "screen": "garden-course",
      "rule": "art-sprout-readability",
      "severity": "med",
      "file": "design/assets/puzzle_garden_sprout.png",
      "line": null,
      "issue": "Sprout shows hollow brown outline loops above the pot and reads as a scribble.",
      "last_seen": "2026-12-01T20:14:04",
      "run": "20261202T011210Z",
      "reason": "Cesar picked this picture for PAP-80; kept as approved.",
      "rejected_at": "2026-12-01T20:14:38"
    },
    {
      "id": "VIA-garden-course-b1c11295",
      "status": "fixed",
      "first_seen": "2026-12-01T20:14:04",
      "screen": "garden-course",
      "rule": "thumb-gap-by-grid",
      "severity": "low",
      "file": "lib/ui/gem_style.dart",
      "line": 274,
      "issue": "Finished Easy and Medium tiles show cell gaps; Hard and Extreme do not (cw > 4 rule, pre-existing).",
      "last_seen": "2026-12-01T20:14:04",
      "run": "20261202T011210Z",
      "ticket": "PAP-105",
      "fixed_in": "20261202T191108Z"
    },
    {
      "id": "VIA-garden-course-be01a4e6",
      "status": "rejected",
      "first_seen": "2026-12-01T20:14:04",
      "screen": "garden-course",
      "rule": "art-apple-tree-readability",
      "severity": "med",
      "file": "design/assets/puzzle_garden_apple_tree.png",
      "line": null,
      "issue": "Apple tree is a flat neon-green disc; the apples read as red blocks.",
      "last_seen": "2026-12-01T20:14:04",
      "run": "20261202T011210Z",
      "reason": "Cesar picked this picture for PAP-80; kept as approved.",
      "rejected_at": "2026-12-01T20:14:38"
    },
    {
      "id": "VIA-garden-course-efe12d15",
      "status": "rejected",
      "first_seen": "2026-12-01T20:14:04",
      "screen": "garden-course",
      "rule": "art-strawberry-patch-readability",
      "severity": "med",
      "file": "design/assets/puzzle_garden_strawberry_patch.png",
      "line": null,
      "issue": "Strawberry patch reads as a red and green tangle; the fence is cut at both edges.",
      "last_seen": "2026-12-01T20:14:04",
      "run": "20261202T011210Z",
      "reason": "Cesar picked this picture for PAP-80; kept as approved.",
      "rejected_at": "2026-12-01T20:14:38"
    },
    {
      "id": "VIA-garden-course-fd9bcf49",
      "status": "rejected",
      "first_seen": "2026-12-01T20:14:04",
      "screen": "garden-course",
      "rule": "art-style-hard-vs-extreme",
      "severity": "med",
      "file": "design/assets/puzzle_garden_garden_gate.png",
      "line": null,
      "issue": "Hard art is flat and saturated; Extreme art is soft with many shades, so the two sections read as different sets.",
      "last_seen": "2026-12-01T20:14:04",
      "run": "20261202T011210Z",
      "reason": "Cesar picked this picture for PAP-80; kept as approved.",
      "rejected_at": "2026-12-01T20:14:38"
    },
    {
      "id": "VIA-home-0028738d",
      "status": "fixed",
      "first_seen": "2026-12-03T10:12:43",
      "screen": "home",
      "rule": "blocky-world-generic-cover",
      "severity": "med",
      "file": "lib/ui/theme/paw_widgets.dart",
      "line": null,
      "issue": "Blocky World still shows the shared Mochi face as its cover, like Virtual Stage and K-Pop Stage, so the three fan courses look alike on Home.",
      "last_seen": "2026-12-03T23:11:51",
      "run": "20261204T040937Z",
      "ticket": "PAP-113",
      "fixed_in": "20261204T052832Z"
    },
    {
      "id": "VIA-home-0f256219",
      "status": "fixed",
      "first_seen": "2026-11-23T03:02:44",
      "screen": "home",
      "rule": "star-counter-format",
      "severity": "low",
      "file": "lib/ui/home_screen.dart",
      "line": 192,
      "issue": "Star counters mix '0/120' and '42 / 1080', and locked courses show a star icon with have/need while open ones show none.",
      "last_seen": "2026-12-06T01:52:09",
      "run": "20261206T065006Z",
      "fixed_in": "20261206T195841Z"
    },
    {
      "id": "VIA-home-11c0cf1d",
      "status": "fixed",
      "first_seen": "2026-12-03T22:21:07",
      "screen": "home",
      "rule": "so-course-label-margin",
      "severity": "med",
      "file": "lib/ui/home_screen.dart",
      "line": 910,
      "issue": "The \"Cozy Christmas\" label is wider than its ring and sits about 5 px from the screen edge when the row is scrolled to it.",
      "last_seen": "2026-12-04T19:37:36",
      "run": "20261205T003646Z",
      "ticket": "PAP-120",
      "fixed_in": "20261206T004226Z"
    },
    {
      "id": "VIA-home-1ae165fd",
      "status": "fixed",
      "first_seen": "2026-12-15T12:16:48",
      "screen": "home",
      "rule": "cover-fills-bubble",
      "severity": "med",
      "file": "assets/art/courses/seaworld.png",
      "line": null,
      "issue": "Sea World is wide and fills the bubble edge to edge, so the lock badge sits on the scallop shell.",
      "last_seen": "2026-12-15T12:16:48",
      "run": "20261215T171414Z",
      "fixed_in": "20261216T021226Z"
    },
    {
      "id": "VIA-home-1cffbe82",
      "status": "fixed",
      "first_seen": "2026-11-22T12:09:36",
      "screen": "home",
      "rule": "dismiss-motion",
      "severity": "low",
      "file": "lib/ui/home_screen.dart",
      "line": 156,
      "issue": "Dismissing the card removes it in one frame, so the cards below jump up.",
      "last_seen": "2026-11-22T12:09:36",
      "run": "20261122T170918Z",
      "ticket": "PAP-88",
      "fixed_in": "20261123T080123Z"
    },
    {
      "id": "VIA-home-2cba522f",
      "status": "open",
      "first_seen": "2026-12-16T10:26:07",
      "screen": "home",
      "rule": "counter-format",
      "severity": "low",
      "file": "lib/ui/home_screen.dart",
      "line": null,
      "issue": "Slash spacing differs across counters; locked courses sit between open ones.",
      "last_seen": "2026-12-17T01:42:47",
      "run": "20261217T035231Z"
    },
    {
      "id": "VIA-home-3b3f8bba",
      "status": "fixed",
      "first_seen": "2026-12-04T02:09:45",
      "screen": "home",
      "rule": "small-phone-strip-covers-courses",
      "severity": "med",
      "file": "lib/ui/home_screen.dart",
      "line": 228,
      "issue": "On a 360x640 phone the floating unlock strip (\"3 more 3-star pictures\") sits over the course row and hides the course names and star counts (seen in docs/screens/home-light-small.png; pre-existing).",
      "last_seen": "2026-12-04T19:37:36",
      "run": "20261205T003646Z",
      "ticket": "PAP-123",
      "fixed_in": "20261206T004226Z"
    },
    {
      "id": "VIA-home-3d372d36",
      "status": "rejected",
      "first_seen": "2026-12-16T10:26:07",
      "screen": "home",
      "rule": "locked-counter-stars",
      "severity": "med",
      "file": "lib/ui/home_screen.dart",
      "line": null,
      "issue": "Locked courses show 36 stars while the header shows 42.",
      "last_seen": "2026-12-16T12:17:19",
      "run": "20261216T171638Z",
      "reason": "Cesar 2026-12-16 (PAP-10 thread): pre-existing Home counter, outside the Jungle ticket",
      "rejected_at": "2026-12-16T11:24:13"
    },
    {
      "id": "VIA-home-50f280ae",
      "status": "fixed",
      "first_seen": "2026-11-12T03:55:25",
      "screen": "home",
      "rule": "hardcoded-white-pill",
      "severity": "low",
      "file": "lib/ui/home_screen.dart",
      "line": 300,
      "issue": "Level pills and mode bars on open course cards use Colors.white70 and white54, so they cannot follow a dark theme. Existing code, not added by PAP-41.",
      "last_seen": "2026-11-12T03:55:25",
      "run": "20261112T085516Z",
      "fixed_in": "20261118T223303Z"
    },
    {
      "id": "VIA-home-56d4d620",
      "status": "new",
      "first_seen": "2026-12-17T01:42:47",
      "screen": "home",
      "rule": "course-tint",
      "severity": "med",
      "file": "lib/ui/theme/tokens.dart",
      "line": null,
      "issue": "The Now painting card keeps its course tint under every palette.",
      "last_seen": "2026-12-17T01:42:47",
      "run": "20261217T035231Z"
    },
    {
      "id": "VIA-home-5d313516",
      "status": "fixed",
      "first_seen": "2026-12-03T22:21:07",
      "screen": "home",
      "rule": "so-generic-course-cover",
      "severity": "med",
      "file": "lib/ui/theme/paw_widgets.dart",
      "line": 26,
      "issue": "Cozy Christmas shows the default Mochi cover, like Blocky World, Virtual Stage and K-Pop Stage, so it is hard to tell apart in the home row.",
      "last_seen": "2026-12-03T23:11:51",
      "run": "20261204T040937Z",
      "ticket": "PAP-119",
      "fixed_in": "20261204T052832Z"
    },
    {
      "id": "VIA-home-66983016",
      "status": "fixed",
      "first_seen": "2026-12-02T16:42:34",
      "screen": "home",
      "rule": "locked-time-attack-empty",
      "severity": "low",
      "file": "lib/ui/home_screen.dart",
      "line": 742,
      "issue": "The locked Time Attack card leaves its lower half empty and shows no Sort progress (pre-existing).",
      "last_seen": "2026-12-06T01:52:09",
      "run": "20261206T065006Z",
      "ticket": "PAP-111",
      "fixed_in": "20261206T195841Z"
    },
    {
      "id": "VIA-home-6c3129fb",
      "status": "fixed",
      "first_seen": "2026-12-02T16:42:34",
      "screen": "home",
      "rule": "dock-home-icon-on-accent",
      "severity": "low",
      "file": "lib/ui/theme/paw_widgets.dart",
      "line": 636,
      "issue": "The pink cat-gem Home icon sits on the pink accent pill of the active dock tab, weakest in dark mode (pre-existing).",
      "last_seen": "2026-12-06T01:52:09",
      "run": "20261206T065006Z",
      "ticket": "PAP-111",
      "fixed_in": "20261206T195841Z"
    },
    {
      "id": "VIA-home-709d46fe",
      "status": "fixed",
      "first_seen": "2026-11-22T11:37:04",
      "screen": "home",
      "rule": "text-clipped-largest-font",
      "severity": "med",
      "file": "lib/ui/home_screen.dart",
      "line": 607,
      "issue": "At the largest font the locked Today's picture and Time Attack cards cut their hint text (fixed-height _LockedHero). It is the same on main without the new card; the course labels under the tip bar are only the list's scroll edge, since Home is a ListView.",
      "last_seen": "2026-11-22T12:09:36",
      "run": "20261122T170918Z",
      "ticket": "PAP-88",
      "fixed_in": "20261123T080123Z"
    },
    {
      "id": "VIA-home-774c8889",
      "status": "fixed",
      "first_seen": "2026-11-18T19:04:51",
      "screen": "home",
      "rule": "shelf-title-truncation",
      "severity": "low",
      "file": "lib/ui/home_screen.dart",
      "line": 683,
      "issue": "Course shelf titles like Animal Friends were cut with an ellipsis at 78 wide.",
      "last_seen": "2026-11-18T19:04:51",
      "run": "20261118T234807Z",
      "fixed_in": "20261119T002037Z"
    },
    {
      "id": "VIA-home-79034fa9",
      "status": "new",
      "first_seen": "2026-12-17T01:42:47",
      "screen": "home",
      "rule": "text-truncation",
      "severity": "med",
      "file": "lib/ui/home_screen.dart",
      "line": null,
      "issue": "Course Champ label truncates on a small phone.",
      "last_seen": "2026-12-17T01:42:47",
      "run": "20261217T035231Z"
    },
    {
      "id": "VIA-home-7d19a298",
      "status": "fixed",
      "first_seen": "2026-11-18T17:37:35",
      "screen": "home",
      "rule": "home-middle-stack-mixed",
      "severity": "low",
      "file": "lib/ui/home_screen.dart",
      "line": 702,
      "issue": "Gallery/How to play pills, the Unlocks strip and the Time Attack bar each use a different treatment; the strip has no progress bar.",
      "last_seen": "2026-11-18T17:54:40",
      "run": "20261118T223303Z",
      "fixed_in": "20261118T234807Z"
    },
    {
      "id": "VIA-home-8079118f",
      "status": "fixed",
      "first_seen": "2026-12-04T19:37:36",
      "screen": "home",
      "rule": "spec-top-bar-button-gap",
      "severity": "low",
      "file": "lib/ui/home_screen.dart",
      "line": 333,
      "issue": "The visible gaps between nameplate, music and settings are 10 and 12, not 8 (pre-existing).",
      "last_seen": "2026-12-06T01:52:09",
      "run": "20261206T065006Z",
      "fixed_in": "20261206T195841Z"
    },
    {
      "id": "VIA-home-8461cd8d",
      "status": "fixed",
      "first_seen": "2026-11-23T03:02:44",
      "screen": "home",
      "rule": "dark-progress-track-contrast",
      "severity": "low",
      "file": "lib/ui/home_screen.dart",
      "line": 832,
      "issue": "In dark mode the empty Now painting progress track is barely visible on the card (pre-existing).",
      "last_seen": "2026-12-06T01:52:09",
      "run": "20261206T065006Z",
      "fixed_in": "20261206T195841Z"
    },
    {
      "id": "VIA-home-86265846",
      "status": "rejected",
      "first_seen": "2026-12-16T10:26:07",
      "screen": "home",
      "rule": "locked-cover-dark-contrast",
      "severity": "med",
      "file": "assets/art/courses/jungle.png",
      "line": null,
      "issue": "The locked Jungle cover is muddy on the dark bubble.",
      "last_seen": "2026-12-16T10:26:07",
      "run": "20261216T152305Z",
      "reason": "Locked covers look faded on purpose; Cesar rejected this finding class before (PAP-143) and approved rejecting the old Home findings on 2026-12-16",
      "rejected_at": "2026-12-16T11:24:13"
    },
    {
      "id": "VIA-home-8b896d83",
      "status": "rejected",
      "first_seen": "2026-12-15T12:16:48",
      "screen": "home",
      "rule": "locked-counter-copy",
      "severity": "med",
      "file": "lib/ui/home_screen.dart",
      "line": 1138,
      "issue": "Locked course counters (36/90) look like progress, not an unlock goal, and slash spacing differs from 42 / 1200.",
      "last_seen": "2026-12-15T21:12:26",
      "run": "20261216T021226Z",
      "reason": "Pre-existing home copy, outside this cover ticket.",
      "rejected_at": "2026-12-15T21:11:27"
    },
    {
      "id": "VIA-home-8d8818fd",
      "status": "fixed",
      "first_seen": "2026-11-23T03:02:44",
      "screen": "home",
      "rule": "milestone-label-truncates",
      "severity": "low",
      "file": "lib/ui/home_screen.dart",
      "line": 1211,
      "issue": "At the largest font the unlock strip cuts the reward name with an ellipsis (pre-existing).",
      "last_seen": "2026-12-06T01:52:09",
      "run": "20261206T065006Z",
      "fixed_in": "20261206T195841Z"
    },
    {
      "id": "VIA-home-91d23438",
      "status": "fixed",
      "first_seen": "2026-12-04T19:37:36",
      "screen": "home",
      "rule": "tall-phone-empty-block",
      "severity": "low",
      "file": "lib/ui/home_screen.dart",
      "line": 295,
      "issue": "On 430x932 about 100 pt stay empty between the course grid and the unlock strip (was about 190); the strip is anchored above the dock by design.",
      "last_seen": "2026-12-06T01:52:09",
      "run": "20261206T065006Z",
      "fixed_in": "20261206T195841Z"
    },
    {
      "id": "VIA-home-93589734",
      "status": "fixed",
      "first_seen": "2026-12-04T19:37:36",
      "screen": "home",
      "rule": "spec-top-bar-padding",
      "severity": "low",
      "file": "lib/ui/home_screen.dart",
      "line": 306,
      "issue": "The top bar uses 8 above it where an old spec asked for 12 (pre-existing).",
      "last_seen": "2026-12-06T01:52:09",
      "run": "20261206T065006Z",
      "fixed_in": "20261206T195841Z"
    },
    {
      "id": "VIA-home-9707b192",
      "status": "rejected",
      "first_seen": "2026-12-15T12:16:48",
      "screen": "home",
      "rule": "dark-progress-track",
      "severity": "low",
      "file": "lib/ui/home_screen.dart",
      "line": 977,
      "issue": "The Now painting progress track nearly blends into the dark card.",
      "last_seen": "2026-12-15T21:12:26",
      "run": "20261216T021226Z",
      "reason": "Pre-existing, outside this ticket.",
      "rejected_at": "2026-12-15T21:11:27"
    },
    {
      "id": "VIA-home-98e2f29c",
      "status": "rejected",
      "first_seen": "2026-12-02T16:42:34",
      "screen": "home",
      "rule": "course-row-overflow-cue",
      "severity": "low",
      "file": "lib/ui/home_screen.dart",
      "line": null,
      "issue": "Argon asks for a peek or See all cue for more courses; the row holds every unlocked course, so it is unclear from the shot.",
      "last_seen": "2026-12-02T16:42:34",
      "run": "20261202T213935Z",
      "reason": "The course row already shows every course; no hidden items to cue.",
      "rejected_at": "2026-12-02T17:02:56"
    },
    {
      "id": "VIA-home-9a1723e8",
      "status": "fixed",
      "first_seen": "2026-12-02T16:42:34",
      "screen": "home",
      "rule": "dock-banner-clearance",
      "severity": "low",
      "file": "lib/ui/home_screen.dart",
      "line": 295,
      "issue": "The raised Home tab nearly touches the unlock strip above it when the page is short (pre-existing; same gap as before).",
      "last_seen": "2026-12-06T01:52:09",
      "run": "20261206T065006Z",
      "ticket": "PAP-111",
      "fixed_in": "20261206T195841Z"
    },
    {
      "id": "VIA-home-9d8535f4",
      "status": "rejected",
      "first_seen": "2026-12-15T12:16:48",
      "screen": "home",
      "rule": "dock-overlaps-shelf",
      "severity": "high",
      "file": "lib/ui/home_screen.dart",
      "line": null,
      "issue": "Course shelf content shows under the floating bottom dock in the still frames; the Home tab overlaps the third row's left label.",
      "last_seen": "2026-12-16T12:17:19",
      "run": "20261216T171638Z",
      "reason": "Pre-existing home layout; this branch changes no layout code (same in the before goldens).",
      "rejected_at": "2026-12-15T21:11:27"
    },
    {
      "id": "VIA-home-a472b982",
      "status": "fixed",
      "first_seen": "2026-12-03T10:12:43",
      "screen": "home",
      "rule": "milestone-label-truncates-default",
      "severity": "low",
      "file": "lib/ui/home_screen.dart",
      "line": 1211,
      "issue": "The unlock strip cuts the reward name at the default font size too on small phones (pre-existing).",
      "last_seen": "2026-12-06T01:52:09",
      "run": "20261206T065006Z",
      "fixed_in": "20261206T195841Z"
    },
    {
      "id": "VIA-home-aa790e0b",
      "status": "open",
      "first_seen": "2026-12-16T12:17:08",
      "screen": "home",
      "rule": "gardening-ungated-after-locked",
      "severity": "med",
      "file": "lib/logic/unlocks.dart",
      "line": 46,
      "issue": "Gardening opens from the start but sits after four star-locked courses (Cat Café to Retro Games), so the order reads like a progression it does not follow.",
      "last_seen": "2026-12-17T01:42:47",
      "run": "20261217T035231Z"
    },
    {
      "id": "VIA-home-b40beffb",
      "status": "fixed",
      "first_seen": "2026-11-19T01:03:54",
      "screen": "home",
      "rule": "summary-note-fixed-margin",
      "severity": "low",
      "file": "lib/ui/badges_screen.dart",
      "line": 130,
      "issue": "The badge summary note uses a fixed 164 pt bottom margin to clear the unlock strip and dock (pre-existing).",
      "last_seen": "2026-12-06T01:52:09",
      "run": "20261206T065006Z",
      "fixed_in": "20261206T195841Z"
    },
    {
      "id": "VIA-home-badd4dfa",
      "status": "rejected",
      "first_seen": "2026-12-15T12:16:48",
      "screen": "home",
      "rule": "locked-cover-dark-contrast",
      "severity": "med",
      "file": "lib/ui/home_screen.dart",
      "line": 1138,
      "issue": "In dark mode the greyed, locked Sea World cover is darker and muddier than the greyed Cat Cafe cover.",
      "last_seen": "2026-12-15T21:12:26",
      "run": "20261216T021226Z",
      "reason": "Locked courses are meant to look faded; Sea World unlocks in full colour at 90 stars and uses the shared lock treatment.",
      "rejected_at": "2026-12-15T21:11:27"
    },
    {
      "id": "VIA-home-cdfeea20",
      "status": "fixed",
      "first_seen": "2026-12-02T16:42:34",
      "screen": "home",
      "rule": "dark-mystery-checkerboard",
      "severity": "low",
      "file": "lib/ui/home_screen.dart",
      "line": 580,
      "issue": "Today's picture mystery thumb keeps a light checkerboard in dark mode (pre-existing).",
      "last_seen": "2026-12-06T01:52:09",
      "run": "20261206T065006Z",
      "ticket": "PAP-111",
      "fixed_in": "20261206T195841Z"
    },
    {
      "id": "VIA-home-ceb49d42",
      "status": "new",
      "first_seen": "2026-12-17T01:42:47",
      "screen": "home",
      "rule": "dock-gap",
      "severity": "low",
      "file": "lib/ui/home_screen.dart",
      "line": null,
      "issue": "Gap above the bottom dock looks uneven.",
      "last_seen": "2026-12-17T01:42:47",
      "run": "20261217T035231Z"
    },
    {
      "id": "VIA-home-df3cb321",
      "status": "fixed",
      "first_seen": "2026-12-03T10:12:43",
      "screen": "home",
      "rule": "course-row-no-peek",
      "severity": "med",
      "file": "lib/ui/home_screen.dart",
      "line": 888,
      "issue": "Four course rings fill the row edge to edge with no peeking fifth item, so more courses may be missed (pre-existing; the row does scroll).",
      "last_seen": "2026-12-04T19:37:36",
      "run": "20261205T003646Z",
      "ticket": "PAP-120",
      "fixed_in": "20261206T004226Z"
    },
    {
      "id": "VIA-home-e0276052",
      "status": "open",
      "first_seen": "2026-12-16T12:17:08",
      "screen": "home",
      "rule": "gardening-name-near-garden",
      "severity": "med",
      "file": "lib/data/courses.dart",
      "line": 359,
      "issue": "Home now shows both \"Garden\" and \"Gardening\"; the names are close, so players may not tell the two courses apart.",
      "last_seen": "2026-12-17T01:42:47",
      "run": "20261217T035231Z"
    },
    {
      "id": "VIA-home-ef750cd1",
      "status": "rejected",
      "first_seen": "2026-12-15T12:16:48",
      "screen": "home",
      "rule": "rank-pill-truncation",
      "severity": "med",
      "file": "lib/ui/home_screen.dart",
      "line": null,
      "issue": "The rank pill truncates its title on small screens.",
      "last_seen": "2026-12-16T10:26:07",
      "run": "20261216T152305Z",
      "reason": "Pre-existing, outside this ticket.",
      "rejected_at": "2026-12-15T21:11:27"
    },
    {
      "id": "VIA-launch-screen-06e297c9",
      "status": "open",
      "first_seen": "2026-12-04T22:20:11",
      "screen": "launch-screen",
      "rule": "spec-launch-background-color",
      "severity": "low",
      "file": "ios/Runner/Base.lproj/LaunchScreen.storyboard",
      "line": 22,
      "issue": "The iOS launch screen and the Android 11-and-older launch background use #FDEAF0 instead of the spec's #FCE4EC: the opaque app_icon.png tile (#FDEAF0) showed a visible square edge on #FCE4EC. Android 12+ splash and the adaptive icon keep #FCE4EC.",
      "last_seen": "2026-12-04T22:39:23",
      "run": "20261205T033922Z"
    },
    {
      "id": "VIA-launch-screen-7c88fe00",
      "status": "open",
      "first_seen": "2026-12-04T22:20:11",
      "screen": "launch-screen",
      "rule": "ios-launch-status-bar-dark",
      "severity": "low",
      "file": "ios/Runner/Info.plist",
      "line": 1,
      "issue": "In dark mode the iOS launch screen's status bar text is white on the light blush background, so the clock is hard to read for the second the launch screen shows (pre-existing: the background was blush before PAP-125 too).",
      "last_seen": "2026-12-04T22:39:23",
      "run": "20261205T033922Z"
    },
    {
      "id": "VIA-minecraft-course-2325af24",
      "status": "fixed",
      "first_seen": "2026-12-03T10:12:43",
      "screen": "minecraft-course",
      "rule": "scroll-under-status-bar",
      "severity": "med",
      "file": "lib/ui/course_screen.dart",
      "line": 53,
      "issue": "Scrolled down, picture tiles run under the status bar with no backdrop, and the back button and Paint/Sort switch scroll away (all courses, pre-existing).",
      "last_seen": "2026-12-03T10:12:43",
      "run": "20261203T150911Z",
      "ticket": "PAP-112",
      "fixed_in": "20261207T020124Z"
    },
    {
      "id": "VIA-minecraft-course-beee936b",
      "status": "open",
      "first_seen": "2026-12-03T10:12:43",
      "screen": "minecraft-course",
      "rule": "picked-art-stray-pixels",
      "severity": "low",
      "file": "design/assets.toml",
      "line": null,
      "issue": "A few picked pictures carry stray cells: cow (teal bar, white bracket), ghast (red streak), bee (yellow corners, clipped antennae).",
      "last_seen": "2026-12-06T21:02:01",
      "run": "20261207T020124Z"
    },
    {
      "id": "VIA-minecraft-course-f9b80214",
      "status": "open",
      "first_seen": "2026-12-03T10:12:43",
      "screen": "minecraft-course",
      "rule": "thumb-corner-clip",
      "severity": "low",
      "file": "lib/ui/course_screen.dart",
      "line": 346,
      "issue": "The rounded thumbnail clips art that reaches the corners (diamond top edge, sword tip and pommel); the puzzle itself shows the whole picture.",
      "last_seen": "2026-12-06T21:02:01",
      "run": "20261207T020124Z"
    },
    {
      "id": "VIA-mochi-dialog-6cc4dd27",
      "status": "rejected",
      "first_seen": "2026-12-04T22:49:06",
      "screen": "mochi-dialog",
      "rule": "dialog-button-width",
      "severity": "low",
      "file": "lib/ui/unlock_ui.dart",
      "line": 127,
      "issue": "'I'm ready' is a centred pill, narrower than other primary buttons; it keeps a 48 pt minimum height. Dialog layout is out of PAP-124's scope.",
      "last_seen": "2026-12-04T22:54:40",
      "run": "20261205T035440Z",
      "reason": "Dialog layout is out of PAP-124's scope; 48 pt minimum kept (Cesar, 2026-12-04)",
      "rejected_at": "2026-12-04T23:19:28"
    },
    {
      "id": "VIA-music-sheet-017acbdb",
      "status": "fixed",
      "first_seen": "2026-12-05T01:43:30",
      "screen": "music-sheet",
      "rule": "theme-blurb-jargon",
      "severity": "med",
      "file": "lib/state/music.dart",
      "line": 15,
      "issue": "Fever and Hip blurbs use production jargon ('arps', 'swung', 'chip licks') that casual players may not understand; 'chip licks' reads oddly in a cat game.",
      "last_seen": "2026-12-05T01:43:30",
      "run": "20261205T064134Z",
      "fixed_in": "20261205T071425Z"
    },
    {
      "id": "VIA-music-sheet-27527944",
      "status": "fixed",
      "first_seen": "2026-12-05T01:43:30",
      "screen": "music-sheet",
      "rule": "theme-blurb-pattern",
      "severity": "med",
      "file": "lib/state/music.dart",
      "line": 16,
      "issue": "Hip's blurb is a comma fragment while Chill and Fever use '\u003cthing> and a \u003cbeat>', so the three rows do not scan as a set.",
      "last_seen": "2026-12-05T01:43:30",
      "run": "20261205T064134Z",
      "fixed_in": "20261205T071425Z"
    },
    {
      "id": "VIA-music-sheet-5cc2f2b4",
      "status": "open",
      "first_seen": "2026-12-17T02:31:41",
      "screen": "music-sheet",
      "rule": "selected-row-wrap",
      "severity": "low",
      "file": "lib/ui/music_sheet.dart",
      "line": 110,
      "issue": "The selected row's check narrows its text, so a long subtitle can wrap only while selected.",
      "last_seen": "2026-12-17T02:48:11",
      "run": "20261217T074551Z"
    },
    {
      "id": "VIA-music-sheet-5d84789f",
      "status": "open",
      "first_seen": "2026-12-05T13:23:21",
      "screen": "music-sheet",
      "rule": "sheet-header-scrolls-away",
      "severity": "low",
      "file": "lib/ui/music_sheet.dart",
      "line": null,
      "issue": "Once all three courses are open the sheet lists 9 song rows; the title and close button scroll away (now longer with the jukebox).",
      "last_seen": "2026-12-17T02:48:11",
      "run": "20261217T074551Z"
    },
    {
      "id": "VIA-music-sheet-a18aa9bd",
      "status": "fixed",
      "first_seen": "2026-12-05T12:48:25",
      "screen": "music-sheet",
      "rule": "sheet-length",
      "severity": "low",
      "file": "lib/ui/music_sheet.dart",
      "line": 169,
      "issue": "With all three special courses the sheet lists 9 song rows and 3 headers, so the volume sliders and switches sit about two screens down on a small phone.",
      "last_seen": "2026-12-05T13:07:22",
      "run": "20261205T180714Z",
      "fixed_in": "20261205T182321Z"
    },
    {
      "id": "VIA-music-sheet-bf7f6c05",
      "status": "open",
      "first_seen": "2026-12-05T01:43:30",
      "screen": "music-sheet",
      "rule": "theme-row-subtitle-contrast",
      "severity": "low",
      "file": "lib/ui/music_sheet.dart",
      "line": null,
      "issue": "Theme row subtitles use the same colour as the titles (fg for both), so names and descriptions compete.",
      "last_seen": "2026-12-17T02:48:11",
      "run": "20261217T074551Z",
      "ticket": "PAP-130"
    },
    {
      "id": "VIA-music-sheet-d0612284",
      "status": "open",
      "first_seen": "2026-12-17T02:31:41",
      "screen": "music-sheet",
      "rule": "sound-section-labels",
      "severity": "low",
      "file": "lib/ui/music_sheet.dart",
      "line": 200,
      "issue": "Sound section: 'Music'/'Effects' sliders and 'Play music'/'Sound effects' switches use different names and text sizes (unchanged from main).",
      "last_seen": "2026-12-17T02:48:11",
      "run": "20261217T074551Z"
    },
    {
      "id": "VIA-music-sheet-ef8d73c6",
      "status": "open",
      "first_seen": "2026-12-17T02:31:41",
      "screen": "music-sheet",
      "rule": "locked-progress-track-contrast",
      "severity": "low",
      "file": "lib/ui/locked_item_row.dart",
      "line": 96,
      "issue": "The unfilled progress track of locked rows (Garden song 0/20, Mystery tune) is faint on the locked card in light and dark.",
      "last_seen": "2026-12-17T02:48:11",
      "run": "20261217T074551Z"
    },
    {
      "id": "VIA-music-sheet-f7219e28",
      "status": "open",
      "first_seen": "2026-12-17T02:31:41",
      "screen": "music-sheet",
      "rule": "locked-row-anatomy",
      "severity": "low",
      "file": "lib/ui/music_sheet.dart",
      "line": 330,
      "issue": "Locked jukebox and secret song rows (inline lock, n/N and a bar) differ from the special course song cards below (lock column, 'x of N', no bar). The locked jukebox title is also bolder than the open song titles (Argon).",
      "last_seen": "2026-12-17T02:48:11",
      "run": "20261217T074551Z"
    },
    {
      "id": "VIA-paint-1ff2fb53",
      "status": "fixed",
      "first_seen": "2026-11-16T12:35:22",
      "screen": "paint",
      "rule": "contrast",
      "severity": "low",
      "file": "lib/ui/star_meter.dart",
      "line": 96,
      "issue": "Lost-star outline #d5c2c6 on #fff8f8 is about 1.5:1. The text line and the screen-reader label carry the same information, and the style matches the finish sheet.",
      "last_seen": "2026-12-17T03:02:57",
      "run": "20261217T073902Z",
      "fixed_in": "20261217T082142Z"
    },
    {
      "id": "VIA-paint-3ba78c04",
      "status": "fixed",
      "first_seen": "2026-11-16T13:48:37",
      "screen": "paint",
      "rule": "overlap-blend",
      "severity": "low",
      "file": "lib/ui/board.dart",
      "line": null,
      "issue": "Rings (and Sort spots) now draw as one path, so where two overlap at far zoom-out the alpha no longer doubles up.",
      "last_seen": "2026-12-17T03:02:57",
      "run": "20261217T073902Z",
      "fixed_in": "20261217T082142Z"
    },
    {
      "id": "VIA-paint-68a2e6f2",
      "status": "fixed",
      "first_seen": "2026-12-17T02:40:28",
      "screen": "paint",
      "rule": "heart-light-color-edge",
      "severity": "low",
      "file": "lib/ui/gem_style.dart",
      "line": 150,
      "issue": "Very light heart drills (cream) show the white sheet in each cell's corners and separate less from empty spots than square drills do.",
      "last_seen": "2026-12-17T03:02:57",
      "run": "20261217T073902Z",
      "fixed_in": "20261217T082142Z"
    },
    {
      "id": "VIA-paint-699d765c",
      "status": "fixed",
      "first_seen": "2026-12-17T01:42:47",
      "screen": "paint",
      "rule": "misc",
      "severity": "low",
      "file": "lib/ui/game_screen.dart",
      "line": null,
      "issue": "Minor spacing and density notes on Paint.",
      "last_seen": "2026-12-17T03:02:57",
      "run": "20261217T073902Z",
      "fixed_in": "20261217T082142Z"
    },
    {
      "id": "VIA-paint-77be3ba4",
      "status": "open",
      "first_seen": "2026-12-16T22:08:06",
      "screen": "paint",
      "rule": "spec-selected-count-color",
      "severity": "med",
      "file": "lib/ui/tray.dart",
      "line": 271,
      "issue": "Selected tray chip count uses --on-soft instead of --accent; accent on soft is 3.9:1 in light, under AA for 13px text.",
      "last_seen": "2026-12-17T03:24:11",
      "run": "20261217T082142Z"
    },
    {
      "id": "VIA-paint-7ac8704a",
      "status": "open",
      "first_seen": "2026-12-16T22:08:06",
      "screen": "paint",
      "rule": "hud-flex-zero-fittedbox",
      "severity": "low",
      "file": "lib/ui/game_screen.dart",
      "line": null,
      "issue": "The HUD chips sit in Flexible(flex: 0) + FittedBox, so they do not scale down; very long scores or large text could squeeze the progress bar.",
      "last_seen": "2026-12-17T03:24:11",
      "run": "20261217T082142Z"
    },
    {
      "id": "VIA-paint-bad787f8",
      "status": "fixed",
      "first_seen": "2026-11-16T13:48:37",
      "screen": "paint",
      "rule": "raster-resample",
      "severity": "low",
      "file": "lib/ui/desk.dart",
      "line": null,
      "issue": "The desk background is now a baked bitmap (max side 2560 px); on phones above about DPR 2.9 its linen and grain lines resample and look slightly softer than the vector desk.",
      "last_seen": "2026-12-17T03:02:57",
      "run": "20261217T073902Z",
      "fixed_in": "20261217T082142Z"
    },
    {
      "id": "VIA-paint-be662f60",
      "status": "fixed",
      "first_seen": "2026-12-17T02:40:28",
      "screen": "paint",
      "rule": "glitter-pattern-sort-rect",
      "severity": "low",
      "file": "lib/ui/gem_style.dart",
      "line": 239,
      "issue": "In Sort, the glitter pattern comes from the deflated bead rect, so a bead's specks can change when picked up, and two vertical neighbours can share a pattern.",
      "last_seen": "2026-12-17T03:02:57",
      "run": "20261217T073902Z",
      "fixed_in": "20261217T082142Z"
    },
    {
      "id": "VIA-paint-gardening-ad970b5a",
      "status": "new",
      "first_seen": "2026-12-16T12:17:08",
      "screen": "paint-gardening",
      "rule": "mystery-title-truncation",
      "severity": "low",
      "file": "lib/ui/game_screen.dart",
      "line": null,
      "issue": "The board header truncates \"Mystery picture\" on a 360 wide phone.",
      "last_seen": "2026-12-16T12:17:19",
      "run": "20261216T171638Z"
    },
    {
      "id": "VIA-picture-viewer-68ee0f44",
      "status": "new",
      "first_seen": "2026-11-18T15:42:45",
      "screen": "picture-viewer",
      "rule": "paper-color-mismatch",
      "severity": "low",
      "file": "lib/ui/gallery_screen.dart",
      "line": 182,
      "issue": "The gallery fills the frame opening with the canvas theme sheet colour, while saves use the default paper; on non-linen themes the preview and the photo differ (the unframed viewer already did).",
      "last_seen": "2026-11-18T15:42:45",
      "run": "20261118T204245Z"
    },
    {
      "id": "VIA-puzzle-board-2b9c3945",
      "status": "new",
      "first_seen": "2026-12-03T13:13:00",
      "screen": "puzzle-board",
      "rule": "booster-buttons-edge-margin",
      "severity": "low",
      "file": "lib/ui/game_screen.dart",
      "line": 688,
      "issue": "The brush booster and its badge sit about 11 pt from the right edge, tighter than the board card margin (pre-existing).",
      "last_seen": "2026-12-03T13:13:00",
      "run": "20261203T180907Z"
    },
    {
      "id": "VIA-puzzle-board-54fc0be9",
      "status": "new",
      "first_seen": "2026-12-03T13:13:00",
      "screen": "puzzle-board",
      "rule": "tray-hidden-colours-no-affordance",
      "severity": "med",
      "file": "lib/ui/tray.dart",
      "line": 102,
      "issue": "With 7 colours the tray shows chips 1 to 5 flush to the edge; nothing hints that 6 and 7 scroll in (pre-existing, horizontal ListView with no edge fade).",
      "last_seen": "2026-12-03T13:13:00",
      "run": "20261203T180907Z"
    },
    {
      "id": "VIA-puzzle-board-789bcba1",
      "status": "new",
      "first_seen": "2026-12-03T13:13:00",
      "screen": "puzzle-board",
      "rule": "title-truncates-short-name",
      "severity": "med",
      "file": "lib/ui/game_screen.dart",
      "line": 605,
      "issue": "The app bar cuts \"Party Cupcake\" to \"Party Cup...\" because four actions crowd the title (pre-existing).",
      "last_seen": "2026-12-03T13:13:00",
      "run": "20261203T180907Z"
    },
    {
      "id": "VIA-puzzle-board-7e3c2523",
      "status": "new",
      "first_seen": "2026-12-03T13:13:00",
      "screen": "puzzle-board",
      "rule": "board-digit-contrast",
      "severity": "med",
      "file": "lib/ui/board.dart",
      "line": 1,
      "issue": "Small grey digits on pale pink and green cells are hard to read at the default zoom (pre-existing, every board).",
      "last_seen": "2026-12-03T13:13:00",
      "run": "20261203T180907Z"
    },
    {
      "id": "VIA-settings-04914688",
      "status": "open",
      "first_seen": "2026-12-17T01:42:47",
      "screen": "settings",
      "rule": "label-fit",
      "severity": "low",
      "file": "lib/ui/settings_screen.dart",
      "line": null,
      "issue": "Palette row is tight on a small phone; Strawberry shrinks to fit (misalignment fixed).",
      "last_seen": "2026-12-17T03:02:57",
      "run": "20261217T073902Z"
    },
    {
      "id": "VIA-settings-17aac124",
      "status": "open",
      "first_seen": "2026-12-17T01:42:47",
      "screen": "settings",
      "rule": "palette-distinct",
      "severity": "med",
      "file": "lib/ui/theme/tokens.dart",
      "line": null,
      "issue": "Latte and Strawberry swatches and accents look alike at a glance.",
      "last_seen": "2026-12-17T03:02:57",
      "run": "20261217T073902Z"
    },
    {
      "id": "VIA-settings-1be40a32",
      "status": "open",
      "first_seen": "2026-12-16T21:22:12",
      "screen": "settings",
      "rule": "drills-vs-beads-wording",
      "severity": "low",
      "file": "lib/ui/settings_screen.dart",
      "line": 80,
      "issue": "'Drills' and 'beads' used side by side.",
      "last_seen": "2026-12-17T03:02:57",
      "run": "20261217T073902Z"
    },
    {
      "id": "VIA-settings-1c77d747",
      "status": "fixed",
      "first_seen": "2026-12-16T21:22:12",
      "screen": "settings",
      "rule": "night-sky-swatch-outline",
      "severity": "low",
      "file": "lib/ui/settings_screen.dart",
      "line": 70,
      "issue": "Night sky swatch blends into the dark card.",
      "last_seen": "2026-12-16T21:40:33",
      "run": "20261217T024033Z",
      "fixed_in": "20261217T031022Z"
    },
    {
      "id": "VIA-settings-20443350",
      "status": "fixed",
      "first_seen": "2026-12-05T19:45:55",
      "screen": "settings",
      "rule": "drills-wording",
      "severity": "low",
      "file": "lib/ui/settings_screen.dart",
      "line": 69,
      "issue": "Settings labels the bead-shape picker 'Drills' while the Vibration caption says 'beads'. The ledger marked this fixed earlier but the label still reads Drills. Out of PAP-133 scope.",
      "last_seen": "2026-12-05T23:35:08",
      "run": "20261206T043508Z",
      "fixed_in": "20261206T195841Z"
    },
    {
      "id": "VIA-settings-2504a3fc",
      "status": "fixed",
      "first_seen": "2026-12-05T12:24:54",
      "screen": "settings",
      "rule": "canvas-label-truncated",
      "severity": "low",
      "file": "lib/ui/settings_screen.dart",
      "line": 295,
      "issue": "On a 360 px phone the Canvas option 'Wooden desk' is cut to 'Wooden de...'; at 430 px it fits. Pre-existing.",
      "last_seen": "2026-12-05T23:35:08",
      "run": "20261206T043508Z",
      "fixed_in": "20261206T195841Z"
    },
    {
      "id": "VIA-settings-25814e62",
      "status": "fixed",
      "first_seen": "2026-11-18T22:50:09",
      "screen": "settings",
      "rule": "canvas-swatch-edge",
      "severity": "low",
      "file": "lib/ui/settings_screen.dart",
      "line": 330,
      "issue": "Night sky swatch blends into the dark card; Linen has a faint edge on the light card. Still present (Argon again).",
      "last_seen": "2026-12-05T23:35:08",
      "run": "20261206T043508Z",
      "fixed_in": "20261206T195841Z"
    },
    {
      "id": "VIA-settings-30672869",
      "status": "fixed",
      "first_seen": "2026-12-05T12:24:54",
      "screen": "settings",
      "rule": "system-theme-icon",
      "severity": "low",
      "file": "lib/ui/settings_screen.dart",
      "line": 41,
      "issue": "The System theme icon (brightness_auto) is a small scalloped 'A' that reads as Auto. Pre-existing.",
      "last_seen": "2026-12-05T23:35:08",
      "run": "20261206T043508Z",
      "fixed_in": "20261206T195841Z"
    },
    {
      "id": "VIA-settings-40c90000",
      "status": "open",
      "first_seen": "2026-12-16T21:22:12",
      "screen": "settings",
      "rule": "scrolled-header-separation",
      "severity": "low",
      "file": "lib/ui/settings_screen.dart",
      "line": 52,
      "issue": "Scrolled cards clip under the Settings bar with no separation.",
      "last_seen": "2026-12-17T03:02:57",
      "run": "20261217T073902Z"
    },
    {
      "id": "VIA-settings-5c6809c3",
      "status": "new",
      "first_seen": "2026-12-17T02:40:28",
      "screen": "settings",
      "rule": "locked-drill-rows-length",
      "severity": "low",
      "file": "lib/ui/settings_screen.dart",
      "line": 700,
      "issue": "Every locked drill finish is listed again as a progress row, so early on the Look card runs about two and a half screens (same pattern as the canvases).",
      "last_seen": "2026-12-17T03:02:57",
      "run": "20261217T073902Z"
    },
    {
      "id": "VIA-settings-7e5ca201",
      "status": "new",
      "first_seen": "2026-12-17T02:40:28",
      "screen": "settings",
      "rule": "drill-labels-large-text",
      "severity": "low",
      "file": "lib/ui/settings_screen.dart",
      "line": 678,
      "issue": "Drill option names shrink to fit three columns, so at large system text 'Holographic' and 'Golden shine' render below her text size.",
      "last_seen": "2026-12-17T03:02:57",
      "run": "20261217T073902Z"
    },
    {
      "id": "VIA-settings-975fc607",
      "status": "fixed",
      "first_seen": "2026-12-05T12:24:54",
      "screen": "settings",
      "rule": "option-tile-bounds",
      "severity": "low",
      "file": "lib/ui/settings_screen.dart",
      "line": 315,
      "issue": "Unselected Canvas and Drills options have no border or fill, so their tap bounds are not visible. Pre-existing (Argon again).",
      "last_seen": "2026-12-05T23:35:08",
      "run": "20261206T043508Z",
      "fixed_in": "20261206T195841Z"
    },
    {
      "id": "VIA-settings-af984119",
      "status": "fixed",
      "first_seen": "2026-11-18T19:04:51",
      "screen": "settings",
      "rule": "drills-vs-beads",
      "severity": "low",
      "file": "lib/ui/settings_screen.dart",
      "line": 69,
      "issue": "Settings says Drills while the Vibration caption says beads (wording from main).",
      "last_seen": "2026-11-18T19:04:51",
      "run": "20261118T234807Z",
      "fixed_in": "20261119T034952Z"
    },
    {
      "id": "VIA-settings-b8a877b3",
      "status": "new",
      "first_seen": "2026-12-17T02:40:28",
      "screen": "settings",
      "rule": "locked-drill-preview-covered",
      "severity": "low",
      "file": "lib/ui/settings_screen.dart",
      "line": 600,
      "issue": "On locked drill shapes and finishes the lock icon sits over most of the 44 px preview, so Glitter, Pastel and Holographic look alike in the grid (the locked row below shows each in full color).",
      "last_seen": "2026-12-17T03:02:57",
      "run": "20261217T073902Z"
    },
    {
      "id": "VIA-settings-b9c9aed9",
      "status": "open",
      "first_seen": "2026-12-16T22:15:08",
      "screen": "settings",
      "rule": "locked-rows-repeat-grid",
      "severity": "low",
      "file": "lib/ui/settings_screen.dart",
      "line": 410,
      "issue": "Locked canvases show in the grid and again as progress rows, so the Look card grows on small phones.",
      "last_seen": "2026-12-17T03:02:57",
      "run": "20261217T073902Z"
    },
    {
      "id": "VIA-settings-cb99352a",
      "status": "open",
      "first_seen": "2026-12-16T21:22:12",
      "screen": "settings",
      "rule": "trailing-icon-weight",
      "severity": "low",
      "file": "lib/ui/settings_screen.dart",
      "line": 153,
      "issue": "Trailing icons differ in style and optical size.",
      "last_seen": "2026-12-17T03:02:57",
      "run": "20261217T073902Z"
    },
    {
      "id": "VIA-settings-fa05bce2",
      "status": "open",
      "first_seen": "2026-12-17T01:42:47",
      "screen": "settings",
      "rule": "swatch-ring",
      "severity": "low",
      "file": "lib/ui/settings_screen.dart",
      "line": null,
      "issue": "Swatch ring is faint on locked (dimmed) swatches and on the selected Strawberry swatch.",
      "last_seen": "2026-12-17T03:02:57",
      "run": "20261217T073902Z"
    },
    {
      "id": "VIA-sort-15cb250a",
      "status": "open",
      "first_seen": "2026-12-16T22:08:06",
      "screen": "sort",
      "rule": "spec-empty-slot-border",
      "severity": "med",
      "file": "lib/ui/sort/sort_tray.dart",
      "line": 73,
      "issue": "Empty tray slots use muted at 60% instead of --outline; --outline on --tint is about 1.1:1 and the slots would vanish.",
      "last_seen": "2026-12-17T03:24:11",
      "run": "20261217T082142Z"
    },
    {
      "id": "VIA-sort-1e27ace6",
      "status": "fixed",
      "first_seen": "2026-11-16T12:35:22",
      "screen": "sort",
      "rule": "spec-meter-text-copy",
      "severity": "low",
      "file": "lib/ui/star_meter.dart",
      "line": 33,
      "issue": "Sort's 3-star line reads '… left for 3 stars · no shakes', not the target's '… · a shake costs the 3rd star'. It was shortened so it fits on one line at 360 dp.",
      "last_seen": "2026-12-06T01:52:09",
      "run": "20261206T065006Z",
      "fixed_in": "20261217T030626Z"
    },
    {
      "id": "VIA-sort-2f359c0e",
      "status": "fixed",
      "first_seen": "2026-11-16T12:35:22",
      "screen": "sort",
      "rule": "peek-overlap",
      "severity": "low",
      "file": "lib/ui/sort/sort_layout.dart",
      "line": 106,
      "issue": "At 360 dp the Hold-to-peek card covers about 2x4 beads at the top left of the board. This predates PAP-8: the before build overlaps by about the same amount, and the meter adds about 13 dp.",
      "last_seen": "2026-12-06T01:52:09",
      "run": "20261206T065006Z",
      "fixed_in": "20261217T030626Z"
    },
    {
      "id": "VIA-sort-3d265aa9",
      "status": "open",
      "first_seen": "2026-12-16T22:08:06",
      "screen": "sort",
      "rule": "peek-card-covers-beads",
      "severity": "low",
      "file": "lib/ui/sort/sort_layout.dart",
      "line": null,
      "issue": "The Hold to peek card covers the top-left beads at the default fit.",
      "last_seen": "2026-12-17T03:24:11",
      "run": "20261217T082142Z"
    },
    {
      "id": "VIA-sort-919b6275",
      "status": "fixed",
      "first_seen": "2026-11-16T12:35:22",
      "screen": "sort",
      "rule": "hierarchy",
      "severity": "low",
      "file": "lib/ui/star_meter.dart",
      "line": 140,
      "issue": "The last-chance warning differs only by primary color; the star at risk looks the same as the others.",
      "last_seen": "2026-12-06T01:52:09",
      "run": "20261206T065006Z",
      "fixed_in": "20261217T030626Z"
    },
    {
      "id": "VIA-sort-f202061c",
      "status": "fixed",
      "first_seen": "2026-11-16T12:35:22",
      "screen": "sort",
      "rule": "text-scaling",
      "severity": "low",
      "file": "lib/ui/star_meter.dart",
      "line": 95,
      "issue": "At 2x font the line fills the width while the 16 dp stars stay fixed. The line stays one line and readable (verified on device after the minHeight fix).",
      "last_seen": "2026-12-06T01:52:09",
      "run": "20261206T065006Z",
      "fixed_in": "20261217T030626Z"
    },
    {
      "id": "VIA-sweets-course-13334bc9",
      "status": "fixed",
      "first_seen": "2026-12-02T11:14:40",
      "screen": "sweets-course",
      "rule": "dark-card-separation",
      "severity": "low",
      "file": "lib/ui/theme/tokens.dart",
      "line": null,
      "issue": "Dark-mode level cards sit close to the page colour with a faint outline (pre-existing tokens).",
      "last_seen": "2026-12-02T14:24:08",
      "run": "20261202T191108Z",
      "ticket": "PAP-106",
      "fixed_in": "20261202T213935Z"
    },
    {
      "id": "VIA-sweets-course-3a2222cc",
      "status": "fixed",
      "first_seen": "2026-12-02T11:14:40",
      "screen": "sweets-course",
      "rule": "dark-mode-switch-selected",
      "severity": "med",
      "file": "lib/ui/theme/paw_widgets.dart",
      "line": 787,
      "issue": "In dark mode the selected Paint/Sort segment uses the surface colour, darker than the track, so selection rests on the pink label (pre-existing, every course; seen on Garden too).",
      "last_seen": "2026-12-02T14:24:08",
      "run": "20261202T191108Z",
      "ticket": "PAP-106",
      "fixed_in": "20261202T213935Z"
    },
    {
      "id": "VIA-sweets-course-45896e67",
      "status": "fixed",
      "first_seen": "2026-12-02T11:14:40",
      "screen": "sweets-course",
      "rule": "thumb-gap-dark",
      "severity": "low",
      "file": "lib/ui/gem_style.dart",
      "line": 274,
      "issue": "Finished Easy tiles show dark cell gaps in dark mode; Hard and Extreme show none (pre-existing, all courses).",
      "last_seen": "2026-12-02T11:14:40",
      "run": "20261202T161009Z",
      "ticket": "PAP-105",
      "fixed_in": "20261202T191108Z"
    },
    {
      "id": "VIA-sweets-course-49a286f0",
      "status": "open",
      "first_seen": "2026-12-02T14:16:53",
      "screen": "sweets-course",
      "rule": "count-format",
      "severity": "low",
      "file": "lib/ui/course_screen.dart",
      "line": 217,
      "issue": "Counts use several formats: 60 / 120, 5/5 · 15 of 15 stars, 20 of 20 (pre-existing).",
      "last_seen": "2026-12-02T16:42:34",
      "run": "20261202T213935Z",
      "ticket": "PAP-108"
    },
    {
      "id": "VIA-sweets-course-7b844b0b",
      "status": "rejected",
      "first_seen": "2026-12-02T16:42:34",
      "screen": "sweets-course",
      "rule": "dark-segment-selected-border",
      "severity": "low",
      "file": "lib/ui/theme/paw_widgets.dart",
      "line": 787,
      "issue": "After PAP-106 the dark selected segment is lighter than the track (raised #4a3b35 on tint #372b26, 1.28:1); Argon still wants a 1px border and a dimmer unselected label.",
      "last_seen": "2026-12-02T16:42:34",
      "run": "20261202T213935Z",
      "reason": "Cesar approved the raised fill as the spec; a lighter fill drops the accent label below AA, and accent-vs-ink is the shared selected style.",
      "rejected_at": "2026-12-02T17:02:56"
    },
    {
      "id": "VIA-sweets-course-a02397e6",
      "status": "rejected",
      "first_seen": "2026-12-02T11:14:40",
      "screen": "sweets-course",
      "rule": "art-pick-framing",
      "severity": "low",
      "file": "design/assets/puzzle_sweets_donut.png",
      "line": null,
      "issue": "Donut touches the tile edges; cream puff silhouette is busy; train wheels blend into the red ground.",
      "last_seen": "2026-12-02T11:14:40",
      "run": "20261202T161009Z",
      "reason": "Cesar picked these pictures for PAP-81; kept as approved.",
      "rejected_at": "2026-12-02T11:15:04"
    },
    {
      "id": "VIA-unlock-celebration-92d6e35b",
      "status": "new",
      "first_seen": "2026-11-18T17:37:35",
      "screen": "unlock-celebration",
      "rule": "celebration-primary-cta",
      "severity": "low",
      "file": "lib/ui/unlock_celebration.dart",
      "line": 179,
      "issue": "The board's primary action is 'Try it now'; the build uses 'See my unlocks' because most rewards have no content yet, and leaving from the finish screen goes Home anyway.",
      "last_seen": "2026-11-18T17:54:40",
      "run": "20261118T223303Z"
    },
    {
      "id": "VIA-unlocks-b9b8c3e0",
      "status": "fixed",
      "first_seen": "2026-11-18T17:37:35",
      "screen": "unlocks",
      "rule": "no-dark-theme",
      "severity": "low",
      "file": "lib/main.dart",
      "line": 40,
      "issue": "The app has no dark theme yet, so dark screenshots cannot be taken. Colors come from ColorScheme, so the new screens follow one when PAP-20 adds it.",
      "last_seen": "2026-11-18T17:54:40",
      "run": "20261118T223303Z",
      "fixed_in": "20261206T195841Z"
    },
    {
      "id": "VIA-unlocks-ba02ff9c",
      "status": "fixed",
      "first_seen": "2026-11-18T17:37:35",
      "screen": "unlocks",
      "rule": "three-star-icon-shared",
      "severity": "low",
      "file": "lib/ui/unlocks_screen.dart",
      "line": 54,
      "issue": "The same gold star marks total stars on Home and three-star pictures on Unlocks.",
      "last_seen": "2026-11-18T17:54:40",
      "run": "20261118T223303Z",
      "fixed_in": "20261206T195841Z"
    },
    {
      "id": "VIA-unlocks-bc103898",
      "status": "fixed",
      "first_seen": "2026-11-18T17:54:40",
      "screen": "unlocks",
      "rule": "spec-earned-row-action",
      "severity": "med",
      "file": "lib/ui/unlocks_screen.dart",
      "line": 332,
      "issue": "The PAP-19 board ends each earned row with a tonal 'Use' / 'Try it' button. The build has none: only frames have content yet, and frames are picked when saving from Gallery or the finish sheet, so there is nothing to use from here.",
      "last_seen": "2026-11-18T17:54:40",
      "run": "20261118T223303Z",
      "fixed_in": "20261206T195841Z"
    },
    {
      "id": "VIA-unlocks-c5808877",
      "status": "new",
      "first_seen": "2026-12-17T01:42:47",
      "screen": "unlocks",
      "rule": "copy",
      "severity": "low",
      "file": "lib/ui/unlocks_screen.dart",
      "line": null,
      "issue": "Unlocks copy mixes Background and Canvas.",
      "last_seen": "2026-12-17T01:42:47",
      "run": "20261217T035231Z"
    },
    {
      "id": "VIA-unlocks-de3de95e",
      "status": "fixed",
      "first_seen": "2026-11-18T17:37:35",
      "screen": "unlocks",
      "rule": "three-star-wording",
      "severity": "low",
      "file": "lib/ui/unlocks_screen.dart",
      "line": 326,
      "issue": "Short forms vary: '7 three-star', 'at 5 three-star', '3 more three-star pictures'.",
      "last_seen": "2026-11-18T17:54:40",
      "run": "20261118T223303Z",
      "fixed_in": "20261206T195841Z"
    },
    {
      "id": "VIA-unlocks-f6c2b39d",
      "status": "open",
      "first_seen": "2026-12-06T14:59:55",
      "screen": "unlocks",
      "rule": "unlocks-appbar-2x-overflow",
      "severity": "low",
      "file": "lib/ui/unlocks_screen.dart",
      "line": 46,
      "issue": "At 360 pt width and 2.0x text scale, the Unlocks AppBar title and three-star chip overflow by 13 px (pre-existing; out of PAP-111 scope).",
      "last_seen": "2026-12-17T01:42:47",
      "run": "20261217T035231Z"
    },
    {
      "id": "VIA-vocaloid-course-a39285ba",
      "status": "rejected",
      "first_seen": "2026-12-03T17:30:59",
      "screen": "vocaloid-course",
      "rule": "course-header-scrolls-away",
      "severity": "med",
      "file": "lib/ui/course_screen.dart",
      "line": 53,
      "issue": "Scrolled to Hard and Extreme, the header scrolls off and tiles pass under the status bar with only a light blur (all courses, pre-existing; PAP-112).",
      "last_seen": "2026-12-03T17:41:13",
      "run": "20261203T224112Z",
      "reason": "Pre-existing on every course and tracked by PAP-112 (Cesar, 2026-12-03)",
      "rejected_at": "2026-12-03T17:41:13"
    }
  ]
}
```

| ID | Screen | Severity | Status | Location | Issue |
|---|---|---|---|---|---|
| VIA-assets-0a6901df | assets | high | rejected | build/via-puzzle-art/puzzle\_garden\_acorn.webp | Web for puzzle\_garden\_acorn is missing. |
| VIA-assets-0addfe6b | assets | med | rejected | design/assets/puzzle\_animals\_bunny.png | Head-only bunny, unlike the full-body animals in the set. |
| VIA-assets-0afa21fd | assets | med | rejected | design/assets/puzzle\_garden\_cherry\_blossom.png | The source is 256x256 but the largest target is 512x512, so it would be upscaled. |
| VIA-assets-0dbf2562 | assets | med | rejected | design/assets/puzzle\_garden\_sprout.png | The source is 128x128 but the largest target is 256x256, so it would be upscaled. |
| VIA-assets-0faa9c2a | assets | med | rejected | design/assets/puzzle\_garden\_rose.png | The source is 384x384 but the largest target is 768x768, so it would be upscaled. |
| VIA-assets-11f37805 | assets | high | rejected | build/via-puzzle-art/puzzle\_garden\_strawberry\_patch.webp | Web for puzzle\_garden\_strawberry\_patch is missing. |
| VIA-assets-13066752 | assets | med | rejected | design/assets/puzzle\_garden\_birdhouse.png | The source is 384x384 but the largest target is 768x768, so it would be upscaled. |
| VIA-assets-1cb4198d | assets | high | rejected | build/via-puzzle-art/puzzle\_garden\_sprout\@2x.webp | Web for puzzle\_garden\_sprout is missing. |
| VIA-assets-1ccb1954 | assets | med | rejected | design/assets/puzzle\_garden\_cactus.png | The source is 128x128 but the largest target is 256x256, so it would be upscaled. |
| VIA-assets-209a1cbc | assets | med | rejected | design/assets/puzzle\_garden\_strawberry\_patch.png | The source is 256x256 but the largest target is 512x512, so it would be upscaled. |
| VIA-assets-20c7c229 | assets | high | rejected | build/via-puzzle-art/puzzle\_garden\_mushroom\_cottage\@2x.webp | Web for puzzle\_garden\_mushroom\_cottage is missing. |
| VIA-assets-2e8eef3c | assets | high | rejected | build/via-puzzle-art/puzzle\_garden\_sunflower\@2x.webp | Web for puzzle\_garden\_sunflower is missing. |
| VIA-assets-30a722bd | assets | high | rejected | build/via-puzzle-art/puzzle\_garden\_rose.webp | Web for puzzle\_garden\_rose is missing. |
| VIA-assets-312fae65 | assets | high | rejected | build/via-puzzle-art/puzzle\_garden\_cherry\_blossom.webp | Web for puzzle\_garden\_cherry\_blossom is missing. |
| VIA-assets-356aeaea | assets | high | rejected | build/via-puzzle-art/puzzle\_garden\_cherry\_blossom\@2x.webp | Web for puzzle\_garden\_cherry\_blossom is missing. |
| VIA-assets-375697c1 | assets | low | rejected | design/assets/puzzle\_animals\_koala.png | Branch runs off the bottom edge. |
| VIA-assets-38f997a1 | assets | high | rejected | build/via-puzzle-art/puzzle\_garden\_carrot.webp | Web for puzzle\_garden\_carrot is missing. |
| VIA-assets-41a2a1b7 | assets | high | rejected | build/via-puzzle-art/puzzle\_garden\_sunflower\_fence\@2x.webp | Web for puzzle\_garden\_sunflower\_fence is missing. |
| VIA-assets-431b9d25 | assets | low | rejected | design/assets/puzzle\_animals\_frog.png | Front legs share the lily pad green and blend into it. |
| VIA-assets-5541f483 | assets | med | rejected | design/assets/puzzle\_garden\_sunflower.png | The source is 192x192 but the largest target is 384x384, so it would be upscaled. |
| VIA-assets-58c1c6b0 | assets | high | rejected | build/via-puzzle-art/puzzle\_garden\_carrot\@2x.webp | Web for puzzle\_garden\_carrot is missing. |
| VIA-assets-6199ca9f | assets | low | rejected | design/assets/puzzle\_animals\_owl.png | Wings are asymmetric and the branch tips have no outline. |
| VIA-assets-6500ed49 | assets | high | rejected | build/via-puzzle-art/puzzle\_garden\_birdhouse.webp | Web for puzzle\_garden\_birdhouse is missing. |
| VIA-assets-66b96eae | assets | med | rejected | design/assets/puzzle\_garden\_carrot.png | The source is 192x192 but the largest target is 384x384, so it would be upscaled. |
| VIA-assets-685d4fdb | assets | high | rejected | build/via-puzzle-art/puzzle\_garden\_snail\_leaf.webp | Web for puzzle\_garden\_snail\_leaf is missing. |
| VIA-assets-6d6cab4f | assets | med | rejected | design/assets/puzzle\_garden\_snail\_leaf.png | The source is 512x512 but the largest target is 1024x1024, so it would be upscaled. |
| VIA-assets-703e9f31 | assets | low | rejected | design/assets/puzzle\_animals\_fawn.png | Fawn stands on a grass tuft; the others float on a plain background. |
| VIA-assets-77bf8ef3 | assets | high | rejected | build/via-puzzle-art/puzzle\_garden\_watering\_can\@2x.webp | Web for puzzle\_garden\_watering\_can is missing. |
| VIA-assets-784a88a6 | assets | high | rejected | build/via-puzzle-art/puzzle\_garden\_acorn\@2x.webp | Web for puzzle\_garden\_acorn is missing. |
| VIA-assets-7badf5a9 | assets | med | rejected | design/assets/puzzle\_garden\_garden\_fountain.png | The source is 320x320 but the largest target is 640x640, so it would be upscaled. |
| VIA-assets-7bb07bc1 | assets | med | rejected | design/assets/puzzle\_animals\_ladybug.png | Dark head with dark eyes and muted cheeks\: the face is hard to read. |
| VIA-assets-7d64f5d2 | assets | high | rejected | build/via-puzzle-art/puzzle\_garden\_strawberry\_patch\@2x.webp | Web for puzzle\_garden\_strawberry\_patch is missing. |
| VIA-assets-84301c01 | assets | med | rejected | design/assets/puzzle\_garden\_butterfly\_meadow.png | The source is 320x320 but the largest target is 640x640, so it would be upscaled. |
| VIA-assets-844ab35d | assets | high | rejected | build/via-puzzle-art/puzzle\_garden\_rose\@2x.webp | Web for puzzle\_garden\_rose is missing. |
| VIA-assets-88c76f02 | assets | high | rejected | build/via-puzzle-art/puzzle\_garden\_sunflower\_fence.webp | Web for puzzle\_garden\_sunflower\_fence is missing. |
| VIA-assets-89c61184 | assets | med | rejected | design/assets/puzzle\_garden\_leaf.png | The source is 128x128 but the largest target is 256x256, so it would be upscaled. |
| VIA-assets-8a1ec1f2 | assets | high | rejected | build/via-puzzle-art/puzzle\_garden\_tulip\@2x.webp | Web for puzzle\_garden\_tulip is missing. |
| VIA-assets-9190a143 | assets | low | open | build/via-puzzle-art/pixel\_vs\_grid.png | pixel\_vs\_grid.png is not in design/assets.toml. |
| VIA-assets-96526e95 | assets | high | rejected | build/via-puzzle-art/puzzle\_garden\_garden\_fountain\@2x.webp | Web for puzzle\_garden\_garden\_fountain is missing. |
| VIA-assets-96a45acf | assets | high | rejected | build/via-puzzle-art/puzzle\_garden\_leaf\@2x.webp | Web for puzzle\_garden\_leaf is missing. |
| VIA-assets-9c3e7fb8 | assets | med | rejected | design/assets/puzzle\_garden\_apple\_tree.png | The source is 256x256 but the largest target is 512x512, so it would be upscaled. |
| VIA-assets-9e4f54fa | assets | high | rejected | build/via-puzzle-art/puzzle\_garden\_mushroom\_cottage.webp | Web for puzzle\_garden\_mushroom\_cottage is missing. |
| VIA-assets-a2e07957 | assets | med | rejected | design/assets/puzzle\_garden\_garden\_gate.png | The source is 640x640 but the largest target is 1280x1280, so it would be upscaled. |
| VIA-assets-a44cd45a | assets | high | rejected | build/via-puzzle-art/puzzle\_garden\_garden\_gate.webp | Web for puzzle\_garden\_garden\_gate is missing. |
| VIA-assets-a7a84e2e | assets | high | rejected | build/via-puzzle-art/puzzle\_garden\_garden\_fountain.webp | Web for puzzle\_garden\_garden\_fountain is missing. |
| VIA-assets-ad847935 | assets | high | rejected | build/via-puzzle-art/puzzle\_garden\_tree\_house\@2x.webp | Web for puzzle\_garden\_tree\_house is missing. |
| VIA-assets-af19917b | assets | high | rejected | build/via-puzzle-art/puzzle\_garden\_apple\_tree\@2x.webp | Web for puzzle\_garden\_apple\_tree is missing. |
| VIA-assets-b1a1d115 | assets | med | rejected | design/assets/puzzle\_garden\_mushroom\_cottage.png | The source is 640x640 but the largest target is 1280x1280, so it would be upscaled. |
| VIA-assets-b336f381 | assets | high | rejected | build/via-puzzle-art/puzzle\_garden\_apple\_tree.webp | Web for puzzle\_garden\_apple\_tree is missing. |
| VIA-assets-b614e36a | assets | high | rejected | build/via-puzzle-art/puzzle\_garden\_birdhouse\@2x.webp | Web for puzzle\_garden\_birdhouse is missing. |
| VIA-assets-b7831643 | assets | med | rejected | design/assets/puzzle\_garden\_tulip.png | The source is 128x128 but the largest target is 256x256, so it would be upscaled. |
| VIA-assets-bc8374bc | assets | high | rejected | build/via-puzzle-art/puzzle\_garden\_butterfly\_meadow\@2x.webp | Web for puzzle\_garden\_butterfly\_meadow is missing. |
| VIA-assets-bfe6d1a6 | assets | med | rejected | design/assets/puzzle\_garden\_watering\_can.png | The source is 192x192 but the largest target is 384x384, so it would be upscaled. |
| VIA-assets-c06783c7 | assets | med | rejected | design/assets/puzzle\_animals\_turtle.png | Possibly five limbs. |
| VIA-assets-c0aef200 | assets | high | rejected | build/via-puzzle-art/puzzle\_garden\_garden\_gate\@2x.webp | Web for puzzle\_garden\_garden\_gate is missing. |
| VIA-assets-c26fab08 | assets | high | rejected | build/via-puzzle-art/puzzle\_garden\_butterfly\_meadow.webp | Web for puzzle\_garden\_butterfly\_meadow is missing. |
| VIA-assets-c3ec5e1a | assets | med | rejected | design/assets/puzzle\_garden\_acorn.png | The source is 128x128 but the largest target is 256x256, so it would be upscaled. |
| VIA-assets-c6c49aca | assets | high | rejected | build/via-puzzle-art/puzzle\_garden\_cactus\@2x.webp | Web for puzzle\_garden\_cactus is missing. |
| VIA-assets-c772960c | assets | high | rejected | design/assets/puzzle\_animals\_bunny.png | Easy 16x16 conversions lose key detail\: bunny body merges into the background, ladybug spots and chick eye vanish, fish face is gone. Gemini drew them at about 32-40 px, so the shrink to 16 drops features. |
| VIA-assets-c951add8 | assets | med | rejected | design/assets/puzzle\_animals\_snail.png | Eye-stalk tips float above the head with background between. |
| VIA-assets-cee73eee | assets | high | rejected | design/assets/course\_animals\_cover.png | Green key patches stay inside the keyed cutout around the fox (enclosed areas and off-key greens survive the key-out); checked on a keyed preview. |
| VIA-assets-cee73eee-2 | assets | low | rejected | design/assets/course\_animals\_cover.png | Panda mouth reads as two nostrils or a frown. |
| VIA-assets-d05524e3 | assets | high | rejected | build/via-puzzle-art/puzzle\_garden\_leaf.webp | Web for puzzle\_garden\_leaf is missing. |
| VIA-assets-d21014d9 | assets | high | rejected | build/via-puzzle-art/puzzle\_garden\_tree\_house.webp | Web for puzzle\_garden\_tree\_house is missing. |
| VIA-assets-e02658a0 | assets | high | rejected | build/via-puzzle-art/puzzle\_garden\_sprout.webp | Web for puzzle\_garden\_sprout is missing. |
| VIA-assets-e1874fa1 | assets | low | rejected | design/assets/puzzle\_animals\_hedgehog.png | Left foot lacks the top outline the other feet have. |
| VIA-assets-e99222d8 | assets | high | rejected | build/via-puzzle-art/puzzle\_garden\_sunflower.webp | Web for puzzle\_garden\_sunflower is missing. |
| VIA-assets-f2dcecb3 | assets | high | rejected | build/via-puzzle-art/puzzle\_garden\_snail\_leaf\@2x.webp | Web for puzzle\_garden\_snail\_leaf is missing. |
| VIA-assets-f6bd5ad7 | assets | med | rejected | design/assets/puzzle\_garden\_tree\_house.png | The source is 640x640 but the largest target is 1280x1280, so it would be upscaled. |
| VIA-assets-f6c18f76 | assets | high | rejected | build/via-puzzle-art/puzzle\_garden\_watering\_can.webp | Web for puzzle\_garden\_watering\_can is missing. |
| VIA-assets-f7e22bb5 | assets | med | rejected | design/assets/puzzle\_garden\_sunflower\_fence.png | The source is 512x512 but the largest target is 1024x1024, so it would be upscaled. |
| VIA-assets-f9015d37 | assets | high | rejected | build/via-puzzle-art/puzzle\_garden\_cactus.webp | Web for puzzle\_garden\_cactus is missing. |
| VIA-assets-fc4ac4f6 | assets | high | rejected | build/via-puzzle-art/puzzle\_garden\_tulip.webp | Web for puzzle\_garden\_tulip is missing. |
| VIA-badges-35bfaa7f | badges | low | fixed | lib/ui/theme/paw\_widgets.dart\:375 | A chosen rainbow title would show a flat beige medal on the nameplate instead of the rainbow ring. |
| VIA-badges-82d5e463 | badges | low | fixed | lib/ui/badges\_screen.dart\:227 | Locked badges show no progress counter and tier names are plain text. |
| VIA-badges-a8faa03e | badges | low | fixed | lib/ui/badges\_screen.dart\:54 | Prototype caption mentions multiplayer; the app says "Your nameplate. It shows on Home." because multiplayer does not exist yet. |
| VIA-badges-adeeb7fd | badges | low | new | lib/ui/badges\_screen.dart\:1 | Selected title row aligns unlock text differently; nav bar overlaps rows. |
| VIA-badges-db3fe00a | badges | low | fixed | lib/ui/badges\_screen.dart\:458 | Prototype shows Sort combo as "x72 / x60" with her best above target; the app shows "30 / 30" capped, with no x prefix. |
| VIA-badges-f2ac400e | badges | low | fixed | lib/ui/theme/tokens.dart\:94 | Light-theme gold medal frame \#C48F12 on surface is 2.84\:1, under 3\:1 for non-text. The tier label beside it (\#7D5A00, 6.2\:1) carries the meaning, and the frame is the prototype --gold token. |
| VIA-badges-fc5dea80 | badges | low | fixed | lib/ui/badges\_screen.dart\:58 | The nameplate pill on Badges does nothing when tapped; only the Name button edits. |
| VIA-catcafe-course-5688ea84 | catcafe-course | med | rejected | lib/ui/theme/paw\_widgets.dart\:787 | In dark mode the selected Paint segment (raised \#4a3b35) is close to its track, weaker than the light mode selection. |
| VIA-catcafe-course-60306904 | catcafe-course | med | fixed | lib/data/art/catcafe.dart\:63 | The Tea Party tile (Extreme) is still the older lineless shape art\: pale pastels with no dark outline, so the cream cat and tablecloth fade into the pink background next to 19 outlined pixel art tiles. |
| VIA-catcafe-course-6c1784b5 | catcafe-course | med | rejected | lib/ui/theme/tokens.dart\:111 | Picture tile border\: the spec says --outline = \#e7d7c7 light, \#4a3b35 dark; the theme now has \#e7d7c7 light, \#5e4c44 dark. |
| VIA-catcafe-course-806238af | catcafe-course | med | fixed | lib/ui/course\_screen.dart\:53 | Scrolled to Hard and Extreme, the header with Back, title and star count scrolls off, and tiles pass under the status bar with only a light blur. |
| VIA-catcafe-course-eb869ea2 | catcafe-course | low | rejected | design/assets.toml\:1 | Some picked pictures run to the tile edge, so the rounded mask trims outline cells (Paw Latte mug, Milk Time bowl, Yarn Ball kitten, Calico). |
| VIA-catch-up-summary-c7b9b25c | catch-up-summary | low | new | lib/ui/unlock\_ui.dart\:116 | The welcome-back summary (PAP-41 AlertDialog) and the new celebration card look different\: tint, title weight, button width. |
| VIA-christmas-course-3cb0028e | christmas-course | med | open | lib/ui/course\_screen.dart | In dark mode the active Paint segment is close in value to its track (pre-existing, every course). |
| VIA-christmas-course-976ae685 | christmas-course | med | rejected | lib/ui/course\_screen.dart | Scrolled to Hard and Extreme, the header scrolls off and tiles pass under the status bar with only a light blur (all courses, pre-existing; PAP-112). |
| VIA-christmas-course-bbe1c38e | christmas-course | med | open | lib/ui/course\_screen.dart | In dark mode the card fill is close to the page background, so dark-background tiles sink in (pre-existing, every course). |
| VIA-classics-course-84d92596 | classics-course | med | new | lib/ui/course\_screen.dart\:53 | Scrolled down, the Easy header and tiles pass under the status bar with only a light blur (all courses, pre-existing; PAP-112). |
| VIA-completion-12e93899 | completion | med | open | lib/ui/completion\_sheet.dart | On small phones the completion sheet scrolls\: the frame picker and the main button sit below the fold. |
| VIA-completion-eea9255a | completion | low | fixed | lib/ui/completion\_sheet.dart\:248 | Two secret cards take much of the finish sheet height. |
| VIA-completion-sheet-56b8f47f | completion-sheet | low | new | lib/ui/frame\_picker.dart\:211 | After tapping a locked frame, its tile shows no mark linking it to the hint below. |
| VIA-completion-sheet-7a4daff4 | completion-sheet | low | open | lib/ui/completion\_sheet.dart\:46 | White Mochi has little contrast on the pale sheet (unchanged from main). |
| VIA-completion-sheet-b8d5f5eb | completion-sheet | low | open | lib/ui/picture\_export.dart\:207 | Save to Photos is a plain text button (unchanged from main). |
| VIA-completion-sheet-ca163f7b | completion-sheet | low | new | lib/logic/photo\_frames.dart\:28 | The hidden frame is labelled "Secret", which reads like a placeholder next to Wood or Lace. |
| VIA-completion-sheet-d2363e50 | completion-sheet | low | open | lib/ui/frame\_picker.dart\:150 | The unlock hint appearing pushes Save to Photos and the main button down (animated by AnimatedSize). |
| VIA-completion-sheet-e71bc830 | completion-sheet | med | fixed | lib/ui/completion\_sheet.dart\:56 | Picking a frame changes only the tile outline; the picture preview above (and the gallery viewer, lib/ui/gallery\_screen.dart\:172) still shows no frame, so she sees the frame only in Photos. |
| VIA-course-2e3f0ddc | course | low | fixed | lib/ui/course\_screen.dart\:236 | A locked difficulty shows a Locked chip with a lock and a second lock icon in the dashed card right below it. Pre-existing. |
| VIA-course-49ab48ad | course | low | fixed | lib/ui/theme/paw\_widgets.dart\:779 | In dark mode the selected Paint/Sort pill is a slightly lighter brown on the track, so the pill shape barely reads; the pink label and icon still mark the selection. Pre-existing shared component. |
| VIA-course-57f9c3be | course | low | fixed | lib/ui/course\_screen.dart\:88 | Swap arrows may not say 'sort' to young players. Out of PAP-133 scope. |
| VIA-course-65d0d4fb | course | med | fixed | lib/ui/theme/tokens.dart\:87 | Light-theme star \#E0A21B on surface \#FFFDF9 is about 2.25\:1, under the 3\:1 non-text minimum. Still present; PAP-63 owns it. |
| VIA-course-70c78701 | course | med | fixed | lib/ui/course\_screen.dart\:321 | Unearned stars used the outline color and almost vanished on dark tiles. |
| VIA-course-941196d2 | course | low | fixed | lib/ui/course\_screen.dart\:157 | On a fresh install cards 2-5 are locked (isPuzzleUnlocked opens them one by one) but look like the open first card apart from its border; only the semantics label says locked. Pre-existing, not from this change. |
| VIA-course-a4ceab64 | course | low | fixed | lib/ui/course\_screen.dart\:343 | The Play next card's inner box and '?' are neutral like the locked cards; it relies on the accent ring and accent label. Argon sees it too. Pre-existing; not in PAP-133's criteria. |
| VIA-course-ab103da4 | course | low | fixed | lib/ui/course\_screen.dart\:211 | Argon suggests a terser level chip ('5 / 5 · star 15 / 15'). Fractions are now one 'a / b' format (PAP-133); the remaining prose part is a wording choice. |
| VIA-course-bfeff287 | course | low | fixed | lib/ui/course\_screen.dart\:214 | The header 'Locked' chip uses ink on surface, louder than the grayed difficulty sticker. PAP-133 kept it as the one lock cue (criterion 5). Argon's claim that the locked labels miss 4.5\:1 is wrong\: muted on tint is checked at 4.5\:1 or more by test/course\_polish\_test.dart. |
| VIA-course-covers-85e58908 | course-covers | med | rejected | assets/art/courses/gardening.png | Gardening may be confused with the existing Garden course. |
| VIA-course-dc07034a | course | low | fixed | lib/ui/course\_screen.dart\:207 | Counters mix '0/5' (level chip) with '0 / 120' and '0 / 3'. Pre-existing. The back-button part of this item is wrong\: it is a standard 48dp BackButton. |
| VIA-course-f4145d0d | course | low | fixed | lib/ui/theme/paw\_widgets.dart\:818 | In dark mode the selected pill's fill (raised \#4A3B35) is close to the track (tint \#372B26); the 1.5 px accent ring and accent label carry the selection. These are the ticket's verified values (criterion 1, chosen after two Argon passes); a brighter fill would be a new ticket. |
| VIA-course-jungle-9da9fe4d | course-jungle | med | new | design/assets.toml | Easy and Medium use saturated backgrounds and outlines; Hard and Extreme are softer and partly lineless. |
| VIA-course-jungle-a9b8843d | course-jungle | med | new | design/assets.toml | Stray red pixels on the banana, hollow-looking elephant ears, plain snake, owl merging with the moon, a pale patch on the waterfall. |
| VIA-course-jungle-cad8c3b2 | course-jungle | med | new | design/assets.toml | Frog, toucan, elephant and tiger each appear twice (face at Easy/Medium, scene later); red panda is not a jungle animal. |
| VIA-course-retro-353f7953 | course-retro | low | new | design/assets/puzzle\_retro\_arcade\_hall.png | Arcade Hall screens and the Home Computer screen are large flat blocks at 40x40. |
| VIA-course-retro-93c2cae6 | course-retro | med | new | design/assets/puzzle\_retro\_space\_level.png | Space Level (extreme) is a ringed planet with a bump on its left edge and a mostly flat background, so it reads as a planet rather than a level. |
| VIA-course-retro-941e6a02 | course-retro | med | new | design/assets/puzzle\_retro\_game\_room.png | Game Room (extreme) is another CRT TV, close to Old TV Set (hard), and reads as a TV more than a room. |
| VIA-course-retro-ca95a578 | course-retro | med | new | design/assets/puzzle\_retro\_cartridge.png | Game Cartridge (easy) lacks cartridge cues and can read as a framed square; Joystick has a dark nub on the ball. |
| VIA-course-seaworld-618b17ce | course-seaworld | med | open | lib/ui/course\_screen.dart\:133 | The Paint/Sort track and star pill keep warm beige/brown surfaces on the first cool (blue) course header tint. |
| VIA-finish-sheet-1f1f0fbf | finish-sheet | low | open | lib/ui/completion\_sheet.dart\:116 | Stats use spaceEvenly with different label widths, so the middle stat sits slightly off the centre axis (pre-existing). |
| VIA-finish-sheet-ac5f9a53 | finish-sheet | med | fixed | lib/ui/completion\_sheet.dart\:100 | The 'New best score' chip uses the default chip label color on tertiaryContainer, so its text and trophy icon are low contrast, worst in dark mode (pre-existing, not changed by PAP-124). |
| VIA-finish-sheet-ca6ba1f1 | finish-sheet | low | open | lib/ui/frame\_picker.dart | Locked frame thumbnails are faint in light mode and 'Save to Photos' is a bare text button (pre-existing). |
| VIA-finish-sheet-d62a6b7a | finish-sheet | med | rejected | assets/art/mochi/trophy.png | The trophy and stopwatch poses differ in line weight and shading. Both are Cesar's supplied Mochi art, used as-is. |
| VIA-finish-sheet-da55eace | finish-sheet | low | open | lib/ui/completion\_sheet.dart\:107 | The 'New best score' chip has a filled, shadowed button-like look (pre-existing). |
| VIA-gallery-8dbee3aa | gallery | low | rejected | lib/ui/gallery\_screen.dart\:125 | Gallery section pills are pink for every course, like the active filter chip, not the course colour (pre-existing). |
| VIA-gallery-e3d229d0 | gallery | low | fixed | lib/ui/gallery\_screen.dart\:74 | Gallery centres its title on a flat app bar; course screens left-align it in a tinted rounded header (pre-existing). |
| VIA-gallery-fdbb613c | gallery | low | fixed | lib/ui/gallery\_screen.dart\:150 | Footer said gray tiles are unfinished pictures, but they are grouped in one ? tile. |
| VIA-garden-course-0baaeed4 | garden-course | low | fixed | lib/ui/gem\_style.dart\:274 | Finished small-grid tiles show the dark tile surface between cells in dark mode, so Easy and Medium look noisy (pre-existing, all courses). |
| VIA-garden-course-13964b51 | garden-course | med | rejected | design/assets/puzzle\_garden\_garden\_gate.png | Green gate in a green hedge\: the subject barely stands out. |
| VIA-garden-course-241a65df | garden-course | low | rejected | design/assets/puzzle\_garden\_tree\_house.png | The house is a few pixels wide and reads like the Medium birdhouse. |
| VIA-garden-course-24ad7015 | garden-course | low | new | lib/ui/course\_screen.dart\:347 | Finished thumbs with very pale backgrounds (carrot, birdhouse, cookie jar) lose their rounded edge on the light card (pre-existing). |
| VIA-garden-course-832f81a4 | garden-course | med | rejected | design/assets/puzzle\_garden\_sprout.png | Sprout shows hollow brown outline loops above the pot and reads as a scribble. |
| VIA-garden-course-b1c11295 | garden-course | low | fixed | lib/ui/gem\_style.dart\:274 | Finished Easy and Medium tiles show cell gaps; Hard and Extreme do not (cw &gt; 4 rule, pre-existing). |
| VIA-garden-course-be01a4e6 | garden-course | med | rejected | design/assets/puzzle\_garden\_apple\_tree.png | Apple tree is a flat neon-green disc; the apples read as red blocks. |
| VIA-garden-course-efe12d15 | garden-course | med | rejected | design/assets/puzzle\_garden\_strawberry\_patch.png | Strawberry patch reads as a red and green tangle; the fence is cut at both edges. |
| VIA-garden-course-fd9bcf49 | garden-course | med | rejected | design/assets/puzzle\_garden\_garden\_gate.png | Hard art is flat and saturated; Extreme art is soft with many shades, so the two sections read as different sets. |
| VIA-home-0028738d | home | med | fixed | lib/ui/theme/paw\_widgets.dart | Blocky World still shows the shared Mochi face as its cover, like Virtual Stage and K-Pop Stage, so the three fan courses look alike on Home. |
| VIA-home-0f256219 | home | low | fixed | lib/ui/home\_screen.dart\:192 | Star counters mix '0/120' and '42 / 1080', and locked courses show a star icon with have/need while open ones show none. |
| VIA-home-11c0cf1d | home | med | fixed | lib/ui/home\_screen.dart\:910 | The "Cozy Christmas" label is wider than its ring and sits about 5 px from the screen edge when the row is scrolled to it. |
| VIA-home-1ae165fd | home | med | fixed | assets/art/courses/seaworld.png | Sea World is wide and fills the bubble edge to edge, so the lock badge sits on the scallop shell. |
| VIA-home-1cffbe82 | home | low | fixed | lib/ui/home\_screen.dart\:156 | Dismissing the card removes it in one frame, so the cards below jump up. |
| VIA-home-2cba522f | home | low | open | lib/ui/home\_screen.dart | Slash spacing differs across counters; locked courses sit between open ones. |
| VIA-home-3b3f8bba | home | med | fixed | lib/ui/home\_screen.dart\:228 | On a 360x640 phone the floating unlock strip ("3 more 3-star pictures") sits over the course row and hides the course names and star counts (seen in docs/screens/home-light-small.png; pre-existing). |
| VIA-home-3d372d36 | home | med | rejected | lib/ui/home\_screen.dart | Locked courses show 36 stars while the header shows 42. |
| VIA-home-50f280ae | home | low | fixed | lib/ui/home\_screen.dart\:300 | Level pills and mode bars on open course cards use Colors.white70 and white54, so they cannot follow a dark theme. Existing code, not added by PAP-41. |
| VIA-home-56d4d620 | home | med | new | lib/ui/theme/tokens.dart | The Now painting card keeps its course tint under every palette. |
| VIA-home-5d313516 | home | med | fixed | lib/ui/theme/paw\_widgets.dart\:26 | Cozy Christmas shows the default Mochi cover, like Blocky World, Virtual Stage and K-Pop Stage, so it is hard to tell apart in the home row. |
| VIA-home-66983016 | home | low | fixed | lib/ui/home\_screen.dart\:742 | The locked Time Attack card leaves its lower half empty and shows no Sort progress (pre-existing). |
| VIA-home-6c3129fb | home | low | fixed | lib/ui/theme/paw\_widgets.dart\:636 | The pink cat-gem Home icon sits on the pink accent pill of the active dock tab, weakest in dark mode (pre-existing). |
| VIA-home-709d46fe | home | med | fixed | lib/ui/home\_screen.dart\:607 | At the largest font the locked Today's picture and Time Attack cards cut their hint text (fixed-height \_LockedHero). It is the same on main without the new card; the course labels under the tip bar are only the list's scroll edge, since Home is a ListView. |
| VIA-home-774c8889 | home | low | fixed | lib/ui/home\_screen.dart\:683 | Course shelf titles like Animal Friends were cut with an ellipsis at 78 wide. |
| VIA-home-79034fa9 | home | med | new | lib/ui/home\_screen.dart | Course Champ label truncates on a small phone. |
| VIA-home-7d19a298 | home | low | fixed | lib/ui/home\_screen.dart\:702 | Gallery/How to play pills, the Unlocks strip and the Time Attack bar each use a different treatment; the strip has no progress bar. |
| VIA-home-8079118f | home | low | fixed | lib/ui/home\_screen.dart\:333 | The visible gaps between nameplate, music and settings are 10 and 12, not 8 (pre-existing). |
| VIA-home-8461cd8d | home | low | fixed | lib/ui/home\_screen.dart\:832 | In dark mode the empty Now painting progress track is barely visible on the card (pre-existing). |
| VIA-home-86265846 | home | med | rejected | assets/art/courses/jungle.png | The locked Jungle cover is muddy on the dark bubble. |
| VIA-home-8b896d83 | home | med | rejected | lib/ui/home\_screen.dart\:1138 | Locked course counters (36/90) look like progress, not an unlock goal, and slash spacing differs from 42 / 1200. |
| VIA-home-8d8818fd | home | low | fixed | lib/ui/home\_screen.dart\:1211 | At the largest font the unlock strip cuts the reward name with an ellipsis (pre-existing). |
| VIA-home-91d23438 | home | low | fixed | lib/ui/home\_screen.dart\:295 | On 430x932 about 100 pt stay empty between the course grid and the unlock strip (was about 190); the strip is anchored above the dock by design. |
| VIA-home-93589734 | home | low | fixed | lib/ui/home\_screen.dart\:306 | The top bar uses 8 above it where an old spec asked for 12 (pre-existing). |
| VIA-home-9707b192 | home | low | rejected | lib/ui/home\_screen.dart\:977 | The Now painting progress track nearly blends into the dark card. |
| VIA-home-98e2f29c | home | low | rejected | lib/ui/home\_screen.dart | Argon asks for a peek or See all cue for more courses; the row holds every unlocked course, so it is unclear from the shot. |
| VIA-home-9a1723e8 | home | low | fixed | lib/ui/home\_screen.dart\:295 | The raised Home tab nearly touches the unlock strip above it when the page is short (pre-existing; same gap as before). |
| VIA-home-9d8535f4 | home | high | rejected | lib/ui/home\_screen.dart | Course shelf content shows under the floating bottom dock in the still frames; the Home tab overlaps the third row's left label. |
| VIA-home-a472b982 | home | low | fixed | lib/ui/home\_screen.dart\:1211 | The unlock strip cuts the reward name at the default font size too on small phones (pre-existing). |
| VIA-home-aa790e0b | home | med | open | lib/logic/unlocks.dart\:46 | Gardening opens from the start but sits after four star-locked courses (Cat Café to Retro Games), so the order reads like a progression it does not follow. |
| VIA-home-b40beffb | home | low | fixed | lib/ui/badges\_screen.dart\:130 | The badge summary note uses a fixed 164 pt bottom margin to clear the unlock strip and dock (pre-existing). |
| VIA-home-badd4dfa | home | med | rejected | lib/ui/home\_screen.dart\:1138 | In dark mode the greyed, locked Sea World cover is darker and muddier than the greyed Cat Cafe cover. |
| VIA-home-cdfeea20 | home | low | fixed | lib/ui/home\_screen.dart\:580 | Today's picture mystery thumb keeps a light checkerboard in dark mode (pre-existing). |
| VIA-home-ceb49d42 | home | low | new | lib/ui/home\_screen.dart | Gap above the bottom dock looks uneven. |
| VIA-home-df3cb321 | home | med | fixed | lib/ui/home\_screen.dart\:888 | Four course rings fill the row edge to edge with no peeking fifth item, so more courses may be missed (pre-existing; the row does scroll). |
| VIA-home-e0276052 | home | med | open | lib/data/courses.dart\:359 | Home now shows both "Garden" and "Gardening"; the names are close, so players may not tell the two courses apart. |
| VIA-home-ef750cd1 | home | med | rejected | lib/ui/home\_screen.dart | The rank pill truncates its title on small screens. |
| VIA-launch-screen-06e297c9 | launch-screen | low | open | ios/Runner/Base.lproj/LaunchScreen.storyboard\:22 | The iOS launch screen and the Android 11-and-older launch background use \#FDEAF0 instead of the spec's \#FCE4EC\: the opaque app\_icon.png tile (\#FDEAF0) showed a visible square edge on \#FCE4EC. Android 12+ splash and the adaptive icon keep \#FCE4EC. |
| VIA-launch-screen-7c88fe00 | launch-screen | low | open | ios/Runner/Info.plist\:1 | In dark mode the iOS launch screen's status bar text is white on the light blush background, so the clock is hard to read for the second the launch screen shows (pre-existing\: the background was blush before PAP-125 too). |
| VIA-minecraft-course-2325af24 | minecraft-course | med | fixed | lib/ui/course\_screen.dart\:53 | Scrolled down, picture tiles run under the status bar with no backdrop, and the back button and Paint/Sort switch scroll away (all courses, pre-existing). |
| VIA-minecraft-course-beee936b | minecraft-course | low | open | design/assets.toml | A few picked pictures carry stray cells\: cow (teal bar, white bracket), ghast (red streak), bee (yellow corners, clipped antennae). |
| VIA-minecraft-course-f9b80214 | minecraft-course | low | open | lib/ui/course\_screen.dart\:346 | The rounded thumbnail clips art that reaches the corners (diamond top edge, sword tip and pommel); the puzzle itself shows the whole picture. |
| VIA-mochi-dialog-6cc4dd27 | mochi-dialog | low | rejected | lib/ui/unlock\_ui.dart\:127 | 'I'm ready' is a centred pill, narrower than other primary buttons; it keeps a 48 pt minimum height. Dialog layout is out of PAP-124's scope. |
| VIA-music-sheet-017acbdb | music-sheet | med | fixed | lib/state/music.dart\:15 | Fever and Hip blurbs use production jargon ('arps', 'swung', 'chip licks') that casual players may not understand; 'chip licks' reads oddly in a cat game. |
| VIA-music-sheet-27527944 | music-sheet | med | fixed | lib/state/music.dart\:16 | Hip's blurb is a comma fragment while Chill and Fever use '&lt;thing&gt; and a &lt;beat&gt;', so the three rows do not scan as a set. |
| VIA-music-sheet-5cc2f2b4 | music-sheet | low | open | lib/ui/music\_sheet.dart\:110 | The selected row's check narrows its text, so a long subtitle can wrap only while selected. |
| VIA-music-sheet-5d84789f | music-sheet | low | open | lib/ui/music\_sheet.dart | Once all three courses are open the sheet lists 9 song rows; the title and close button scroll away (now longer with the jukebox). |
| VIA-music-sheet-a18aa9bd | music-sheet | low | fixed | lib/ui/music\_sheet.dart\:169 | With all three special courses the sheet lists 9 song rows and 3 headers, so the volume sliders and switches sit about two screens down on a small phone. |
| VIA-music-sheet-bf7f6c05 | music-sheet | low | open | lib/ui/music\_sheet.dart | Theme row subtitles use the same colour as the titles (fg for both), so names and descriptions compete. |
| VIA-music-sheet-d0612284 | music-sheet | low | open | lib/ui/music\_sheet.dart\:200 | Sound section\: 'Music'/'Effects' sliders and 'Play music'/'Sound effects' switches use different names and text sizes (unchanged from main). |
| VIA-music-sheet-ef8d73c6 | music-sheet | low | open | lib/ui/locked\_item\_row.dart\:96 | The unfilled progress track of locked rows (Garden song 0/20, Mystery tune) is faint on the locked card in light and dark. |
| VIA-music-sheet-f7219e28 | music-sheet | low | open | lib/ui/music\_sheet.dart\:330 | Locked jukebox and secret song rows (inline lock, n/N and a bar) differ from the special course song cards below (lock column, 'x of N', no bar). The locked jukebox title is also bolder than the open song titles (Argon). |
| VIA-paint-1ff2fb53 | paint | low | fixed | lib/ui/star\_meter.dart\:96 | Lost-star outline \#d5c2c6 on \#fff8f8 is about 1.5\:1. The text line and the screen-reader label carry the same information, and the style matches the finish sheet. |
| VIA-paint-3ba78c04 | paint | low | fixed | lib/ui/board.dart | Rings (and Sort spots) now draw as one path, so where two overlap at far zoom-out the alpha no longer doubles up. |
| VIA-paint-68a2e6f2 | paint | low | fixed | lib/ui/gem\_style.dart\:150 | Very light heart drills (cream) show the white sheet in each cell's corners and separate less from empty spots than square drills do. |
| VIA-paint-699d765c | paint | low | fixed | lib/ui/game\_screen.dart | Minor spacing and density notes on Paint. |
| VIA-paint-77be3ba4 | paint | med | open | lib/ui/tray.dart\:271 | Selected tray chip count uses --on-soft instead of --accent; accent on soft is 3.9\:1 in light, under AA for 13px text. |
| VIA-paint-7ac8704a | paint | low | open | lib/ui/game\_screen.dart | The HUD chips sit in Flexible(flex\: 0) + FittedBox, so they do not scale down; very long scores or large text could squeeze the progress bar. |
| VIA-paint-bad787f8 | paint | low | fixed | lib/ui/desk.dart | The desk background is now a baked bitmap (max side 2560 px); on phones above about DPR 2.9 its linen and grain lines resample and look slightly softer than the vector desk. |
| VIA-paint-be662f60 | paint | low | fixed | lib/ui/gem\_style.dart\:239 | In Sort, the glitter pattern comes from the deflated bead rect, so a bead's specks can change when picked up, and two vertical neighbours can share a pattern. |
| VIA-paint-gardening-ad970b5a | paint-gardening | low | new | lib/ui/game\_screen.dart | The board header truncates "Mystery picture" on a 360 wide phone. |
| VIA-picture-viewer-68ee0f44 | picture-viewer | low | new | lib/ui/gallery\_screen.dart\:182 | The gallery fills the frame opening with the canvas theme sheet colour, while saves use the default paper; on non-linen themes the preview and the photo differ (the unframed viewer already did). |
| VIA-puzzle-board-2b9c3945 | puzzle-board | low | new | lib/ui/game\_screen.dart\:688 | The brush booster and its badge sit about 11 pt from the right edge, tighter than the board card margin (pre-existing). |
| VIA-puzzle-board-54fc0be9 | puzzle-board | med | new | lib/ui/tray.dart\:102 | With 7 colours the tray shows chips 1 to 5 flush to the edge; nothing hints that 6 and 7 scroll in (pre-existing, horizontal ListView with no edge fade). |
| VIA-puzzle-board-789bcba1 | puzzle-board | med | new | lib/ui/game\_screen.dart\:605 | The app bar cuts "Party Cupcake" to "Party Cup..." because four actions crowd the title (pre-existing). |
| VIA-puzzle-board-7e3c2523 | puzzle-board | med | new | lib/ui/board.dart\:1 | Small grey digits on pale pink and green cells are hard to read at the default zoom (pre-existing, every board). |
| VIA-settings-04914688 | settings | low | open | lib/ui/settings\_screen.dart | Palette row is tight on a small phone; Strawberry shrinks to fit (misalignment fixed). |
| VIA-settings-17aac124 | settings | med | open | lib/ui/theme/tokens.dart | Latte and Strawberry swatches and accents look alike at a glance. |
| VIA-settings-1be40a32 | settings | low | open | lib/ui/settings\_screen.dart\:80 | 'Drills' and 'beads' used side by side. |
| VIA-settings-1c77d747 | settings | low | fixed | lib/ui/settings\_screen.dart\:70 | Night sky swatch blends into the dark card. |
| VIA-settings-20443350 | settings | low | fixed | lib/ui/settings\_screen.dart\:69 | Settings labels the bead-shape picker 'Drills' while the Vibration caption says 'beads'. The ledger marked this fixed earlier but the label still reads Drills. Out of PAP-133 scope. |
| VIA-settings-2504a3fc | settings | low | fixed | lib/ui/settings\_screen.dart\:295 | On a 360 px phone the Canvas option 'Wooden desk' is cut to 'Wooden de...'; at 430 px it fits. Pre-existing. |
| VIA-settings-25814e62 | settings | low | fixed | lib/ui/settings\_screen.dart\:330 | Night sky swatch blends into the dark card; Linen has a faint edge on the light card. Still present (Argon again). |
| VIA-settings-30672869 | settings | low | fixed | lib/ui/settings\_screen.dart\:41 | The System theme icon (brightness\_auto) is a small scalloped 'A' that reads as Auto. Pre-existing. |
| VIA-settings-40c90000 | settings | low | open | lib/ui/settings\_screen.dart\:52 | Scrolled cards clip under the Settings bar with no separation. |
| VIA-settings-5c6809c3 | settings | low | new | lib/ui/settings\_screen.dart\:700 | Every locked drill finish is listed again as a progress row, so early on the Look card runs about two and a half screens (same pattern as the canvases). |
| VIA-settings-7e5ca201 | settings | low | new | lib/ui/settings\_screen.dart\:678 | Drill option names shrink to fit three columns, so at large system text 'Holographic' and 'Golden shine' render below her text size. |
| VIA-settings-975fc607 | settings | low | fixed | lib/ui/settings\_screen.dart\:315 | Unselected Canvas and Drills options have no border or fill, so their tap bounds are not visible. Pre-existing (Argon again). |
| VIA-settings-af984119 | settings | low | fixed | lib/ui/settings\_screen.dart\:69 | Settings says Drills while the Vibration caption says beads (wording from main). |
| VIA-settings-b8a877b3 | settings | low | new | lib/ui/settings\_screen.dart\:600 | On locked drill shapes and finishes the lock icon sits over most of the 44 px preview, so Glitter, Pastel and Holographic look alike in the grid (the locked row below shows each in full color). |
| VIA-settings-b9c9aed9 | settings | low | open | lib/ui/settings\_screen.dart\:410 | Locked canvases show in the grid and again as progress rows, so the Look card grows on small phones. |
| VIA-settings-cb99352a | settings | low | open | lib/ui/settings\_screen.dart\:153 | Trailing icons differ in style and optical size. |
| VIA-settings-fa05bce2 | settings | low | open | lib/ui/settings\_screen.dart | Swatch ring is faint on locked (dimmed) swatches and on the selected Strawberry swatch. |
| VIA-sort-15cb250a | sort | med | open | lib/ui/sort/sort\_tray.dart\:73 | Empty tray slots use muted at 60% instead of --outline; --outline on --tint is about 1.1\:1 and the slots would vanish. |
| VIA-sort-1e27ace6 | sort | low | fixed | lib/ui/star\_meter.dart\:33 | Sort's 3-star line reads '… left for 3 stars · no shakes', not the target's '… · a shake costs the 3rd star'. It was shortened so it fits on one line at 360 dp. |
| VIA-sort-2f359c0e | sort | low | fixed | lib/ui/sort/sort\_layout.dart\:106 | At 360 dp the Hold-to-peek card covers about 2x4 beads at the top left of the board. This predates PAP-8\: the before build overlaps by about the same amount, and the meter adds about 13 dp. |
| VIA-sort-3d265aa9 | sort | low | open | lib/ui/sort/sort\_layout.dart | The Hold to peek card covers the top-left beads at the default fit. |
| VIA-sort-919b6275 | sort | low | fixed | lib/ui/star\_meter.dart\:140 | The last-chance warning differs only by primary color; the star at risk looks the same as the others. |
| VIA-sort-f202061c | sort | low | fixed | lib/ui/star\_meter.dart\:95 | At 2x font the line fills the width while the 16 dp stars stay fixed. The line stays one line and readable (verified on device after the minHeight fix). |
| VIA-sweets-course-13334bc9 | sweets-course | low | fixed | lib/ui/theme/tokens.dart | Dark-mode level cards sit close to the page colour with a faint outline (pre-existing tokens). |
| VIA-sweets-course-3a2222cc | sweets-course | med | fixed | lib/ui/theme/paw\_widgets.dart\:787 | In dark mode the selected Paint/Sort segment uses the surface colour, darker than the track, so selection rests on the pink label (pre-existing, every course; seen on Garden too). |
| VIA-sweets-course-45896e67 | sweets-course | low | fixed | lib/ui/gem\_style.dart\:274 | Finished Easy tiles show dark cell gaps in dark mode; Hard and Extreme show none (pre-existing, all courses). |
| VIA-sweets-course-49a286f0 | sweets-course | low | open | lib/ui/course\_screen.dart\:217 | Counts use several formats\: 60 / 120, 5/5 · 15 of 15 stars, 20 of 20 (pre-existing). |
| VIA-sweets-course-7b844b0b | sweets-course | low | rejected | lib/ui/theme/paw\_widgets.dart\:787 | After PAP-106 the dark selected segment is lighter than the track (raised \#4a3b35 on tint \#372b26, 1.28\:1); Argon still wants a 1px border and a dimmer unselected label. |
| VIA-sweets-course-a02397e6 | sweets-course | low | rejected | design/assets/puzzle\_sweets\_donut.png | Donut touches the tile edges; cream puff silhouette is busy; train wheels blend into the red ground. |
| VIA-unlock-celebration-92d6e35b | unlock-celebration | low | new | lib/ui/unlock\_celebration.dart\:179 | The board's primary action is 'Try it now'; the build uses 'See my unlocks' because most rewards have no content yet, and leaving from the finish screen goes Home anyway. |
| VIA-unlocks-b9b8c3e0 | unlocks | low | fixed | lib/main.dart\:40 | The app has no dark theme yet, so dark screenshots cannot be taken. Colors come from ColorScheme, so the new screens follow one when PAP-20 adds it. |
| VIA-unlocks-ba02ff9c | unlocks | low | fixed | lib/ui/unlocks\_screen.dart\:54 | The same gold star marks total stars on Home and three-star pictures on Unlocks. |
| VIA-unlocks-bc103898 | unlocks | med | fixed | lib/ui/unlocks\_screen.dart\:332 | The PAP-19 board ends each earned row with a tonal 'Use' / 'Try it' button. The build has none\: only frames have content yet, and frames are picked when saving from Gallery or the finish sheet, so there is nothing to use from here. |
| VIA-unlocks-c5808877 | unlocks | low | new | lib/ui/unlocks\_screen.dart | Unlocks copy mixes Background and Canvas. |
| VIA-unlocks-de3de95e | unlocks | low | fixed | lib/ui/unlocks\_screen.dart\:326 | Short forms vary\: '7 three-star', 'at 5 three-star', '3 more three-star pictures'. |
| VIA-unlocks-f6c2b39d | unlocks | low | open | lib/ui/unlocks\_screen.dart\:46 | At 360 pt width and 2.0x text scale, the Unlocks AppBar title and three-star chip overflow by 13 px (pre-existing; out of PAP-111 scope). |
| VIA-vocaloid-course-a39285ba | vocaloid-course | med | rejected | lib/ui/course\_screen.dart\:53 | Scrolled to Hard and Extreme, the header scrolls off and tiles pass under the status bar with only a light blur (all courses, pre-existing; PAP-112). |
<!-- via:ledger:end -->
