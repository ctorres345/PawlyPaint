import 'dart:convert';
import 'dart:io' show File;
import 'dart:math' as math;
import 'dart:typed_data';
import 'dart:ui' as ui;
import 'dart:ui' show Color, Offset, Size;

import 'package:audio_session/audio_session.dart' as session;
import 'package:audioplayers/audioplayers.dart' show AVAudioSessionCategory, AndroidAudioFocus;
import 'package:flutter_test/flutter_test.dart';
import 'package:pawlypaint/data/courses.dart';
import 'package:pawlypaint/data/tutorial.dart';
import 'package:pawlypaint/data/color_distance.dart';
import 'package:pawlypaint/logic/boosters.dart';
import 'package:pawlypaint/logic/line.dart';
import 'package:pawlypaint/logic/patches.dart';
import 'package:pawlypaint/logic/scoring.dart';
import 'package:pawlypaint/logic/sort_game.dart';
import 'package:pawlypaint/logic/time_attack.dart';
import 'package:pawlypaint/models/puzzle.dart';
import 'package:pawlypaint/state/achievements.dart';
import 'package:pawlypaint/state/game_controller.dart';
import 'package:pawlypaint/state/music.dart';
import 'package:pawlypaint/state/progress_store.dart';
import 'package:pawlypaint/state/sort_controller.dart';
import 'package:pawlypaint/ui/board.dart';
import 'package:shared_preferences/shared_preferences.dart';

import 'support/pictures.dart';

const _classicsSignaturesOn946505c = {
  'classics-heart': 3728780007,
  'classics-paw': 2615204936,
  'classics-sun': 97223741,
  'classics-mushroom': 4015118218,
  'classics-cherries': 3159631955,
  'classics-cat': 975281129,
  'classics-daisy': 3347809080,
  'classics-strawberry': 1472868940,
  'classics-rainbow': 2064459959,
  'classics-cupcake': 861972975,
  'classics-sunset': 210476463,
  'classics-butterfly': 718674998,
  'classics-puppy': 1929670956,
  'classics-tulips': 1440014892,
  'classics-moonlight': 2939645855,
  'classics-heart-balloons': 2651232795,
  'classics-picnic': 4221516424,
  'classics-yarn-kitten': 2743553568,
  'classics-carousel': 1514792023,
  'classics-fireside': 765162672,
};

/// The PNGs `tool/art_to_puzzle.py --build` wrote for PAP-117 (PAP-84 redrew 6,
/// PAP-117 cupcake, 13 still the PAP-90 build). Rebuild and update these together; `--check` fails a PNG that no longer matches the build.
const _classicsSignaturesPap117 = {
  'classics-heart': 1392959249,
  'classics-paw': 774850090,
  'classics-sun': 806208210,
  'classics-mushroom': 1368195161,
  'classics-cherries': 1699947750,
  'classics-cat': 1261436448,
  'classics-daisy': 3297782836,
  'classics-strawberry': 1599993493,
  'classics-rainbow': 140702928,
  'classics-cupcake': 2745025621,
  'classics-sunset': 3723501028,
  'classics-butterfly': 1894858864,
  'classics-puppy': 7940537,
  'classics-tulips': 4090360064,
  'classics-moonlight': 2715680916,
  'classics-heart-balloons': 3953270025,
  'classics-picnic': 2123930727,
  'classics-yarn-kitten': 2333614417,
  'classics-carousel': 743932023,
  'classics-fireside': 3744921368,
};

const _shippedClassicsTitles = {
  Difficulty.easy: {
    'classics-heart': 'Sweetheart',
    'classics-paw': 'Little Paw',
    'classics-sun': 'Sunny Day',
    'classics-mushroom': 'Forest Friend',
    'classics-cherries': 'Cherry Pair',
  },
  Difficulty.medium: {
    'classics-cat': 'Curious Cat',
    'classics-daisy': 'Daisy',
    'classics-strawberry': 'Berry Picnic',
    'classics-rainbow': 'After the Rain',
    'classics-cupcake': 'Party Cupcake',
  },
  Difficulty.hard: {
    'classics-sunset': 'Golden Hour',
    'classics-butterfly': 'Garden Flutter',
    'classics-puppy': 'Best Buddy',
    'classics-tulips': 'Tulip Bouquet',
    'classics-moonlight': 'Moonlit Watch',
  },
  Difficulty.extreme: {
    'classics-heart-balloons': 'Heart Balloons',
    'classics-picnic': 'Picnic Day',
    'classics-yarn-kitten': 'Yarn Kitten',
    'classics-carousel': 'Carousel',
    'classics-fireside': 'Fireside Nap',
  },
};

/// The Animal Friends PNGs as built for PAP-90 (`tool/art_to_puzzle.py --build`).
const _animalsSignaturesPap90 = {
  'animals-fish': 4243917694,
  'animals-bunny': 3653349124,
  'animals-chick': 1178981897,
  'animals-ladybug': 3466588161,
  'animals-snail': 2655977142,
  'animals-fox': 1969434419,
  'animals-penguin': 1395627635,
  'animals-owl': 2883604531,
  'animals-frog': 3779980455,
  'animals-whale': 4180409177,
  'animals-panda': 2623949840,
  'animals-turtle': 357202606,
  'animals-hedgehog': 1587464250,
  'animals-parrot': 212208763,
  'animals-bee': 637629399,
  'animals-hamster': 2383744505,
  'animals-koala': 193548523,
  'animals-otter': 1879983490,
  'animals-lion': 48514716,
  'animals-elephant': 4161769942,
};

const _animalsSignaturesOnC3d419c = {
  'animals-fish': 1091662782,
  'animals-bunny': 1790975287,
  'animals-chick': 1616925488,
  'animals-ladybug': 866513673,
  'animals-snail': 339196326,
  'animals-fox': 1846508386,
  'animals-penguin': 2644783494,
  'animals-owl': 3708319917,
  'animals-frog': 874769652,
  'animals-whale': 3977707737,
  'animals-panda': 1965792974,
  'animals-turtle': 882927525,
  'animals-hedgehog': 3860074675,
  'animals-parrot': 3395951870,
  'animals-bee': 1171730085,
  'animals-hamster': 1497062827,
  'animals-koala': 1115337388,
  'animals-otter': 2656259969,
  'animals-lion': 4025904004,
  // The fawn's shape-art signature: the elephant replaced the fawn in PAP-79.
  'animals-elephant': 1160852052,
};

const _shippedAnimalsTitles = {
  Difficulty.easy: {
    'animals-fish': 'Goldie',
    'animals-bunny': 'Bun Bun',
    'animals-chick': 'Peep',
    'animals-ladybug': 'Lucky Bug',
    'animals-snail': 'Slowpoke',
  },
  Difficulty.medium: {
    'animals-fox': 'Clever Fox',
    'animals-penguin': 'Waddles',
    'animals-owl': 'Night Owl',
    'animals-frog': 'Lily Hopper',
    'animals-whale': 'Big Blue',
  },
  Difficulty.hard: {
    'animals-panda': 'Bamboo Bear',
    'animals-turtle': 'Sea Wanderer',
    'animals-hedgehog': 'Prickles',
    'animals-parrot': 'Polly',
    'animals-bee': 'Busy Bee',
  },
  Difficulty.extreme: {
    'animals-hamster': 'Teacup Hamster',
    'animals-koala': 'Sleepy Koala',
    'animals-otter': 'Otter Float',
    'animals-lion': 'Little Lion',
    'animals-elephant': 'Little Trunk',
  },
};

/// The Garden PNGs as built for PAP-80 (`tool/art_to_puzzle.py --build`).
const _gardenSignaturesPap80 = {
  'garden-tulip': 2909273064,
  'garden-leaf': 3314360917,
  'garden-cactus': 462232496,
  'garden-sprout': 1114336019,
  'garden-acorn': 2501286341,
  'garden-sunflower': 729660324,
  'garden-rose': 3762914383,
  'garden-watering-can': 3740550841,
  'garden-carrot': 3712327314,
  'garden-birdhouse': 3445118054,
  'garden-cherry-blossom': 1678031043,
  'garden-apple-tree': 2311083530,
  'garden-sunflower-fence': 1257857462,
  'garden-snail-leaf': 580415940,
  'garden-strawberry-patch': 735364734,
  'garden-mushroom-cottage': 4041981134,
  'garden-butterfly-meadow': 705026422,
  'garden-garden-fountain': 3911457576,
  'garden-garden-gate': 982870412,
  'garden-tree-house': 365710672,
};

const _gardenSignaturesOn79a0a71 = {
  'garden-tulip': 989122945,
  'garden-leaf': 1133854211,
  'garden-cactus': 3427310046,
  'garden-sprout': 2024097716,
  'garden-acorn': 3238606201,
  'garden-sunflower': 3944940354,
  'garden-rose': 1965377929,
  'garden-watering-can': 3717878570,
  'garden-carrot': 3418282829,
  'garden-birdhouse': 2764908668,
  'garden-cherry-blossom': 841284851,
  'garden-apple-tree': 3453492028,
  'garden-mushroom-cottage': 2158836900,
  'garden-butterfly-meadow': 621836762,
  // PAP-80 replaced six pictures; each new slug carries the shape-art signature
  // of the picture it replaced (lotus, gnome, lavender, pumpkin patch, rose arbor, greenhouse).
  'garden-sunflower-fence': 4222834385,
  'garden-snail-leaf': 170675947,
  'garden-strawberry-patch': 819866563,
  'garden-garden-fountain': 3255766473,
  'garden-garden-gate': 2291095166,
  'garden-tree-house': 3531938102,
};

const _shippedGardenTitles = {
  Difficulty.easy: {
    'garden-tulip': 'First Tulip',
    'garden-leaf': 'Fresh Leaf',
    'garden-cactus': 'Spiky Pal',
    'garden-sprout': 'Little Sprout',
    'garden-acorn': 'Acorn',
  },
  Difficulty.medium: {
    'garden-sunflower': 'Sunflower',
    'garden-rose': 'Garden Rose',
    'garden-watering-can': 'Watering Can',
    'garden-carrot': 'Crunchy Carrot',
    'garden-birdhouse': 'Birdhouse',
  },
  Difficulty.hard: {
    'garden-cherry-blossom': 'Sakura',
    'garden-apple-tree': 'Apple Tree',
    'garden-sunflower-fence': 'Sunny Fence',
    'garden-snail-leaf': 'Slow Morning',
    'garden-strawberry-patch': 'Berry Patch',
  },
  Difficulty.extreme: {
    'garden-mushroom-cottage': 'Mushroom Cottage',
    'garden-butterfly-meadow': 'Butterfly Meadow',
    'garden-garden-fountain': 'Garden Fountain',
    'garden-garden-gate': 'Secret Gate',
    'garden-tree-house': 'Tree House',
  },
};

