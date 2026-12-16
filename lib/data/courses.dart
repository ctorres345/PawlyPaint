import 'dart:ui' show Color;

import '../models/puzzle.dart';
import 'build_flavor.dart';
import 'course_builder.dart';
import 'sideload_courses.dart';

export 'sideload_courses.dart' show sideloadOnlyCourseIds;

/// Inside a course, Easy is open from the start and each harder level opens
/// once [unlockAfter] pictures of the level before it are finished. Inside a
/// level, each picture opens when the one before it is finished.
const unlockAfter = 3;

/// Every course this build ships, drawn once on first use, which must come
/// after `loadPictures()` (it throws before). The store build
/// leaves out the sideload-only courses; the compiler drops their art because
/// `isStoreBuild` is a constant. Keep the explicit `if (!isStoreBuild)` and
/// don't swap it for `buildCourses(...)`.
final List<Course> allCourses = [...sharedCourses(), if (!isStoreBuild) ...sideloadOnlyCourses()];

/// The courses both builds ship. The game shows them all today; the star gates
/// in `lib/logic/unlocks.dart` (PAP-15) are rules only until PAP-41 uses them.
List<Course> sharedCourses() => [
      buildCourse(
        'classics',
        'Cozy Classics',
        'Hearts, pets, flowers and sweet treats',
        const Color(0xFFF48FB1),
        {
          Difficulty.easy: {
            'heart': 'Sweetheart',
            'paw': 'Little Paw',
            'sun': 'Sunny Day',
            'mushroom': 'Forest Friend',
            'cherries': 'Cherry Pair',
          },
          Difficulty.medium: {
            'cat': 'Curious Cat',
            'daisy': 'Daisy',
            'strawberry': 'Berry Picnic',
            'rainbow': 'After the Rain',
            'cupcake': 'Party Cupcake',
          },
          Difficulty.hard: {
            'sunset': 'Golden Hour',
            'butterfly': 'Garden Flutter',
            'puppy': 'Best Buddy',
            'tulips': 'Tulip Bouquet',
            'moonlight': 'Moonlit Watch',
          },
          Difficulty.extreme: {
            'heart-balloons': 'Heart Balloons',
            'picnic': 'Picnic Day',
            'yarn-kitten': 'Yarn Kitten',
            'carousel': 'Carousel',
            'fireside': 'Fireside Nap',
          },
        },
        tint: CourseTint.pink,
      ),
      buildCourse(
        'animals',
        'Animal Friends',
        'Pets, critters and wild friends',
        const Color(0xFFFFB74D),
        {
          Difficulty.easy: {
            'fish': 'Goldie',
            'bunny': 'Bun Bun',
            'chick': 'Peep',
            'ladybug': 'Lucky Bug',
            'snail': 'Slowpoke',
          },
          Difficulty.medium: {
            'fox': 'Clever Fox',
            'penguin': 'Waddles',
            'owl': 'Night Owl',
            'frog': 'Lily Hopper',
            'whale': 'Big Blue',
          },
          Difficulty.hard: {
            'panda': 'Bamboo Bear',
            'turtle': 'Sea Wanderer',
            'hedgehog': 'Prickles',
            'parrot': 'Polly',
            'bee': 'Busy Bee',
          },
          Difficulty.extreme: {
            'hamster': 'Teacup Hamster',
            'koala': 'Sleepy Koala',
            'otter': 'Otter Float',
            'lion': 'Little Lion',
            'elephant': 'Little Trunk',
          },
        },
        tint: CourseTint.orange,
      ),
      buildCourse(
        'garden',
        'Garden',
        'Flowers, sprouts and sunny afternoons',
        const Color(0xFFA5D6A7),
        {
          Difficulty.easy: {
            'tulip': 'First Tulip',
            'leaf': 'Fresh Leaf',
            'cactus': 'Spiky Pal',
            'sprout': 'Little Sprout',
            'acorn': 'Acorn',
          },
          Difficulty.medium: {
            'sunflower': 'Sunflower',
            'rose': 'Garden Rose',
            'watering-can': 'Watering Can',
            'carrot': 'Crunchy Carrot',
            'birdhouse': 'Birdhouse',
          },
          Difficulty.hard: {
            'cherry-blossom': 'Sakura',
            'apple-tree': 'Apple Tree',
            'sunflower-fence': 'Sunny Fence',
            'snail-leaf': 'Slow Morning',
            'strawberry-patch': 'Berry Patch',
          },
          Difficulty.extreme: {
            'mushroom-cottage': 'Mushroom Cottage',
            'butterfly-meadow': 'Butterfly Meadow',
            'garden-fountain': 'Garden Fountain',
            'garden-gate': 'Secret Gate',
            'tree-house': 'Tree House',
          },
        },
        tint: CourseTint.green,
      ),
      buildCourse(
        'sweets',
        'Sweet Treats',
        'Candy, cakes and cozy desserts',
        const Color(0xFFCE93D8),
        {
          Difficulty.easy: {
            'peppermint': 'Peppermint Swirl',
            'strawberry': 'Sweet Berry',
            'donut': 'Sprinkle Donut',
            'cupcake': 'Cherry Cupcake',
            'heart-cookie': 'Heart Cookie',
          },
          Difficulty.medium: {
            'cream-puff': 'Cream Puff',
            'cake-slice': 'Strawberry Shortcake',
            'waffle': 'Syrup Waffle',
            'gingerbread': 'Ginger Friend',
            'pudding': 'Caramel Pudding',
          },
          Difficulty.hard: {
            'cookie-jar': 'Cookie Jar',
            'taiyaki': 'Taiyaki Twins',
            'wish-cupcake': 'Make a Wish',
            'melon-pan': 'Melon Bun',
            'cooling-pie': 'Cooling Pie',
          },
          Difficulty.extreme: {
            'celebration-cake': 'Celebration Cake',
            'roll-cake': 'Swiss Roll',
            'cookie-express': 'Cookie Express',
            'strawberry-cake': 'Strawberry Crown',
            'tea-trolley': 'Tea Trolley',
          },
        },
        tint: CourseTint.purple,
      ),
      buildCourse(
        'catcafe',
        'Cat Café',
        'Cats, kittens and cozy café corners',
        const Color(0xFFD7B899),
        {
          Difficulty.easy: {
            'cafe-cat': 'Café Cat',
            'milk-bottle': 'Milk Bottle',
            'cat-mug': 'Cat Mug',
            'cat-bell': 'Jingle Bell',
            'cat-cookie': 'Cat Cookie',
          },
          Difficulty.medium: {
            'kitten': 'Kitten',
            'black-cat': 'Black Cat',
            'yarn-pounce': 'Yarn Pounce',
            'siamese': 'Siamese',
            'tuxedo-cat': 'Tuxedo Cat',
          },
          Difficulty.hard: {
            'cat-basket': 'Basket Nap',
            'box-cat': 'If I Fits',
            'calico': 'Calico',
            'cake-thief': 'Cake Thief',
            'book-nook': 'Book Nook',
          },
          Difficulty.extreme: {
            'sunny-window': 'Sunny Window',
            'autumn-terrace': 'Autumn Terrace',
            'reading-corner': 'Reading Corner',
            'welcome': 'Welcome In',
            'sweet-shift': 'Sweet Shift',
          },
        },
        tint: CourseTint.tan,
      ),
      buildCourse(
        'christmas',
        'Cozy Christmas',
        'Gifts, snow and warm fireside nights',
        const Color(0xFFE57373),
        {
          Difficulty.easy: {
            'golden-bell': 'Golden Bell',
            'holly-sprig': 'Holly Berry',
            'gift-box': 'Wrapped Gift',
            'pine-tree': 'Mini Tree',
            'knit-mitten': 'Cozy Mitten',
          },
          Difficulty.medium: {
            'candle': 'Holiday Candle',
            'cocoa-mug': 'Hot Cocoa',
            'holiday-wreath': 'Holiday Wreath',
            'gingerbread-cookie': 'Gingerbread Cookie',
            'yule-stocking': 'Cat Stocking',
          },
          Difficulty.hard: {
            'gift-box-cat': 'Surprise Cat',
            'winter-reindeer': 'Winter Reindeer',
            'polar-skater': 'Ice Bear',
            'twilight-snowman': 'Dapper Snowman',
            'yule-hearth': 'Cozy Hearth',
          },
          Difficulty.extreme: {
            'tree-nap-cat': 'Tree Nap',
            'sleigh-ride': 'Moonlit Sleigh',
            'snow-globe': 'Snow Globe',
            'candy-cottage': 'Sweet Cottage',
            'armchair-nap': 'Holiday Nap',
          },
        },
        tint: CourseTint.pink,
      ),
      buildCourse(
        'seaworld',
        'Sea World',
        'Fish, whales and treasures under the waves',
        const Color(0xFF2E8BC0),
        {
          Difficulty.easy: {
            'little-crab': 'Pinchy',
            'little-fish': 'Clownfish',
            'little-whale': 'Baby Whale',
            'shell': 'Seashell',
            'starfish': 'Starfish',
          },
          Difficulty.medium: {
            'dolphin': 'Dolphin Leap',
            'octopus-big': 'Wiggly Octopus',
            'sea-turtle': 'Sea Turtle',
            'seahorse': 'Seahorse',
            'submarine': 'Little Sub',
          },
          Difficulty.hard: {
            'coral-reef': 'Coral Reef',
            'lighthouse': 'Lighthouse',
            'sea-otter': 'Sea Otter',
            'shark': 'Friendly Shark',
            'treasure-chest': 'Treasure Chest',
          },
          Difficulty.extreme: {
            'beach-day': 'Beach Day',
            'fish-bowl': 'Fish Bowl',
            'penguin-ice': 'Ice Floe',
            'sunken-ship': 'Sunken Ship',
            'whale-song': 'Whale Song',
          },
        },
        tint: CourseTint.blue,
      ),
      buildCourse(
        'jungle',
        'Jungle',
        'Toucans, tigers and waterfalls in the rainforest',
        const Color(0xFF3A9D5D),
        {
          Difficulty.easy: {
            'avocado': 'Avocado',
            'banana': 'Banana',
            'frog-face': 'Froggy',
            'little-snake': 'Little Snake',
            'toucan-face': 'Toucan Pal',
          },
          Difficulty.medium: {
            'elephant': 'Big Ears',
            'frog': 'Tree Frog',
            'hibiscus': 'Hibiscus',
            'monkey': 'Cheeky Monkey',
            'tiger-face': 'Tiger Cub',
          },
          Difficulty.hard: {
            'gorilla': 'Gentle Gorilla',
            'lemur': 'Ring-tail Lemur',
            'macaw': 'Macaw',
            'red-panda': 'Red Panda',
            'toucan': 'Toucan Perch',
          },
          Difficulty.extreme: {
            'elephant-bath': 'Elephant Bath',
            'night-owl': 'Moonlit Owl',
            'temple': 'Lost Temple',
            'tiger-river': 'Tiger Stream',
            'waterfall': 'Waterfall',
          },
        },
        tint: CourseTint.green,
      ),
      buildCourse(
        'retro',
        'Retro Games',
        'Joysticks, cartridges and arcade nights',
        const Color(0xFF8E5BD8),
        {
          Difficulty.easy: {
            'bolt': 'Power Bolt',
            'cartridge': 'Game Cartridge',
            'joystick': 'Joystick',
            'pixel-heart': 'Pixel Heart',
            'potion': 'Red Potion',
          },
          Difficulty.medium: {
            'camera': 'Instant Camera',
            'cassette': 'Mixtape',
            'handheld': 'Pocket Console',
            'trophy': 'High Score Cup',
            'ufo': 'Flying Saucer',
          },
          Difficulty.hard: {
            'boombox': 'Boombox',
            'retro-tv': 'Old TV Set',
            'robot': 'Toy Robot',
            'rocket': 'Rocket Launch',
            'roller-skate': 'Roller Skate',
          },
          Difficulty.extreme: {
            'arcade-hall': 'Arcade Hall',
            'desktop-pc': 'Home Computer',
            'dungeon': 'Treasure Room',
            'game-room': 'Game Room',
            'space-level': 'Space Level',
          },
        },
        tint: CourseTint.purple,
      ),
      buildCourse(
        'gardening',
        'Gardening',
        'Seeds, veggies and harvest days in the vegetable patch',
        const Color(0xFFE57360),
        {
          Difficulty.easy: {
            'boots': 'Rain Boots',
            'flower-pot': 'Seedling Pot',
            'radish': 'Radish',
            'seed-packet': 'Seed Packet',
            'tomato': 'Tomato',
          },
          Difficulty.medium: {
            'beehive': 'Beehive',
            'corn': 'Sweet Corn',
            'eggplant': 'Eggplant',
            'ladybug': 'Ladybug',
            'scarecrow': 'Scarecrow',
          },
          Difficulty.hard: {
            'cabbage': 'Cabbage',
            'hedgehog': 'Hedgehog',
            'herb-pots': 'Herb Pots',
            'pumpkin': 'Prize Pumpkin',
            'shed': 'Garden Shed',
          },
          Difficulty.extreme: {
            'farmers-market': 'Market Stall',
            'garden-cat': 'Garden Cat',
            'harvest-day': 'Harvest Day',
            'lantern-garden': 'Lantern Garden',
            'rabbit-raid': 'Rabbit Raid',
          },
        },
        tint: CourseTint.orange,
      ),
      buildCourse(
        'tarot',
        'Tarot',
        'The major arcana drawn as cats, with candles and crystal balls',
        const Color(0xFF7986CB),
        {
          Difficulty.easy: {
            'ace-cups': 'Ace of Cups',
            'ace-pentacles': 'Ace of Pentacles',
            'ace-swords': 'Ace of Swords',
            'judgement-horn': 'Judgement Horn',
            'moon-card': 'Moon Card',
          },
          Difficulty.medium: {
            'death': 'Death',
            'devil': 'The Devil',
            'fool': 'The Fool',
            'hermit': 'The Hermit',
            'magician': 'The Magician',
          },
          Difficulty.hard: {
            'emperor': 'The Emperor',
            'high-priestess': 'The High Priestess',
            'judgement': 'Judgement',
            'justice': 'Justice',
            'lovers': 'The Lovers',
          },
          Difficulty.extreme: {
            'moon': 'The Moon',
            'star': 'The Star',
            'sun': 'The Sun',
            'tower': 'The Tower',
            'world': 'The World',
          },
        },
        tint: CourseTint.blue,
      ),
    ];

/// Every course for tests: the store list, or the sideload list with all.
List<Course> buildCourses({bool store = false}) => [...sharedCourses(), if (!store) ...sideloadOnlyCourses()];
