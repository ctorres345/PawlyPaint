import 'dart:ui' show Color;

import '../models/puzzle.dart';
import 'build_flavor.dart';
import 'course_builder.dart';
import 'pictures.dart';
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
            'heart': pngArt('Sweetheart'),
            'paw': pngArt('Little Paw'),
            'sun': pngArt('Sunny Day'),
            'mushroom': pngArt('Forest Friend'),
            'cherries': pngArt('Cherry Pair'),
          },
          Difficulty.medium: {
            'cat': pngArt('Curious Cat'),
            'daisy': pngArt('Daisy'),
            'strawberry': pngArt('Berry Picnic'),
            'rainbow': pngArt('After the Rain'),
            'cupcake': pngArt('Party Cupcake'),
          },
          Difficulty.hard: {
            'sunset': pngArt('Golden Hour'),
            'butterfly': pngArt('Garden Flutter'),
            'puppy': pngArt('Best Buddy'),
            'tulips': pngArt('Tulip Bouquet'),
            'moonlight': pngArt('Moonlit Watch'),
          },
          Difficulty.extreme: {
            'heart-balloons': pngArt('Heart Balloons'),
            'picnic': pngArt('Picnic Day'),
            'yarn-kitten': pngArt('Yarn Kitten'),
            'carousel': pngArt('Carousel'),
            'fireside': pngArt('Fireside Nap'),
          },
        },
      ),
      buildCourse(
        'animals',
        'Animal Friends',
        'Pets, critters and wild friends',
        const Color(0xFFFFB74D),
        {
          Difficulty.easy: {
            'fish': pngArt('Goldie'),
            'bunny': pngArt('Bun Bun'),
            'chick': pngArt('Peep'),
            'ladybug': pngArt('Lucky Bug'),
            'snail': pngArt('Slowpoke'),
          },
          Difficulty.medium: {
            'fox': pngArt('Clever Fox'),
            'penguin': pngArt('Waddles'),
            'owl': pngArt('Night Owl'),
            'frog': pngArt('Lily Hopper'),
            'whale': pngArt('Big Blue'),
          },
          Difficulty.hard: {
            'panda': pngArt('Bamboo Bear'),
            'turtle': pngArt('Sea Wanderer'),
            'hedgehog': pngArt('Prickles'),
            'parrot': pngArt('Polly'),
            'bee': pngArt('Busy Bee'),
          },
          Difficulty.extreme: {
            'hamster': pngArt('Teacup Hamster'),
            'koala': pngArt('Sleepy Koala'),
            'otter': pngArt('Otter Float'),
            'lion': pngArt('Little Lion'),
            'elephant': pngArt('Little Trunk'),
          },
        },
      ),
      buildCourse(
        'garden',
        'Garden',
        'Flowers, sprouts and sunny afternoons',
        const Color(0xFFA5D6A7),
        {
          Difficulty.easy: {
            'tulip': pngArt('First Tulip'),
            'leaf': pngArt('Fresh Leaf'),
            'cactus': pngArt('Spiky Pal'),
            'sprout': pngArt('Little Sprout'),
            'acorn': pngArt('Acorn'),
          },
          Difficulty.medium: {
            'sunflower': pngArt('Sunflower'),
            'rose': pngArt('Garden Rose'),
            'watering-can': pngArt('Watering Can'),
            'carrot': pngArt('Crunchy Carrot'),
            'birdhouse': pngArt('Birdhouse'),
          },
          Difficulty.hard: {
            'cherry-blossom': pngArt('Sakura'),
            'apple-tree': pngArt('Apple Tree'),
            'sunflower-fence': pngArt('Sunny Fence'),
            'snail-leaf': pngArt('Slow Morning'),
            'strawberry-patch': pngArt('Berry Patch'),
          },
          Difficulty.extreme: {
            'mushroom-cottage': pngArt('Mushroom Cottage'),
            'butterfly-meadow': pngArt('Butterfly Meadow'),
            'garden-fountain': pngArt('Garden Fountain'),
            'garden-gate': pngArt('Secret Gate'),
            'tree-house': pngArt('Tree House'),
          },
        },
      ),
      buildCourse(
        'sweets',
        'Sweet Treats',
        'Candy, cakes and cozy desserts',
        const Color(0xFFCE93D8),
        {
          Difficulty.easy: {
            'peppermint': pngArt('Peppermint Swirl'),
            'strawberry': pngArt('Sweet Berry'),
            'donut': pngArt('Sprinkle Donut'),
            'cupcake': pngArt('Cherry Cupcake'),
            'heart-cookie': pngArt('Heart Cookie'),
          },
          Difficulty.medium: {
            'cream-puff': pngArt('Cream Puff'),
            'cake-slice': pngArt('Strawberry Shortcake'),
            'waffle': pngArt('Syrup Waffle'),
            'gingerbread': pngArt('Ginger Friend'),
            'pudding': pngArt('Caramel Pudding'),
          },
          Difficulty.hard: {
            'cookie-jar': pngArt('Cookie Jar'),
            'taiyaki': pngArt('Taiyaki Twins'),
            'wish-cupcake': pngArt('Make a Wish'),
            'melon-pan': pngArt('Melon Bun'),
            'cooling-pie': pngArt('Cooling Pie'),
          },
          Difficulty.extreme: {
            'celebration-cake': pngArt('Celebration Cake'),
            'roll-cake': pngArt('Swiss Roll'),
            'cookie-express': pngArt('Cookie Express'),
            'strawberry-cake': pngArt('Strawberry Crown'),
            'tea-trolley': pngArt('Tea Trolley'),
          },
        },
      ),
      buildCourse(
        'catcafe',
        'Cat Café',
        'Cats, kittens and cozy café corners',
        const Color(0xFFD7B899),
        {
          Difficulty.easy: {
            'cafe-cat': pngArt('Café Cat'),
            'milk-bottle': pngArt('Milk Bottle'),
            'cat-mug': pngArt('Cat Mug'),
            'cat-bell': pngArt('Jingle Bell'),
            'cat-cookie': pngArt('Cat Cookie'),
          },
          Difficulty.medium: {
            'kitten': pngArt('Kitten'),
            'black-cat': pngArt('Black Cat'),
            'yarn-pounce': pngArt('Yarn Pounce'),
            'siamese': pngArt('Siamese'),
            'tuxedo-cat': pngArt('Tuxedo Cat'),
          },
          Difficulty.hard: {
            'cat-basket': pngArt('Basket Nap'),
            'box-cat': pngArt('If I Fits'),
            'calico': pngArt('Calico'),
            'cake-thief': pngArt('Cake Thief'),
            'book-nook': pngArt('Book Nook'),
          },
          Difficulty.extreme: {
            'sunny-window': pngArt('Sunny Window'),
            'autumn-terrace': pngArt('Autumn Terrace'),
            'reading-corner': pngArt('Reading Corner'),
            'welcome': pngArt('Welcome In'),
            'sweet-shift': pngArt('Sweet Shift'),
          },
        },
      ),
      buildCourse(
        'christmas',
        'Cozy Christmas',
        'Gifts, snow and warm fireside nights',
        const Color(0xFFE57373),
        {
          Difficulty.easy: {
            'golden-bell': pngArt('Golden Bell'),
            'holly-sprig': pngArt('Holly Berry'),
            'gift-box': pngArt('Wrapped Gift'),
            'pine-tree': pngArt('Mini Tree'),
            'knit-mitten': pngArt('Cozy Mitten'),
          },
          Difficulty.medium: {
            'candle': pngArt('Holiday Candle'),
            'cocoa-mug': pngArt('Hot Cocoa'),
            'holiday-wreath': pngArt('Holiday Wreath'),
            'gingerbread-cookie': pngArt('Gingerbread Cookie'),
            'yule-stocking': pngArt('Cat Stocking'),
          },
          Difficulty.hard: {
            'gift-box-cat': pngArt('Surprise Cat'),
            'winter-reindeer': pngArt('Winter Reindeer'),
            'polar-skater': pngArt('Ice Bear'),
            'twilight-snowman': pngArt('Dapper Snowman'),
            'yule-hearth': pngArt('Cozy Hearth'),
          },
          Difficulty.extreme: {
            'tree-nap-cat': pngArt('Tree Nap'),
            'sleigh-ride': pngArt('Moonlit Sleigh'),
            'snow-globe': pngArt('Snow Globe'),
            'candy-cottage': pngArt('Sweet Cottage'),
            'armchair-nap': pngArt('Holiday Nap'),
          },
        },
      ),
    ];

/// Every course for tests: the store list, or the sideload list with all.
List<Course> buildCourses({bool store = false}) => [...sharedCourses(), if (!store) ...sideloadOnlyCourses()];