/// The Sweet Treats PNGs as built for PAP-81 (`tool/art_to_puzzle.py --build`).
const _sweetsSignaturesPap81 = {
  'sweets-peppermint': 1199734133,
  'sweets-strawberry': 2251618898,
  'sweets-donut': 3679820786,
  'sweets-cupcake': 606578410,
  'sweets-heart-cookie': 185895301,
  'sweets-cream-puff': 924638139,
  'sweets-cake-slice': 4291968345,
  'sweets-waffle': 3318877706,
  'sweets-gingerbread': 3589850932,
  'sweets-pudding': 3569980090,
  'sweets-cookie-jar': 1419083885,
  'sweets-taiyaki': 861005459,
  'sweets-wish-cupcake': 2111903714,
  'sweets-melon-pan': 1457815158,
  'sweets-cooling-pie': 1142070181,
  'sweets-celebration-cake': 2323132846,
  'sweets-roll-cake': 321785075,
  'sweets-cookie-express': 1274144972,
  'sweets-strawberry-cake': 1515462747,
  'sweets-tea-trolley': 3199528012,
};

const _sweetsSignaturesOn118e87a = {
  'sweets-donut': 2226287614,
  'sweets-cake-slice': 392053709,
  'sweets-gingerbread': 1670812009,
  'sweets-pudding': 1592590378,
  // PAP-81: each swapped slug keeps the shape-art signature of the picture it replaced, in the same slot.
  'sweets-peppermint': 1437030499,
  'sweets-strawberry': 2425677347,
  'sweets-cupcake': 115320228,
  'sweets-heart-cookie': 2909905764,
  'sweets-cream-puff': 1716039791,
  'sweets-waffle': 503868162,
  'sweets-cookie-jar': 873377620,
  'sweets-taiyaki': 491113427,
  'sweets-wish-cupcake': 3252136037,
  'sweets-melon-pan': 3117038444,
  'sweets-cooling-pie': 2008732655,
  'sweets-celebration-cake': 260539042,
  'sweets-roll-cake': 2867099801,
  'sweets-cookie-express': 2199517251,
  'sweets-strawberry-cake': 2541998833,
  'sweets-tea-trolley': 3865926248,
};

const _shippedSweetsTitles = {
  Difficulty.easy: {
    'sweets-peppermint': 'Peppermint Swirl',
    'sweets-strawberry': 'Sweet Berry',
    'sweets-donut': 'Sprinkle Donut',
    'sweets-cupcake': 'Cherry Cupcake',
    'sweets-heart-cookie': 'Heart Cookie',
  },
  Difficulty.medium: {
    'sweets-cream-puff': 'Cream Puff',
    'sweets-cake-slice': 'Strawberry Shortcake',
    'sweets-waffle': 'Syrup Waffle',
    'sweets-gingerbread': 'Ginger Friend',
    'sweets-pudding': 'Caramel Pudding',
  },
  Difficulty.hard: {
    'sweets-cookie-jar': 'Cookie Jar',
    'sweets-taiyaki': 'Taiyaki Twins',
    'sweets-wish-cupcake': 'Make a Wish',
    'sweets-melon-pan': 'Melon Bun',
    'sweets-cooling-pie': 'Cooling Pie',
  },
  Difficulty.extreme: {
    'sweets-celebration-cake': 'Celebration Cake',
    'sweets-roll-cake': 'Swiss Roll',
    'sweets-cookie-express': 'Cookie Express',
    'sweets-strawberry-cake': 'Strawberry Crown',
    'sweets-tea-trolley': 'Tea Trolley',
  },
};

/// The Cat Café PNGs as built for PAP-82 (`tool/art_to_puzzle.py --build`).
const _catcafeSignaturesPap82 = {
  'catcafe-cafe-cat': 3228726946,
  'catcafe-milk-bottle': 4188229156,
  'catcafe-cat-mug': 1040029872,
  'catcafe-cat-bell': 133783566,
  'catcafe-cat-cookie': 1800610379,
  'catcafe-kitten': 1677674740,
  'catcafe-black-cat': 1777897664,
  'catcafe-yarn-pounce': 3735074074,
  'catcafe-siamese': 2362645331,
  'catcafe-tuxedo-cat': 1213387732,
  'catcafe-cat-basket': 2129083004,
  'catcafe-box-cat': 4217686851,
  'catcafe-calico': 2488971614,
  'catcafe-cake-thief': 1574192389,
  'catcafe-book-nook': 3353581852,
  'catcafe-sunny-window': 3393842239,
  'catcafe-autumn-terrace': 3448237692,
  'catcafe-reading-corner': 1388421852,
  'catcafe-welcome': 1181807472,
  'catcafe-sweet-shift': 427415862,
};

/// The Cat Café pictures' shape-art signatures at 069869d.
const _catcafeSignaturesOn069869d = {
  'catcafe-cafe-cat': 54039001,
  'catcafe-box-cat': 424581122,
  'catcafe-calico': 1410362511,
  // PAP-82: these 17 new slugs (Cesar's Nov 30 picks) carry the shape-art signature of the picture they replaced.
  'catcafe-milk-bottle': 1567192369,
  'catcafe-cat-mug': 3516164635,
  'catcafe-cat-bell': 3914483108,
  'catcafe-cat-cookie': 3744888583,
  'catcafe-kitten': 1180510145,
  'catcafe-black-cat': 208815455,
  'catcafe-yarn-pounce': 2154385300,
  'catcafe-siamese': 2715240899,
  'catcafe-tuxedo-cat': 3726690329,
  'catcafe-cat-basket': 3795476619,
  'catcafe-cake-thief': 2989152693,
  'catcafe-book-nook': 917268965,
  'catcafe-sunny-window': 2183551110,
  'catcafe-autumn-terrace': 1023770978,
  'catcafe-reading-corner': 2590429846,
  'catcafe-welcome': 2020356339,
  'catcafe-sweet-shift': 54445549,
};

const _shippedCatcafeTitles = {
  Difficulty.easy: {
    'catcafe-cafe-cat': 'Café Cat',
    'catcafe-milk-bottle': 'Milk Bottle',
    'catcafe-cat-mug': 'Cat Mug',
    'catcafe-cat-bell': 'Jingle Bell',
    'catcafe-cat-cookie': 'Cat Cookie',
  },
  Difficulty.medium: {
    'catcafe-kitten': 'Kitten',
    'catcafe-black-cat': 'Black Cat',
    'catcafe-yarn-pounce': 'Yarn Pounce',
    'catcafe-siamese': 'Siamese',
    'catcafe-tuxedo-cat': 'Tuxedo Cat',
  },
  Difficulty.hard: {
    'catcafe-cat-basket': 'Basket Nap',
    'catcafe-box-cat': 'If I Fits',
    'catcafe-calico': 'Calico',
    'catcafe-cake-thief': 'Cake Thief',
    'catcafe-book-nook': 'Book Nook',
  },
  Difficulty.extreme: {
    'catcafe-sunny-window': 'Sunny Window',
    'catcafe-autumn-terrace': 'Autumn Terrace',
    'catcafe-reading-corner': 'Reading Corner',
    'catcafe-welcome': 'Welcome In',
    'catcafe-sweet-shift': 'Sweet Shift',
  },
};

/// The Blocky World PNGs as built for PAP-83 (`tool/art_to_puzzle.py --build`).
const _minecraftSignaturesPap83 = {
  'minecraft-grass-block': 3061561795,
  'minecraft-creeper-face': 1193730906,
  'minecraft-diamond': 2455569287,
  'minecraft-golden-apple': 4072562401,
  'minecraft-torch': 3903856812,
  'minecraft-chest': 2114514464,
  'minecraft-diamond-sword': 3731713425,
  'minecraft-furnace': 4045415561,
  'minecraft-pig-face': 2082958778,
  'minecraft-cake': 479417216,
  'minecraft-pig-pen': 1097413278,
  'minecraft-creeper': 1606694302,
  'minecraft-chicken': 953626983,
  'minecraft-sheep': 1690158086,
  'minecraft-bee': 2376144572,
  'minecraft-cow': 4225451297,
  'minecraft-ghast': 1573666768,
  'minecraft-panda': 3096766952,
  'minecraft-village-house': 3918736729,
  'minecraft-fox': 1482329515,
};

const _minecraftSignaturesOn069869d = {
  'minecraft-grass-block': 2182002551,
  'minecraft-diamond': 1689588486,
  'minecraft-torch': 1008913954,
  'minecraft-cake': 1487214989,
  'minecraft-sheep': 3597683974,
  'minecraft-ghast': 2735659556,
  // PAP-83: these 14 new slugs carry the shape-art signature of the picture they replaced.
  'minecraft-creeper-face': 252026074,
  'minecraft-golden-apple': 2206184392,
  'minecraft-chest': 4259153403,
  'minecraft-diamond-sword': 2500349348,
  'minecraft-furnace': 2899322305,
  'minecraft-pig-face': 1528645079,
  'minecraft-pig-pen': 3190754948,
  'minecraft-creeper': 649772852,
  'minecraft-chicken': 1037218150,
  'minecraft-bee': 1339406386,
  'minecraft-cow': 2310884050,
  'minecraft-panda': 4232059763,
  'minecraft-village-house': 3467956005,
  'minecraft-fox': 1647923549,
};

const _shippedMinecraftTitles = {
  Difficulty.easy: {
    'minecraft-grass-block': 'Grass Block',
    'minecraft-creeper-face': 'Sssurprise',
    'minecraft-diamond': 'Shiny Diamond',
    'minecraft-golden-apple': 'Golden Apple',
    'minecraft-torch': 'Torch',
  },
  Difficulty.medium: {
    'minecraft-chest': 'Treasure Chest',
    'minecraft-diamond-sword': 'Diamond Sword',
    'minecraft-furnace': 'Cozy Furnace',
    'minecraft-pig-face': 'Oink',
    'minecraft-cake': 'Block Cake',
  },
  Difficulty.hard: {
    'minecraft-pig-pen': 'Pig Pen',
    'minecraft-creeper': 'Creeper Sneak',
    'minecraft-chicken': 'Cluck',
    'minecraft-sheep': 'Woolly',
    'minecraft-bee': 'Buzz Buzz',
  },
  Difficulty.extreme: {
    'minecraft-cow': 'Moo',
    'minecraft-ghast': 'Crying Ghast',
    'minecraft-panda': 'Bamboo Snack',
    'minecraft-village-house': 'Village Sunset',
    'minecraft-fox': 'Snowy Fox',
  },
};

