import 'dart:ui' show Color;

import '../models/puzzle.dart';
import 'build_flavor.dart';
import 'course_builder.dart';
import 'pictures.dart';

/// Ids of the courses only the sideload build has: fan art and the private
/// gift course. The store build leaves them out. Use this only in tests: the
/// ids are strings, so using them in `lib/` puts the names back in the store
/// binary.
const sideloadOnlyCourseIds = {'minecraft', 'vocaloid', 'kpop'};

/// Whether a course on sideload-only PNGs can be built. The sideload build
/// always builds it, so a missing PNG fails loudly there; a build without the
/// sideload flavor carries no such PNGs and leaves the course out instead of
/// failing at startup.
bool _hasSideloadArt(String course) => isSideloadBuild || hasPicturesOf(course);

/// Courses the store build does not ship. Saved progress for them is kept.
List<Course> sideloadOnlyCourses() => [
      if (_hasSideloadArt('minecraft'))
        buildCourse(
          'minecraft',
          'Blocky World',
          'A Minecraft-inspired collection',
          const Color(0xFF8BC34A),
          {
            Difficulty.easy: {
              'grass-block': pngArt('Grass Block'),
              'creeper-face': pngArt('Sssurprise'),
              'diamond': pngArt('Shiny Diamond'),
              'golden-apple': pngArt('Golden Apple'),
              'torch': pngArt('Torch'),
            },
            Difficulty.medium: {
              'chest': pngArt('Treasure Chest'),
              'diamond-sword': pngArt('Diamond Sword'),
              'furnace': pngArt('Cozy Furnace'),
              'pig-face': pngArt('Oink'),
              'cake': pngArt('Block Cake'),
            },
            Difficulty.hard: {
              'pig-pen': pngArt('Pig Pen'),
              'creeper': pngArt('Creeper Sneak'),
              'chicken': pngArt('Cluck'),
              'sheep': pngArt('Woolly'),
              'bee': pngArt('Buzz Buzz'),
            },
            Difficulty.extreme: {
              'cow': pngArt('Moo'),
              'ghast': pngArt('Crying Ghast'),
              'panda': pngArt('Bamboo Snack'),
              'village-house': pngArt('Village Sunset'),
              'fox': pngArt('Snowy Fox'),
            },
          },
          special: true,
          cover: '${sideloadAssetsDir}covers/minecraft.png',
        ),
      if (_hasSideloadArt('vocaloid'))
        buildCourse(
          'vocaloid',
          'Virtual Stage',
          'A Vocaloid-inspired collection',
          const Color(0xFF4DD0C8),
          {
            Difficulty.easy: {
              'leek': pngArt('Leek Swing'),
              'note': pngArt('Melody'),
              'microphone': pngArt('On Stage'),
              'orange': pngArt('Sunny Orange'),
              'clef': pngArt('Treble Clef'),
            },
            Difficulty.medium: {
              'miku': pngArt('Miku'),
              'rin': pngArt('Rin'),
              'kaito': pngArt('Kaito'),
              'meiko': pngArt('Meiko'),
              'hachune': pngArt('Hachune Miku'),
            },
            Difficulty.hard: {
              'miku-sing': pngArt('Miku Live'),
              'miku-leek': pngArt('Leek Spin'),
              'sakura-miku': pngArt('Sakura Miku'),
              'senbonzakura': pngArt('Senbonzakura'),
              'world-is-mine': pngArt('World Is Mine'),
            },
            Difficulty.extreme: {
              'road-roller': pngArt('Road Roller'),
              'snow-miku': pngArt('Snow Miku'),
              'meiko-encore': pngArt('Encore'),
              'gumi': pngArt('Gumi'),
              'moon-song': pngArt('Moonlit Melody'),
            },
          },
          special: true,
          cover: '${sideloadAssetsDir}covers/vocaloid.png',
        ),
      if (_hasSideloadArt('kpop'))
        buildCourse(
          'kpop',
          'K-Pop Stage',
          'Lightsticks, photocards and comeback stages',
          const Color(0xFFB388FF),
          {
            Difficulty.easy: {
              'lightstick': pngArt('Lightstick'),
              'earphones': pngArt('Headphones'),
              'bow': pngArt('Hair Bow'),
              'dome-lightstick': pngArt('Dome Light'),
              'finger-heart': pngArt('Finger Heart'),
            },
            Difficulty.medium: {
              'idol-girl': pngArt('Main Vocal'),
              'rapper': pngArt('Main Rapper'),
              'bunny-hat': pngArt('Bunny Hat'),
              'idol-pigtails': pngArt('Pink Twintails'),
              'idol-blue-hair': pngArt('Blue Hair'),
            },
            Difficulty.hard: {
              'dance-practice': pngArt('Dance Practice'),
              'comeback': pngArt('Comeback Stage'),
              'idol-sing': pngArt('Solo'),
              'idol-heart': pngArt('Big Heart'),
              'idol-cat-ears': pngArt('Cat Ears'),
            },
            Difficulty.extreme: {
              'award-night': pngArt('Award Night'),
              'encore': pngArt('Encore Fireworks'),
              'rooftop': pngArt('Rooftop Stage'),
              'concert-solo': pngArt('Center Stage'),
              'fan-sign': pngArt('Fan Sign'),
            },
          },
          special: true,
          cover: '${sideloadAssetsDir}covers/kpop.png',
        ),
    ];