/// The K-Pop Stage PNGs as built for PAP-86 (`tool/art_to_puzzle.py --build`).
const _kpopSignaturesPap86 = {
  'kpop-lightstick': 331426135,
  'kpop-earphones': 3082915623,
  'kpop-bow': 341192462,
  'kpop-dome-lightstick': 1998920923,
  'kpop-finger-heart': 2931019020,
  'kpop-idol-girl': 2154459466,
  'kpop-rapper': 4045668656,
  'kpop-bunny-hat': 1628014571,
  'kpop-idol-pigtails': 1100616203,
  'kpop-idol-blue-hair': 723161095,
  'kpop-dance-practice': 3132895631,
  'kpop-comeback': 1810934310,
  'kpop-idol-sing': 1230758944,
  'kpop-idol-heart': 529345770,
  'kpop-idol-cat-ears': 3185436304,
  'kpop-award-night': 2757361223,
  'kpop-encore': 1111459076,
  'kpop-rooftop': 1870820687,
  'kpop-concert-solo': 832320791,
  'kpop-fan-sign': 3366919377,
};

/// Each K-Pop Stage picture's signature before PAP-86 (for a new slug, the shape-art picture it replaced at 15207d0), so a save made on it must not resume on the PNG.
const _kpopSignaturesOn15207d0 = {
  'kpop-lightstick': 3866318760,
  'kpop-finger-heart': 3001005860,
  'kpop-dance-practice': 1435585268,
  'kpop-award-night': 2439735607,
  // PAP-86: these 16 new slugs (Cesar's Nov 30 picks) carry the shape-art signature of the picture they replaced.
  'kpop-earphones': 3325688874,
  'kpop-bow': 2429751762,
  'kpop-dome-lightstick': 488750514,
  'kpop-idol-girl': 796460841,
  'kpop-rapper': 1705022868,
  'kpop-bunny-hat': 2354201024,
  'kpop-idol-pigtails': 2861417607,
  'kpop-idol-blue-hair': 1431392134,
  'kpop-comeback': 3169057373,
  'kpop-idol-sing': 1968964544,
  'kpop-idol-heart': 3155458004,
  'kpop-idol-cat-ears': 1871545415,
  'kpop-encore': 3061424270,
  'kpop-rooftop': 1208424388,
  'kpop-concert-solo': 2535749112,
  'kpop-fan-sign': 2364478683,
};

const _shippedKpopTitles = {
  Difficulty.easy: {
    'kpop-lightstick': 'Lightstick',
    'kpop-earphones': 'Headphones',
    'kpop-bow': 'Hair Bow',
    'kpop-dome-lightstick': 'Dome Light',
    'kpop-finger-heart': 'Finger Heart',
  },
  Difficulty.medium: {
    'kpop-idol-girl': 'Main Vocal',
    'kpop-rapper': 'Main Rapper',
    'kpop-bunny-hat': 'Bunny Hat',
    'kpop-idol-pigtails': 'Pink Twintails',
    'kpop-idol-blue-hair': 'Blue Hair',
  },
  Difficulty.hard: {
    'kpop-dance-practice': 'Dance Practice',
    'kpop-comeback': 'Comeback Stage',
    'kpop-idol-sing': 'Solo',
    'kpop-idol-heart': 'Big Heart',
    'kpop-idol-cat-ears': 'Cat Ears',
  },
  Difficulty.extreme: {
    'kpop-award-night': 'Award Night',
    'kpop-encore': 'Encore Fireworks',
    'kpop-rooftop': 'Rooftop Stage',
    'kpop-concert-solo': 'Center Stage',
    'kpop-fan-sign': 'Fan Sign',
  },
};

/// The Virtual Stage PNGs as built for PAP-85 (`tool/art_to_puzzle.py --build`).
const _vocaloidSignaturesPap85 = {
  'vocaloid-leek': 365460820,
  'vocaloid-note': 313578240,
  'vocaloid-microphone': 2571161206,
  'vocaloid-orange': 3011711659,
  'vocaloid-clef': 3028628953,
  'vocaloid-miku': 1341695985,
  'vocaloid-rin': 961563712,
  'vocaloid-kaito': 3928144764,
  'vocaloid-meiko': 3011124532,
  'vocaloid-hachune': 1028117473,
  'vocaloid-miku-sing': 272708811,
  'vocaloid-miku-leek': 810748663,
  'vocaloid-sakura-miku': 4118860816,
  'vocaloid-senbonzakura': 4174263464,
  'vocaloid-world-is-mine': 833657776,
  'vocaloid-road-roller': 3035437551,
  'vocaloid-snow-miku': 2450795279,
  'vocaloid-meiko-encore': 280553608,
  'vocaloid-gumi': 1810988505,
  'vocaloid-moon-song': 3945843253,
};

/// The Virtual Stage pictures' shape-art signatures at aca5887.
const _vocaloidSignaturesOnAca5887 = {
  'vocaloid-leek': 3706214533,
  'vocaloid-note': 1678280479,
  'vocaloid-microphone': 1906889692,
  'vocaloid-orange': 720915656,
  'vocaloid-miku': 539146109,
  'vocaloid-rin': 4218413818,
  'vocaloid-kaito': 2513507060,
  'vocaloid-sakura-miku': 2431349240,
  'vocaloid-road-roller': 1171603585,
  'vocaloid-snow-miku': 4293830920,
  // PAP-85: these 10 new slugs (Cesar's Nov 30 picks) carry the shape-art signature of the picture they replaced.
  'vocaloid-clef': 4156637311, // headphones
  'vocaloid-meiko': 2311144363, // len
  'vocaloid-hachune': 2843574750, // luka
  'vocaloid-miku-sing': 3803271579, // miku-live
  'vocaloid-miku-leek': 106720673, // twins
  'vocaloid-senbonzakura': 3146108595, // concert
  'vocaloid-world-is-mine': 2226224019, // kaito-ice-cream
  'vocaloid-meiko-encore': 1990591816, // meiko-stage
  'vocaloid-gumi': 3234281894, // luka-tuna
  'vocaloid-moon-song': 2251972072, // moonlit
};

const _shippedVocaloidTitles = {
  Difficulty.easy: {
    'vocaloid-leek': 'Leek Swing',
    'vocaloid-note': 'Melody',
    'vocaloid-microphone': 'On Stage',
    'vocaloid-orange': 'Sunny Orange',
    'vocaloid-clef': 'Treble Clef',
  },
  Difficulty.medium: {
    'vocaloid-miku': 'Miku',
    'vocaloid-rin': 'Rin',
    'vocaloid-kaito': 'Kaito',
    'vocaloid-meiko': 'Meiko',
    'vocaloid-hachune': 'Hachune Miku',
  },
  Difficulty.hard: {
    'vocaloid-miku-sing': 'Miku Live',
    'vocaloid-miku-leek': 'Leek Spin',
    'vocaloid-sakura-miku': 'Sakura Miku',
    'vocaloid-senbonzakura': 'Senbonzakura',
    'vocaloid-world-is-mine': 'World Is Mine',
  },
  Difficulty.extreme: {
    'vocaloid-road-roller': 'Road Roller',
    'vocaloid-snow-miku': 'Snow Miku',
    'vocaloid-meiko-encore': 'Encore',
    'vocaloid-gumi': 'Gumi',
    'vocaloid-moon-song': 'Moonlit Melody',
  },
};

/// The Cozy Christmas PNGs as built for PAP-118 (`tool/art_to_puzzle.py --build`).
const _christmasSignaturesPap118 = {
  'christmas-golden-bell': 1871647120,
  'christmas-holly-sprig': 2244780192,
  'christmas-gift-box': 2927579077,
  'christmas-pine-tree': 1252472585,
  'christmas-knit-mitten': 509520732,
  'christmas-candle': 3921005402,
  'christmas-cocoa-mug': 3848962055,
  'christmas-holiday-wreath': 2630512748,
  'christmas-gingerbread-cookie': 1355385016,
  'christmas-yule-stocking': 1375647128,
  'christmas-gift-box-cat': 143371070,
  'christmas-winter-reindeer': 1940867786,
  'christmas-polar-skater': 4017996090,
  'christmas-twilight-snowman': 711894306,
  'christmas-yule-hearth': 2955379555,
  'christmas-tree-nap-cat': 1904623980,
  'christmas-sleigh-ride': 863126344,
  'christmas-snow-globe': 1958606043,
  'christmas-candy-cottage': 3081159682,
  'christmas-armchair-nap': 3040109666,
};

/// Cozy Christmas (PAP-118): a new course, so it has no shape-art saves to guard against.
const _shippedChristmasTitles = {
  Difficulty.easy: {
    'christmas-golden-bell': 'Golden Bell',
    'christmas-holly-sprig': 'Holly Berry',
    'christmas-gift-box': 'Wrapped Gift',
    'christmas-pine-tree': 'Mini Tree',
    'christmas-knit-mitten': 'Cozy Mitten',
  },
  Difficulty.medium: {
    'christmas-candle': 'Holiday Candle',
    'christmas-cocoa-mug': 'Hot Cocoa',
    'christmas-holiday-wreath': 'Holiday Wreath',
    'christmas-gingerbread-cookie': 'Gingerbread Cookie',
    'christmas-yule-stocking': 'Cat Stocking',
  },
  Difficulty.hard: {
    'christmas-gift-box-cat': 'Surprise Cat',
    'christmas-winter-reindeer': 'Winter Reindeer',
    'christmas-polar-skater': 'Ice Bear',
    'christmas-twilight-snowman': 'Dapper Snowman',
    'christmas-yule-hearth': 'Cozy Hearth',
  },
  Difficulty.extreme: {
    'christmas-tree-nap-cat': 'Tree Nap',
    'christmas-sleigh-ride': 'Moonlit Sleigh',
    'christmas-snow-globe': 'Snow Globe',
    'christmas-candy-cottage': 'Sweet Cottage',
    'christmas-armchair-nap': 'Holiday Nap',
  },
};

/// The Sea World PNGs as built for PAP-9 (`tool/art_to_puzzle.py --build`).
const _seaworldSignaturesPap9 = {
  'seaworld-little-crab': 4190024437,
  'seaworld-little-fish': 259574274,
  'seaworld-little-whale': 509985080,
  'seaworld-shell': 1043066912,
  'seaworld-starfish': 1887520398,
  'seaworld-dolphin': 2644288143,
  'seaworld-octopus-big': 3162699476,
  'seaworld-sea-turtle': 3373020697,
  'seaworld-seahorse': 1168420959,
  'seaworld-submarine': 2531556140,
  'seaworld-coral-reef': 4096840498,
  'seaworld-lighthouse': 196772989,
  'seaworld-sea-otter': 826613903,
  'seaworld-shark': 2490766606,
  'seaworld-treasure-chest': 2158321524,
  'seaworld-beach-day': 1275430230,
  'seaworld-fish-bowl': 1648620159,
  'seaworld-penguin-ice': 3847123580,
  'seaworld-sunken-ship': 1788397539,
  'seaworld-whale-song': 1717997025,
};

/// Sea World (PAP-9): a new course, so it has no shape-art saves to guard against.
const _shippedSeaworldTitles = {
  Difficulty.easy: {
    'seaworld-little-crab': 'Pinchy',
    'seaworld-little-fish': 'Clownfish',
    'seaworld-little-whale': 'Baby Whale',
    'seaworld-shell': 'Seashell',
    'seaworld-starfish': 'Starfish',
  },
  Difficulty.medium: {
    'seaworld-dolphin': 'Dolphin Leap',
    'seaworld-octopus-big': 'Wiggly Octopus',
    'seaworld-sea-turtle': 'Sea Turtle',
    'seaworld-seahorse': 'Seahorse',
    'seaworld-submarine': 'Little Sub',
  },
  Difficulty.hard: {
    'seaworld-coral-reef': 'Coral Reef',
    'seaworld-lighthouse': 'Lighthouse',
    'seaworld-sea-otter': 'Sea Otter',
    'seaworld-shark': 'Friendly Shark',
    'seaworld-treasure-chest': 'Treasure Chest',
  },
  Difficulty.extreme: {
    'seaworld-beach-day': 'Beach Day',
    'seaworld-fish-bowl': 'Fish Bowl',
    'seaworld-penguin-ice': 'Ice Floe',
    'seaworld-sunken-ship': 'Sunken Ship',
    'seaworld-whale-song': 'Whale Song',
  },
};

/// The Jungle PNGs as built for PAP-10 (`tool/art_to_puzzle.py --build`).
const _jungleSignaturesPap10 = {
  'jungle-avocado': 2382952401,
  'jungle-banana': 233928610,
  'jungle-frog-face': 2405590402,
  'jungle-little-snake': 3689142218,
  'jungle-toucan-face': 1068619281,
  'jungle-elephant': 951984796,
  'jungle-frog': 517137280,
  'jungle-hibiscus': 796058042,
  'jungle-monkey': 1217314303,
  'jungle-tiger-face': 3160543268,
  'jungle-gorilla': 2523554171,
  'jungle-lemur': 1115392950,
  'jungle-macaw': 3346071665,
  'jungle-red-panda': 842033606,
  'jungle-toucan': 500605947,
  'jungle-elephant-bath': 2504806231,
  'jungle-night-owl': 3603772115,
  'jungle-temple': 1053853264,
  'jungle-tiger-river': 2938767553,
  'jungle-waterfall': 3444794571,
};

/// Jungle (PAP-10): a new course, so it has no shape-art saves to guard against.
const _shippedJungleTitles = {
  Difficulty.easy: {
    'jungle-avocado': 'Avocado',
    'jungle-banana': 'Banana',
    'jungle-frog-face': 'Froggy',
    'jungle-little-snake': 'Little Snake',
    'jungle-toucan-face': 'Toucan Pal',
  },
  Difficulty.medium: {
    'jungle-elephant': 'Big Ears',
    'jungle-frog': 'Tree Frog',
    'jungle-hibiscus': 'Hibiscus',
    'jungle-monkey': 'Cheeky Monkey',
    'jungle-tiger-face': 'Tiger Cub',
  },
  Difficulty.hard: {
    'jungle-gorilla': 'Gentle Gorilla',
    'jungle-lemur': 'Ring-tail Lemur',
    'jungle-macaw': 'Macaw',
    'jungle-red-panda': 'Red Panda',
    'jungle-toucan': 'Toucan Perch',
  },
  Difficulty.extreme: {
    'jungle-elephant-bath': 'Elephant Bath',
    'jungle-night-owl': 'Moonlit Owl',
    'jungle-temple': 'Lost Temple',
    'jungle-tiger-river': 'Tiger Stream',
    'jungle-waterfall': 'Waterfall',
  },
};

/// The Retro Games PNGs as built for PAP-11 (`tool/art_to_puzzle.py --build`).
const _retroSignaturesPap11 = {
  'retro-bolt': 3834250380,
  'retro-cartridge': 3596846031,
  'retro-joystick': 502541562,
  'retro-pixel-heart': 2395425638,
  'retro-potion': 3509544706,
  'retro-camera': 3807953029,
  'retro-cassette': 289684394,
  'retro-handheld': 3616966451,
  'retro-trophy': 3862867994,
  'retro-ufo': 2986271661,
  'retro-boombox': 1590792580,
  'retro-retro-tv': 2769812052,
  'retro-robot': 2865064623,
  'retro-rocket': 2687178473,
  'retro-roller-skate': 3727157148,
  'retro-arcade-hall': 1966319221,
  'retro-desktop-pc': 2272370990,
  'retro-dungeon': 955233962,
  'retro-game-room': 2783029002,
  'retro-space-level': 1064294773,
};

/// Retro Games (PAP-11): a new course, so it has no shape-art saves to guard against.
const _shippedRetroTitles = {
  Difficulty.easy: {
    'retro-bolt': 'Power Bolt',
    'retro-cartridge': 'Game Cartridge',
    'retro-joystick': 'Joystick',
    'retro-pixel-heart': 'Pixel Heart',
    'retro-potion': 'Red Potion',
  },
  Difficulty.medium: {
    'retro-camera': 'Instant Camera',
    'retro-cassette': 'Mixtape',
    'retro-handheld': 'Pocket Console',
    'retro-trophy': 'High Score Cup',
    'retro-ufo': 'Flying Saucer',
  },
  Difficulty.hard: {
    'retro-boombox': 'Boombox',
    'retro-retro-tv': 'Old TV Set',
    'retro-robot': 'Toy Robot',
    'retro-rocket': 'Rocket Launch',
    'retro-roller-skate': 'Roller Skate',
  },
  Difficulty.extreme: {
    'retro-arcade-hall': 'Arcade Hall',
    'retro-desktop-pc': 'Home Computer',
    'retro-dungeon': 'Treasure Room',
    'retro-game-room': 'Game Room',
    'retro-space-level': 'Space Level',
  },
};

/// The Gardening PNGs as built for PAP-103 (`tool/art_to_puzzle.py --build`).
const _gardeningSignaturesPap103 = {
  'gardening-boots': 2144291354,
  'gardening-flower-pot': 2367382383,
  'gardening-radish': 3530625449,
  'gardening-seed-packet': 3102809456,
  'gardening-tomato': 824415576,
  'gardening-beehive': 1613467206,
  'gardening-corn': 1942667282,
  'gardening-eggplant': 1335814769,
  'gardening-ladybug': 1946053143,
  'gardening-scarecrow': 2472723666,
  'gardening-cabbage': 4116797069,
  'gardening-hedgehog': 2676339934,
  'gardening-herb-pots': 3359425364,
  'gardening-pumpkin': 1771646727,
  'gardening-shed': 2115333821,
  'gardening-farmers-market': 1424796313,
  'gardening-garden-cat': 434040803,
  'gardening-harvest-day': 655707256,
  'gardening-lantern-garden': 1719830117,
  'gardening-rabbit-raid': 2772438388,
};

/// Gardening (PAP-103): a new course, so it has no shape-art saves to guard against.
const _shippedGardeningTitles = {
  Difficulty.easy: {
    'gardening-boots': 'Rain Boots',
    'gardening-flower-pot': 'Seedling Pot',
    'gardening-radish': 'Radish',
    'gardening-seed-packet': 'Seed Packet',
    'gardening-tomato': 'Tomato',
  },
  Difficulty.medium: {
    'gardening-beehive': 'Beehive',
    'gardening-corn': 'Sweet Corn',
    'gardening-eggplant': 'Eggplant',
    'gardening-ladybug': 'Ladybug',
    'gardening-scarecrow': 'Scarecrow',
  },
  Difficulty.hard: {
    'gardening-cabbage': 'Cabbage',
    'gardening-hedgehog': 'Hedgehog',
    'gardening-herb-pots': 'Herb Pots',
    'gardening-pumpkin': 'Prize Pumpkin',
    'gardening-shed': 'Garden Shed',
  },
  Difficulty.extreme: {
    'gardening-farmers-market': 'Market Stall',
    'gardening-garden-cat': 'Garden Cat',
    'gardening-harvest-day': 'Harvest Day',
    'gardening-lantern-garden': 'Lantern Garden',
    'gardening-rabbit-raid': 'Rabbit Raid',
  },
};

/// The Tarot PNGs as built for PAP-104 (`tool/art_to_puzzle.py --build`).
const _tarotSignaturesPap104 = {
  'tarot-ace-cups': 3735807611,
  'tarot-ace-pentacles': 2563915893,
  'tarot-ace-swords': 2570415446,
  'tarot-judgement-horn': 716057115,
  'tarot-moon-card': 97201833,
  'tarot-death': 676499986,
  'tarot-devil': 817954572,
  'tarot-fool': 1270233395,
  'tarot-hermit': 1647321871,
  'tarot-magician': 3688662442,
  'tarot-emperor': 4181042811,
  'tarot-high-priestess': 2184126876,
  'tarot-judgement': 2262402997,
  'tarot-justice': 1543268643,
  'tarot-lovers': 737911110,
  'tarot-moon': 353614766,
  'tarot-star': 2919858039,
  'tarot-sun': 3490543699,
  'tarot-tower': 4129332063,
  'tarot-world': 776743570,
};

/// Tarot (PAP-104): a new course, so it has no shape-art saves to guard against.
const _shippedTarotTitles = {
  Difficulty.easy: {
    'tarot-ace-cups': 'Ace of Cups',
    'tarot-ace-pentacles': 'Ace of Pentacles',
    'tarot-ace-swords': 'Ace of Swords',
    'tarot-judgement-horn': 'Judgement Horn',
    'tarot-moon-card': 'Moon Card',
  },
  Difficulty.medium: {
    'tarot-death': 'Death',
    'tarot-devil': 'The Devil',
    'tarot-fool': 'The Fool',
    'tarot-hermit': 'The Hermit',
    'tarot-magician': 'The Magician',
  },
  Difficulty.hard: {
    'tarot-emperor': 'The Emperor',
    'tarot-high-priestess': 'The High Priestess',
    'tarot-judgement': 'Judgement',
    'tarot-justice': 'Justice',
    'tarot-lovers': 'The Lovers',
  },
  Difficulty.extreme: {
    'tarot-moon': 'The Moon',
    'tarot-star': 'The Star',
    'tarot-sun': 'The Sun',
    'tarot-tower': 'The Tower',
    'tarot-world': 'The World',
  },
};

const _pngCourses = {
  'classics': (_classicsSignaturesOn946505c, _shippedClassicsTitles),
  'animals': (_animalsSignaturesOnC3d419c, _shippedAnimalsTitles),
  'garden': (_gardenSignaturesOn79a0a71, _shippedGardenTitles),
  'sweets': (_sweetsSignaturesOn118e87a, _shippedSweetsTitles),
  'catcafe': (_catcafeSignaturesOn069869d, _shippedCatcafeTitles),
  'minecraft': (_minecraftSignaturesOn069869d, _shippedMinecraftTitles),
  'kpop': (_kpopSignaturesOn15207d0, _shippedKpopTitles),
  'vocaloid': (_vocaloidSignaturesOnAca5887, _shippedVocaloidTitles),
  'christmas': (null, _shippedChristmasTitles),
  'seaworld': (null, _shippedSeaworldTitles),
  'jungle': (null, _shippedJungleTitles),
  'retro': (null, _shippedRetroTitles),
  'gardening': (null, _shippedGardeningTitles),
  'tarot': (null, _shippedTarotTitles),
};

const _pngGrid = {Difficulty.easy: 16, Difficulty.medium: 24, Difficulty.hard: 32, Difficulty.extreme: 40};
const _pngColorLimit = {Difficulty.easy: 6, Difficulty.medium: 8, Difficulty.hard: 12, Difficulty.extreme: 16};

/// The PNG's pixels as 0xAARRGGBB, read by the engine's own decoder.
Future<List<int>> _pixels(String path) async {
  final codec = await ui.instantiateImageCodec(File(path).readAsBytesSync());
  final image = (await codec.getNextFrame()).image;
  final data = (await image.toByteData(format: ui.ImageByteFormat.rawRgba))!;
  return [
    for (var i = 0; i < image.width * image.height; i++)
      data.getUint8(i * 4 + 3) << 24 |
          data.getUint8(i * 4) << 16 |
          data.getUint8(i * 4 + 1) << 8 |
          data.getUint8(i * 4 + 2),
  ];
}

Puzzle _tiny() => Puzzle(
      id: 't',
      title: 'Tiny',
      width: 2,
      height: 2,
      cells: Uint8List.fromList([0, 1, 1, 1]),
      palette: const [Color(0xFF000000), Color(0xFFFFFFFF)],
    );

void main() {
  group('courses', () {
    final courses = buildCourses();

    test('every course has at least 5 pictures for each difficulty', () {
      for (final course in courses) {
        expect(course.levels.map((l) => l.difficulty), Difficulty.values, reason: course.id);
        for (final level in course.levels) {
          expect(level.puzzles.length, greaterThanOrEqualTo(5), reason: '${course.id} ${level.difficulty}');
        }
      }
    });

    test('every picture builds at its course size and uses every palette color', () {
      for (final course in courses) {
        for (final p in course.puzzles) {
          expect(p.cells.length, p.width * p.height, reason: p.id);
          expect(p.counts.every((c) => c > 0), isTrue, reason: '${p.id} has an unused color');
          expect(p.colorCount, greaterThanOrEqualTo(3), reason: '${p.id} is too plain');
        }
      }
    });

    test('no picture has two colors that are hard to tell apart', () {
      final close = <String>[];
      for (final p in [for (final c in courses) ...c.puzzles]) {
        for (var a = 0; a < p.colorCount; a++) {
          for (var b = a + 1; b < p.colorCount; b++) {
            final ca = p.palette[a], cb = p.palette[b];
            final dr = (ca.r - cb.r) * 255, dg = (ca.g - cb.g) * 255, db = (ca.b - cb.b) * 255;
            if (dr * dr + dg * dg + db * db <= 18 * 18) close.add('${p.id}: colors ${a + 1} and ${b + 1}');
          }
        }
      }
      expect(close, isEmpty);
    });

    test('the tutorial heart keeps its cells and colors', () {
      const rows = [
        '11111111',
        '10000001',
        '10200001',
        '10000001',
        '10000001',
        '11000011',
        '11100111',
        '11111111',
      ];
      final p = tutorialPuzzle();
      expect((p.id, p.title, p.width, p.height), ('tutorial-heart', 'First Heart', 8, 8));
      expect(p.cells, [for (final r in rows) ...r.split('').map(int.parse)]);
      expect([for (final c in p.palette) c.toARGB32()], [0xFFE53950, 0xFFFCE4EC, 0xFFFFB3C1]);
    });

    test('puzzle ids are unique', () {
      final ids = [for (final c in courses) ...c.puzzles.map((p) => p.id)];
      expect(ids.toSet().length, ids.length);
    });
  });

  group('scoring', () {
    test('combo adds up to 5 bonus points per drill', () {
      expect(Scoring.pointsForDrill(1), 10);
      expect(Scoring.pointsForDrill(25), 12);
      expect(Scoring.pointsForDrill(500), 15);
    });

    test('a mistake never makes the score negative', () {
      expect(Scoring.afterMistake(5), 0);
      expect(Scoring.afterMistake(100), 85);
    });

    test('stars only depend on accuracy', () {
      expect(Scoring.stars(mistakes: 3, cells: 256), 3);
      expect(Scoring.stars(mistakes: 10, cells: 256), 2);
      expect(Scoring.stars(mistakes: 40, cells: 256), 1);
    });

    test('the time bonus is capped at a fifth of the drill points', () {
      expect(Scoring.timeBonus(100, 300, 256), 200);
      expect(Scoring.timeBonus(0, 1200, 1024), 1200);
      expect(Scoring.timeBonus(10, 5000, 100), 200);
      expect(Scoring.timeBonus(400, 300, 256), 0);
    });
  });

  group('game', () {
    test('a wrong tap is a mistake, a wrong drag is ignored', () {
      final g = GameController(_tiny());
      expect(g.selected, 0);
      expect(g.place(1), PlaceResult.wrong);
      expect(g.mistakes, 1);
      expect(g.place(1, dragging: true), PlaceResult.ignored);
      expect(g.mistakes, 1);
    });

    test('finishing a color moves to the next one, finishing all completes', () {
      final g = GameController(_tiny());
      expect(g.place(0), PlaceResult.colorComplete);
      expect(g.selected, 1);
      expect(g.place(1), PlaceResult.placed);
      expect(g.place(1), PlaceResult.ignored);
      expect(g.place(2), PlaceResult.placed);
      expect(g.place(3), PlaceResult.puzzleComplete);
      expect(g.isComplete, isTrue);
    });

    test('a save from a different picture is not resumed', () {
      final g = GameController(_tiny())..place(0);
      final other = Puzzle(
        id: 't',
        title: 'Changed',
        width: 2,
        height: 2,
        cells: Uint8List.fromList([1, 0, 1, 1]),
        palette: const [Color(0xFF000000), Color(0xFFFFFFFF)],
      );
      final store = ProgressStore.memory()..saveGame('t', g.snapshot());
      expect(store.savedFor(other), isNull);
      expect(store.savedFor(_tiny()), isNotNull);
      expect(GameController(other, resume: g.snapshot()).placedCount, 0);
    });

    test('a save made on a shape-art picture is not resumed on its PNG', () {
      for (final MapEntry(key: id, value: (shapeArtSignatures, _)) in _pngCourses.entries) {
        if (shapeArtSignatures == null) continue;
        final course = buildCourses().firstWhere((c) => c.id == id);
        final pngs = course.puzzles;
        expect({for (final p in pngs) p.id}, shapeArtSignatures.keys.toSet(), reason: id);
        for (final p in pngs) {
          final old = shapeArtSignatures[p.id]!;
          final json = GameController(p).snapshot().toJson()..['signature'] = old;
          final store = ProgressStore.memory()..saveGame(p.id, SavedGame.fromJson(json));
          expect(store.savedFor(p), isNull, reason: p.id);
          expect(p.signature, isNot(old), reason: '${p.id}: Sort saves compare this signature too');
        }
      }
    });

    test('the Cozy Classics PNGs are the converter build pinned for PAP-117', () {
      final classics = buildCourses().firstWhere((c) => c.id == 'classics');
      expect({for (final p in classics.puzzles) p.id: p.signature}, _classicsSignaturesPap117);
    });

    test('the Animal Friends PNGs are the converter build pinned for PAP-90', () {
      final animals = buildCourses().firstWhere((c) => c.id == 'animals');
      expect({for (final p in animals.puzzles) p.id: p.signature}, _animalsSignaturesPap90);
    });

    test('the Garden PNGs are the converter build pinned for PAP-80', () {
      final garden = buildCourses().firstWhere((c) => c.id == 'garden');
      expect({for (final p in garden.puzzles) p.id: p.signature}, _gardenSignaturesPap80);
    });

    test('the Sweet Treats PNGs are the converter build pinned for PAP-81', () {
      final sweets = buildCourses().firstWhere((c) => c.id == 'sweets');
      expect({for (final p in sweets.puzzles) p.id: p.signature}, _sweetsSignaturesPap81);
    });

    test('the Cat Café PNGs are the converter build pinned for PAP-82', () {
      final catcafe = buildCourses().firstWhere((c) => c.id == 'catcafe');
      expect({for (final p in catcafe.puzzles) p.id: p.signature}, _catcafeSignaturesPap82);
    });

    test('the Blocky World PNGs are the converter build pinned for PAP-83', () {
      final minecraft = buildCourses().firstWhere((c) => c.id == 'minecraft');
      expect({for (final p in minecraft.puzzles) p.id: p.signature}, _minecraftSignaturesPap83);
    });

    test('the K-Pop Stage PNGs are the converter build pinned for PAP-86', () {
      final kpop = buildCourses().firstWhere((c) => c.id == 'kpop');
      expect({for (final p in kpop.puzzles) p.id: p.signature}, _kpopSignaturesPap86);
    });

    test('the Virtual Stage PNGs are the converter build pinned for PAP-85', () {
      final vocaloid = buildCourses().firstWhere((c) => c.id == 'vocaloid');
      expect({for (final p in vocaloid.puzzles) p.id: p.signature}, _vocaloidSignaturesPap85);
    });

    test('the Cozy Christmas PNGs are the converter build pinned for PAP-118', () {
      final christmas = buildCourses(store: true).firstWhere((c) => c.id == 'christmas');
      expect({for (final p in christmas.puzzles) p.id: p.signature}, _christmasSignaturesPap118);
    });

    test('the Sea World PNGs are the converter build pinned for PAP-9', () {
      final seaworld = buildCourses(store: true).firstWhere((c) => c.id == 'seaworld');
      expect({for (final p in seaworld.puzzles) p.id: p.signature}, _seaworldSignaturesPap9);
    });

    test('the Jungle PNGs are the converter build pinned for PAP-10', () {
      final jungle = buildCourses(store: true).firstWhere((c) => c.id == 'jungle');
      expect({for (final p in jungle.puzzles) p.id: p.signature}, _jungleSignaturesPap10);
    });

    test('the Retro Games PNGs are the converter build pinned for PAP-11', () {
      final retro = buildCourses(store: true).firstWhere((c) => c.id == 'retro');
      expect({for (final p in retro.puzzles) p.id: p.signature}, _retroSignaturesPap11);
    });

    test('the Gardening PNGs are the converter build pinned for PAP-103', () {
      final gardening = buildCourses(store: true).firstWhere((c) => c.id == 'gardening');
      expect({for (final p in gardening.puzzles) p.id: p.signature}, _gardeningSignaturesPap103);
    });

    test('the Tarot PNGs are the converter build pinned for PAP-104', () {
      final tarot = buildCourses(store: true).firstWhere((c) => c.id == 'tarot');
      expect({for (final p in tarot.puzzles) p.id: p.signature}, _tarotSignaturesPap104);
    });

    test('saved games and records survive a JSON round trip', () {
      final g = GameController(_tiny())..place(0);
      final saved = SavedGame.fromJson(g.snapshot().toJson());
      expect((saved.signature, saved.placed, saved.score), (_tiny().signature, '1000', g.score));
      final r = PuzzleRecord.fromJson(const PuzzleRecord(bestScore: 5, bestStars: 2, bestSeconds: 9).toJson());
      expect((r.bestScore, r.bestStars, r.bestSeconds), (5, 2, 9));
    });

    test('a snapshot resumes the same board', () {
      final g = GameController(_tiny())..place(0);
      final resumed = GameController(_tiny(), resume: g.snapshot());
      expect(resumed.placedCount, 1);
      expect(resumed.remaining, [0, 3]);
      expect(resumed.score, g.score);
    });
  });

  group('drag line', () {
    test('covers every cell between the ends, both included', () {
      expect(cellsOnLine((0, 0), (3, 0)).toList(), [(0, 0), (1, 0), (2, 0), (3, 0)]);
      expect(cellsOnLine((2, 2), (2, 2)).toList(), [(2, 2)]);
      final diag = cellsOnLine((0, 0), (4, 2)).toList();
      expect((diag.first, diag.last, diag.length), ((0, 0), (4, 2), 5));
    });
  });

  group('view', () {
    test('fits the canvas, finds cells and keeps zoom in range', () {
      final v = BoardView()..fit(const Size(400, 600), 16, 16);
      expect(v.cellSize * 16, closeTo(400 - 2 * BoardView.edge, 0.001));
      expect(v.cellAt(v.offset + Offset(v.cellSize * 2.5, v.cellSize * 3.5)), (2, 3));
      expect(v.cellAt(v.offset - const Offset(1, 1)), isNull);
      v.zoomAt(const Offset(200, 300), 100);
      expect(v.scale, v.maxScale);
    });
  });

  group('music', () {
    test('shuffle never repeats the theme that just played', () {
      final rng = math.Random(1);
      Song last = MusicTheme.chill;
      final seen = <Song>{};
      for (var i = 0; i < 50; i++) {
        final next = nextShuffle(MusicTheme.values, last, rng);
        expect(next, isNot(last));
        seen.add(next);
        last = next;
      }
      expect(seen, MusicTheme.values.toSet());
    });

    test('sound effects mix in without taking Android audio focus; music keeps it', () {
      expect(sfxAudioContext.android.audioFocus, AndroidAudioFocus.none);
      expect(musicSession.androidAudioFocusGainType, session.AndroidAudioFocusGainType.gain);
    });

    test('both keep the iPhone ambient session', () {
      expect(sfxAudioContext.iOS.category, AVAudioSessionCategory.ambient);
      expect(musicSession.avAudioSessionCategory, session.AVAudioSessionCategory.ambient);
    });
  });

  group('sort mode', () {
    test('every Sort picture can earn 3 stars by following hints, with no shakes', () {
      for (final p in buildCourses().expand((c) => c.puzzles)) {
        final g = SortController(p).game;
        var steps = 0;
        for (var next = g.bestStep(); next != null; next = g.bestStep()) {
          g.play(next);
          steps++;
        }
        expect(g.isComplete, isTrue, reason: p.id);
        expect(g.shakes, 0, reason: p.id);
        expect(g.mistakes, 0, reason: p.id);
        expect(steps, lessThan(p.cellCount * 2), reason: p.id);
      }
    });

    test('a broken or mismatched Sort save starts fresh instead of crashing', () {
      final p = buildCourses().first.levels.first.puzzles.first;
      final good = SortController(p).toJson();
      expect(SortController(p, resume: good).game.encodeBoard(), good['board']);
      final missing = Map<String, dynamic>.of(good)..remove('shakes');
      expect(SortController(p, resume: missing).game.shakes, 0);
      final tooMany = Map<String, dynamic>.of(good)..['tray'] = 'A' * 99;
      expect(SortController(p, resume: tooMany).game.tray, isEmpty);
    });

    test('wrong taps mark the game as needing a save', () {
      final p = buildCourses().first.levels.first.puzzles.first;
      final c = SortController(p);
      final before = c.saveVersion;
      final right = List.generate(p.cellCount, (i) => i).firstWhere((i) => !c.game.isWrong(i));
      c.tapCell(right);
      expect(c.saveVersion, isNot(before));
    });

    final puzzle = buildCourses().first.levels[1].puzzles.first;
    SortGame fresh() => SortGame.scrambled(
          width: puzzle.width,
          target: puzzle.cells,
          fraction: 0.25,
          capacity: 18,
          seed: puzzle.signature,
        );
    List<int> holesOf(SortGame g) => [
          for (var i = 0; i < g.current.length; i++)
            if (g.isHole(i)) i
        ];

    test('scrambling keeps every bead and is the same for the same seed', () {
      final a = fresh(), b = fresh();
      expect(a.encodeBoard(), b.encodeBoard());
      final counts = List<int>.filled(puzzle.colorCount, 0);
      for (final c in a.current) {
        counts[c]++;
      }
      expect(counts, puzzle.counts);
      expect(a.wrongCount, greaterThan(puzzle.cellCount * 0.15));
    });

    test('tapping a spot fills it from the tray, switching colors without a mistake', () {
      // A roomy tray, so whole colors fit while the board is set up.
      final g = SortGame.scrambled(width: puzzle.width, target: puzzle.cells, fraction: 0.25, capacity: 400, seed: 3);
      // Send colors to the tray until a hole wants a tray color and the tray
      // holds a second color to be "wrongly" holding.
      final cells = List.generate(g.current.length, (i) => i);
      int holeB = -1;
      while (holeB < 0) {
        holeB = cells.firstWhere(
          (i) => g.isHole(i) && g.tray.contains(g.target[i]) && g.tray.any((c) => c != g.target[i]),
          orElse: () => -1,
        );
        if (holeB >= 0) break;
        // Prefer a color some hole already wants, so the tray gains it.
        final wanted = cells.where(g.isHole).map((i) => g.target[i]).toSet();
        final pick = cells.firstWhere((i) => g.isWrong(i) && !g.isHole(i) && wanted.contains(g.current[i]),
            orElse: () => cells.firstWhere((i) => g.isWrong(i) && !g.isHole(i)));
        g.tapCell(pick);
        g.tapTray(null);
      }
      final colorB = g.target[holeB], colorA = g.tray.firstWhere((c) => c != colorB);
      // Holding one tray color and tapping a hole of another switches and drops.
      g.tapTray(g.tray.indexOf(colorA));
      expect(g.selection?.color, colorA);
      final move = g.tapCell(holeB);
      expect(move.action, SortAction.placed);
      expect(move.hops.map((h) => h.color), everyElement(colorB));
      expect(g.current[holeB], colorB);
      expect(g.mistakes, 0);
      // With nothing in hand, a hole is filled straight from the tray too.
      g.selection = null;
      final holeA = cells.firstWhere((i) => g.isHole(i) && g.tray.contains(g.target[i]), orElse: () => -1);
      if (holeA >= 0) {
        expect(g.tapCell(holeA).action, SortAction.placed);
        expect(g.mistakes, 0);
      }
      // A hole whose color the tray lacks is not a mistake, just a nudge.
      final other = cells.firstWhere((i) => g.isHole(i) && !g.tray.contains(g.target[i]), orElse: () => -1);
      if (other >= 0) {
        expect(g.tapCell(other).action, SortAction.noBeads);
        expect(g.mistakes, 0);
      }
      // Canvas beads in hand still can't go where another color belongs.
      final c = cells.firstWhere((i) => g.isWrong(i) && !g.isHole(i));
      g.tapCell(c);
      final holeC = cells.firstWhere((i) => g.isHole(i) && g.target[i] != g.current[c], orElse: () => -1);
      if (holeC >= 0) {
        expect(g.tapCell(holeC).action, SortAction.wrong);
        expect(g.mistakes, 1);
      }
    });

    test('tapping picks beads up, and nothing moves until a destination is tapped', () {
      final g = fresh();
      final right = List.generate(g.current.length, (i) => i).firstWhere((i) => !g.isWrong(i));
      expect(g.tapCell(right).action, SortAction.wrong);
      expect(g.mistakes, 1);
      final wrong = List.generate(g.current.length, (i) => i).firstWhere(g.isWrong);
      final board = g.encodeBoard();
      expect(g.tapCell(wrong).action, SortAction.selected);
      expect(g.isSelected(wrong), isTrue);
      expect(g.encodeBoard(), board);
      // Tapping the picked-up bead again puts it down.
      expect(g.tapCell(wrong).action, SortAction.deselected);
      expect(g.selection, isNull);
      g.tapCell(wrong);
      final move = g.tapTray(null);
      expect(move.action, SortAction.toTray);
      expect(move.hops, isNotEmpty);
      expect(g.isHole(wrong), isTrue);
      expect(holesOf(g).length, g.tray.length);
    });

    test('beads only drop into spots that want their color', () {
      final g = fresh();
      final wrong = List.generate(g.current.length, (i) => i).firstWhere(g.isWrong);
      g
        ..tapCell(wrong)
        ..tapTray(null);
      var hole = holesOf(g).first;
      // Holding a tray bead of another color: the hole takes its own color
      // from the tray if there is one, else nothing happens. Never a mistake.
      final other = g.tray.indexWhere((c) => c != g.target[hole]);
      if (other >= 0) {
        g.tapTray(other);
        final has = g.tray.contains(g.target[hole]);
        expect(g.tapCell(hole).action, has ? SortAction.placed : SortAction.noBeads);
        expect(g.isHole(hole), !has);
        expect(g.mistakes, 0);
        g.selection = null;
        if (!g.isHole(hole)) hole = holesOf(g).first;
      }
      // A wrong canvas bead of the right color drops straight in.
      final source =
          List.generate(g.current.length, (i) => i).firstWhere((i) => g.isWrong(i) && g.current[i] == g.target[hole]);
      g
        ..selection = null
        ..tapCell(source);
      final move = g.tapCell(hole);
      expect(move.action, SortAction.placed);
      expect(g.current[hole], g.target[hole]);
      expect(holesOf(g).length, g.tray.length);
    });

    test('a full tray refuses more beads but the game never gets stuck', () {
      final g = SortGame.scrambled(
        width: puzzle.width,
        target: puzzle.cells,
        fraction: 0.5,
        capacity: 3,
        seed: puzzle.signature,
      );
      while (g.freeSlots > 0) {
        g
          ..tapCell(List.generate(g.current.length, (i) => i).firstWhere(g.isWrong))
          ..tapTray(null);
      }
      g.selection = null;
      final wrong = List.generate(g.current.length, (i) => i).firstWhere(g.isWrong);
      g.tapCell(wrong);
      expect(g.tapTray(null).action, SortAction.trayFull);
      for (var next = g.bestStep(); next != null; next = g.bestStep()) {
        g.play(next);
      }
      expect(g.isComplete, isTrue);
      expect(g.tray, isEmpty);
      expect(g.shakes, 0);
    });

    test('a saved board decodes to the same board', () {
      final g = fresh();
      g
        ..tapCell(List.generate(puzzle.cellCount, (i) => i).firstWhere(g.isWrong))
        ..tapTray(null);
      expect(SortGame.decodeBoard(g.encodeBoard()), g.current);
      expect(SortGame.decodeTray(g.encodeTray()), g.tray);
    });

    test('good drops in a row build a combo; a mistake or a pause breaks it', () {
      var now = DateTime(2026, 10, 19, 12);
      final p = puzzle;
      final c = SortController(p, clock: () => now);
      void step() {
        final s = c.game.bestStep()!;
        if (s.trayColor != null) {
          c.tapTray(c.game.tray.indexOf(s.trayColor!));
        } else {
          c.tapCell(s.fromCell!);
        }
        s.toCell == null ? c.tapTray(null) : c.tapCell(s.toCell!);
        now = now.add(const Duration(seconds: 1));
      }

      while (c.comboNow() < 3) {
        step();
      }
      expect(c.bestCombo, greaterThanOrEqualTo(3));
      expect(c.comboBonus, greaterThan(0));
      now = now.add(Scoring.comboWindow * 2);
      expect(c.comboNow(), 0);
      final right = List.generate(p.cellCount, (i) => i).firstWhere((i) => !c.game.isWrong(i) && !c.game.isHole(i));
      while (c.comboNow() < 1) {
        step();
      }
      c.tapCell(right);
      expect(c.comboNow(), 0);
    });

    test('Time Attack runs on a timer and good drops buy back seconds', () {
      var now = DateTime(2026, 10, 19, 12);
      final c = SortController.timed(puzzle, seed: 7, clock: () => now);
      expect(c.timeLimit, greaterThan(15));
      c.resume();
      now = now.add(Duration(seconds: c.timeLimit! - 1));
      expect(c.timeUp, isFalse);
      final s = c.game.bestStep()!;
      c.tapCell(s.fromCell!);
      c.tapTray(null);
      final t = c.game.bestStep()!;
      t.trayColor != null ? c.tapTray(c.game.tray.indexOf(t.trayColor!)) : c.tapCell(t.fromCell!);
      c.tapCell(t.toCell!);
      expect(c.bonusSeconds, greaterThan(0));
      now = now.add(const Duration(seconds: 10));
      expect(c.timeUp, isTrue);
      expect(c.tapCell(0), SortTapResult.ignored);
    });

    test('undo takes back a move with its points and seconds, but not help costs', () {
      final now = DateTime(2026, 10, 19, 12);
      final c = SortController.timed(puzzle, seed: 7, clock: () => now);
      expect(c.canUndo, isFalse);
      final board = c.game.encodeBoard();
      final s = c.game.bestStep()!;
      c.tapCell(s.fromCell!);
      expect(c.canUndo, isFalse, reason: 'picking up is not a move');
      c.tapTray(null);
      final afterTray = (c.game.encodeBoard(), c.game.encodeTray());
      final t = c.game.bestStep()!;
      t.trayColor != null ? c.tapTray(c.game.tray.indexOf(t.trayColor!)) : c.tapCell(t.fromCell!);
      c.tapCell(t.toCell!);
      expect(c.game.placed, greaterThan(0));
      c.hint();
      expect(c.undo(), isTrue);
      expect((c.game.encodeBoard(), c.game.encodeTray()), afterTray);
      expect(c.game.placed, 0);
      expect(c.bonusSeconds, 0);
      expect(c.penaltySeconds, TimeAttack.helpCost);
      expect(c.comboNow(), 0);
      expect(c.undo(), isTrue);
      expect(c.game.encodeBoard(), board);
      expect(c.game.tray, isEmpty);
      expect(c.undo(), isFalse);
    });

    test('beads going to the tray join others of their color', () {
      final g = SortGame(
        width: 4,
        target: Uint8List.fromList([0, 0, 1, 1, 2, 2, 0, 1]),
        current: Int16List.fromList([1, 2, 0, 0, 1, 1, 2, 2]),
        tray: const [],
        capacity: 12,
      );
      g.tapCell(0); // the clump of 1s in the wrong place (cells 0, 4, 5)
      g.tapTray(null);
      expect(g.tray, [1, 1, 1]);
      g.tapCell(1); // a lone 2
      g.tapTray(null);
      g.tapCell(6); // the other two 2s join it
      g.tapTray(null);
      expect(g.tray, [1, 1, 1, 2, 2, 2]);
      g.tapCell(2); // a new color goes at the end
      g.tapTray(null);
      expect(g.tray, [1, 1, 1, 2, 2, 2, 0, 0]);
    });

    test("today's Time Attack challenge is the same all day and changes tomorrow", () {
      final courses = buildCourses();
      final a = TimeAttack.daily(DateTime(2026, 10, 19, 8), courses);
      final b = TimeAttack.daily(DateTime(2026, 10, 19, 23), courses);
      final c = TimeAttack.daily(DateTime(2026, 10, 20, 8), courses);
      expect((a.puzzle.id, a.seed), (b.puzzle.id, b.seed));
      expect((a.puzzle.id, a.seed), isNot((c.puzzle.id, c.seed)));
      expect(TimeAttack.daily(DateTime(2026, 10, 24), courses).difficulty, Difficulty.hard);
      expect(SortController.difficultyOf(a.puzzle), a.difficulty);
    });

    test("today's challenge keeps its own best score", () async {
      final store = ProgressStore.memory();
      final today = DateTime(2026, 10, 19);
      expect(store.dailyTimeAttack(today).plays, 0);
      await store.recordDailyTimeAttack(today, won: false, score: 50, combo: 2, secondsLeft: 0);
      expect(await store.recordDailyTimeAttack(today, won: true, score: 900, combo: 4, secondsLeft: 12), isTrue);
      expect(await store.recordDailyTimeAttack(today, won: true, score: 400, combo: 1, secondsLeft: 3), isFalse);
      final r = store.dailyTimeAttack(today);
      expect((r.plays, r.wins, r.bestScore, r.bestCombo), (3, 2, 900, 4));
      expect(store.dailyTimeAttack(DateTime(2026, 10, 20)).plays, 0);
    });
  });

  group('daily picture', () {
    test('the streak grows day by day and restarts after a gap', () {
      final d1 = DateTime(2026, 10, 19);
      expect(nextStreak(streak: 0, lastDone: null, today: d1), 1);
      expect(nextStreak(streak: 1, lastDone: '2026-10-19', today: d1), 1);
      expect(nextStreak(streak: 1, lastDone: '2026-10-18', today: d1), 2);
      expect(nextStreak(streak: 5, lastDone: '2026-10-16', today: d1), 1);
      expect(nextStreak(streak: 2, lastDone: '2026-10-31', today: DateTime(2026, 11, 1)), 3);
    });

    test('the daily picture stays the same all day and prefers unfinished ones', () async {
      final all = buildCourses().expand((c) => c.puzzles).toList();
      final store = ProgressStore.memory();
      final today = DateTime(2026, 10, 19);
      final first = store.dailyPuzzleId(today, all);
      await store.recordCompletion(first, score: 1, stars: 1, seconds: 1);
      expect(store.dailyPuzzleId(today, all), first);
      final tomorrow = store.dailyPuzzleId(DateTime(2026, 10, 20), all);
      expect(store.isCompleted(tomorrow), isFalse);
      await store.recordDaily(today);
      expect(store.streak(today), 1);
      expect(store.streak(DateTime(2026, 10, 22)), 0);
    });
  });

  group('achievements', () {
    test('badges unlock from progress and are celebrated once', () async {
      final courses = buildCourses();
      final store = ProgressStore.memory();
      expect(earnedAchievements(courses, store), isEmpty);
      final easy = courses.first.levels.first.puzzles.first;
      await store.recordCompletion(easy.id, score: 1, stars: 3, seconds: 1);
      await store.recordCompletion(PlayMode.sort.key(easy.id), score: 1, stars: 3, seconds: 1);
      final fresh = takeNewAchievements(courses, store).map((a) => a.id).toSet();
      expect(fresh, {'first', 'both', 'cleansort'});
      expect(takeNewAchievements(courses, store), isEmpty);
      for (final p in courses.first.puzzles) {
        await store.recordCompletion(p.id, score: 1, stars: 1, seconds: 1);
      }
      expect(earnedAchievements(courses, store), containsAll(['course', 'hard']));
    });

    test('every badge has a Mochi title and a description', () {
      for (final a in achievementsFor(store: false, courses: buildCourses())) {
        expect(a.mochiTitle, isNotEmpty, reason: a.id);
        expect(a.description, isNotEmpty, reason: a.id);
      }
    });
  });

  test('PNG course pictures come from their PNGs, with the same ids and titles', () async {
    for (final MapEntry(key: id, value: (_, titles)) in _pngCourses.entries) {
      final course = buildCourses().firstWhere((c) => c.id == id);
      expect(course.levels.map((l) => l.difficulty), titles.keys, reason: id);
      for (final level in course.levels) {
        final d = level.difficulty;
        expect({for (final p in level.puzzles) p.id: p.title}, titles[d], reason: '$id $d');
        for (final p in level.puzzles) {
          expect((p.width, p.height), (_pngGrid[d], _pngGrid[d]), reason: p.id);
          expect(p.colorCount, inInclusiveRange(3, _pngColorLimit[d]!), reason: p.id);
          final slug = p.id.substring('$id-'.length);
          final pixels = await _pixels(picturePath(id, slug));
          expect([for (final c in p.cells) p.palette[c].toARGB32()], pixels, reason: '${p.id} cells match its PNG');
        }
      }
    }
  });

  test('every picture has clearly distinct colors, Hard included', () {
    const minGap = {
      Difficulty.easy: 17.9,
      Difficulty.medium: 15.9,
      Difficulty.hard: 13.9,
      Difficulty.extreme: 11.9,
    };
    for (final c in buildCourses()) {
      for (final l in c.levels) {
        for (final p in l.puzzles) {
          for (var a = 0; a < p.colorCount; a++) {
            for (var b = a + 1; b < p.colorCount; b++) {
              expect(colorDistance(p.palette[a], p.palette[b]), greaterThan(minGap[l.difficulty]!),
                  reason: '${p.id} colors $a and $b');
            }
          }
        }
      }
    }
  });

  group('progress', () {
    test('saves requested while one is writing collapse into a single write', () async {
      SharedPreferences.setMockInitialValues({});
      final store = await ProgressStore.load();
      final first = store.addBoosters({Booster.bomb: 1});
      final more = [
        store.noteCombo(7),
        store.markTutorialSeen(),
        store.recordDaily(DateTime(2026, 10, 19)),
      ];
      await Future.wait([first, ...more]);
      expect(store.writes, 2);
      final saved = jsonDecode((await SharedPreferences.getInstance()).getString('progress_v1')!) as Map;
      expect(saved['bestCombo'], 7);
      expect(saved['seenTutorial'], isTrue);
    });

    test('levels and pictures unlock in order', () async {
      final course = buildCourses().first;
      final store = ProgressStore.memory();
      final easy = course.levels.first;
      expect(store.isLevelUnlocked(course, 0), isTrue);
      expect(store.isPuzzleUnlocked(easy, 0), isTrue);
      expect(store.isPuzzleUnlocked(easy, 1), isFalse);
      expect(store.isLevelUnlocked(course, 1), isFalse);
      for (var i = 0; i < unlockAfter; i++) {
        await store.recordCompletion(easy.puzzles[i].id, score: 100, stars: 2, seconds: 60);
      }
      expect(store.isPuzzleUnlocked(easy, unlockAfter), isTrue);
      expect(store.isLevelUnlocked(course, 1), isTrue);
      expect(store.isLevelUnlocked(course, 2), isFalse);
      expect(store.starsIn(course.puzzles), unlockAfter * 2);
    });

    test('home totals count Sort finishes too', () async {
      final course = buildCourses().first;
      final store = ProgressStore.memory();
      final easy = course.levels.first;
      for (var i = 0; i < unlockAfter; i++) {
        await store.recordCompletion(PlayMode.sort.key(easy.puzzles[i].id), score: 1, stars: 3, seconds: 1);
      }
      await store.recordCompletion(easy.puzzles[0].id, score: 1, stars: 2, seconds: 1);
      expect(store.completedIn(course.puzzles), unlockAfter);
      expect(store.completedIn(course.puzzles, PlayMode.paint), 1);
      expect(store.starsIn(course.puzzles), unlockAfter * 3 + 2);
      expect(store.starsIn(course.puzzles, PlayMode.sort), unlockAfter * 3);
      expect(ProgressStore.maxStarsIn(course.puzzles), course.puzzles.length * 6);
      expect(store.isLevelUnlocked(course, 1), isTrue);
      expect(store.isLevelUnlocked(course, 1, PlayMode.paint), isFalse);
    });

    test('best results are kept', () async {
      final store = ProgressStore.memory();
      expect(await store.recordCompletion('a', score: 100, stars: 2, seconds: 90), isTrue);
      expect(await store.recordCompletion('a', score: 80, stars: 3, seconds: 60), isFalse);
      final r = store.record('a')!;
      expect((r.bestScore, r.bestStars, r.bestSeconds), (100, 3, 60));
    });
  });

  group('boosters', () {
    // 4×3: colors 0 on the left two columns, 1 on the right two.
    Puzzle board() => Puzzle(
          id: 'b',
          title: 'B',
          width: 4,
          height: 3,
          cells: Uint8List.fromList([0, 0, 1, 1, 0, 0, 1, 1, 0, 0, 1, 1]),
          palette: const [Color(0xFF000000), Color(0xFFFFFFFF)],
        );

    test('the blast is a round blob clipped to the board', () {
      expect(cellsInBlast(4, 3, 0, 0, 1), unorderedEquals([0, 1, 4, 5]));
      expect(cellsInBlast(10, 10, 5, 5, 2).length, 21);
    });

    test('a fill places every cell with its own color and moves on from finished colors', () {
      final g = GameController(board());
      final r = g.fill([0, 1, 2, 4, 5, 8, 9], origin: 0);
      expect(r, PlaceResult.colorComplete);
      expect(g.isColorDone(0), isTrue);
      expect(g.remaining[1], 5);
      expect(g.selected, 1);
      expect(g.mistakes, 0);
      expect(g.combo, 0);
      expect(g.score, 7 * Scoring.drillPoints);
      expect(g.fill([0, 1], origin: 0), PlaceResult.ignored);
      expect(g.fill(List.generate(12, (i) => i), origin: 5), PlaceResult.puzzleComplete);
    });

    test('the wide brush paints the matching 3×3 and ends with its color', () {
      final g = GameController(board())..startBrush();
      expect(g.brushActive, isTrue);
      // A tap on color 1 next to color 0 paints the color 0 neighbors instead of a mistake.
      expect(g.place(6), PlaceResult.placed);
      expect(g.mistakes, 0);
      expect(g.remaining[0], 3);
      g.select(1);
      expect(g.brushActive, isFalse, reason: 'it only works on its own color');
      expect(g.place(4), PlaceResult.wrong);
      g.select(0);
      expect(g.place(0), PlaceResult.placed);
      expect(g.remaining[0], 1);
      expect(g.place(8), PlaceResult.colorComplete);
      expect(g.brushColor, isNull);
    });

    test('the brush survives leaving the picture', () {
      final g = GameController(board())..startBrush();
      final again = GameController(board(), resume: SavedGame.fromJson(g.snapshot().toJson()));
      expect(again.brushActive, isTrue);
    });

    test('the store spends and earns boosters', () async {
      final store = ProgressStore.memory();
      expect(store.boosters(Booster.bomb), Booster.starter[Booster.bomb]);
      for (var i = 0; i < Booster.starter[Booster.wand]!; i++) {
        expect(store.useBooster(Booster.wand), isTrue);
      }
      expect(store.useBooster(Booster.wand), isFalse);
      await store.addBoosters(boosterReward(width: 40, stars: 3, daily: true));
      expect(store.boosters(Booster.wand), 2);
      expect(store.boosters(Booster.brush), Booster.starter[Booster.brush]! + 1);
      expect(boosterReward(width: 16, stars: 2, daily: false), {Booster.bomb: 1});
    });
  });

  group('paint polish', () {
    test('combo milestones fire once at 25, 50, then every 50', () {
      expect(Scoring.paintComboMilestone(23, 24), isNull);
      expect(Scoring.paintComboMilestone(24, 25), 25);
      expect(Scoring.paintComboMilestone(25, 26), isNull);
      expect(Scoring.paintComboMilestone(48, 52), 50, reason: 'a brush stroke can jump past it');
      expect(Scoring.paintComboMilestone(99, 100), 100);
      expect(Scoring.paintComboMilestone(140, 150), 150);
      expect(Scoring.paintComboMilestone(30, 0), isNull);
    });

    test('streak levels step up', () {
      expect([0, 24, 25, 59, 60].map(Scoring.paintStreakLevel), [0, 0, 1, 1, 2]);
      expect([0, 2, 3, 5, 6].map(Scoring.sortStreakLevel), [0, 0, 1, 1, 2]);
      expect(Sfx.placeAt(9), Sfx.place3);
      expect(Sfx.landAt(0), Sfx.land);
    });

    test('the largest patch joins side neighbors only, not diagonals or row wraps', () {
      // 4 wide: {0,1,4} touch; 3 and 4 are on different rows; 10 and 15 only touch diagonally.
      expect(largestPatch(4, 4, [0, 1, 4, 3, 10, 15]), unorderedEquals([0, 1, 4]));
      expect(largestPatch(4, 4, [7, 3, 2]), unorderedEquals([3, 7, 2]));
      expect(largestPatch(4, 4, const <int>[]), isEmpty);
    });

    test('drills are remembered in order, across leaving the picture', () {
      final g = GameController(_tiny())..select(1);
      g.place(3);
      g.select(0);
      g.place(0);
      expect(g.order, [3, 0]);
      final again = GameController(_tiny(), resume: SavedGame.fromJson(g.snapshot().toJson()));
      expect(again.order, [3, 0]);
    });

    test('older saves without an order still replay every placed drill', () {
      final g = GameController(_tiny())
        ..select(1)
        ..place(1)
        ..place(2);
      final json = g.snapshot().toJson()..remove('order');
      final again = GameController(_tiny(), resume: SavedGame.fromJson(json));
      expect(again.order, unorderedEquals([1, 2]));
      again
        ..select(1)
        ..place(3);
      expect(again.order.last, 3);
    });
  });

  group('Sort tap aiming', () {
    // Row 0: right, wrong(1), hole wanting 0, right.
    SortGame board() => SortGame(
        width: 4,
        target: Uint8List.fromList([0, 0, 0, 1]),
        current: Int16List.fromList([0, 1, -1, 1]),
        tray: [],
        capacity: 4);

    test('a near miss on a right bead picks the misplaced one next to it', () {
      expect(board().aim([0, 1, 2]), 1);
    });

    test('with beads in hand, a spot they fit beats grabbing another bead', () {
      final g = SortGame(
          width: 4,
          target: Uint8List.fromList([0, 0, 0, 1]),
          current: Int16List.fromList([0, 1, -1, 0]),
          tray: [],
          capacity: 4);
      g.tapCell(3);
      expect(g.selection!.color, 0);
      expect(g.aim([1, 2]), 2);
    });

    test('tapping a held bead still puts it down', () {
      final g = board()..tapCell(1);
      expect(g.aim([1, 2]), 1);
    });

    test('nothing useful nearby keeps the bead under the finger', () {
      expect(board().aim([0, 3]), 0);
    });

    test('cellsNear lists the cell under the finger first, then by distance', () {
      final view = BoardView()
        ..cols = 4
        ..rows = 4
        ..scale = 1;
      // Near the right edge of cell (1, 1).
      final near = view.cellsNear(const Offset(kCell * 1.9, kCell * 1.5), kCell * 0.75);
      expect(near.first, (1, 1));
      expect(near[1], (2, 1));
      expect(near, isNot(contains((3, 3))));
    });
  });
}
