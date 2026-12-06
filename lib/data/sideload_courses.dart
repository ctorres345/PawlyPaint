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
              'grass-block': 'Grass Block',
              'creeper-face': 'Sssurprise',
              'diamond': 'Shiny Diamond',
              'golden-apple': 'Golden Apple',
              'torch': 'Torch',
            },
            Difficulty.medium: {
              'chest': 'Treasure Chest',
              'diamond-sword': 'Diamond Sword',
              'furnace': 'Cozy Furnace',
              'pig-face': 'Oink',
              'cake': 'Block Cake',
            },
            Difficulty.hard: {
              'pig-pen': 'Pig Pen',
              'creeper': 'Creeper Sneak',
              'chicken': 'Cluck',
              'sheep': 'Woolly',
              'bee': 'Buzz Buzz',
            },
            Difficulty.extreme: {
              'cow': 'Moo',
              'ghast': 'Crying Ghast',
              'panda': 'Bamboo Snack',
              'village-house': 'Village Sunset',
              'fox': 'Snowy Fox',
            },
          },
          special: true,
          cover: '${sideloadCoversDir}minecraft.png',
          tint: CourseTint.green,
        ),
      if (_hasSideloadArt('vocaloid'))
        buildCourse(
          'vocaloid',
          'Virtual Stage',
          'A Vocaloid-inspired collection',
          const Color(0xFF4DD0C8),
          {
            Difficulty.easy: {
              'leek': 'Leek Swing',
              'note': 'Melody',
              'microphone': 'On Stage',
              'orange': 'Sunny Orange',
              'clef': 'Treble Clef',
            },
            Difficulty.medium: {
              'miku': 'Miku',
              'rin': 'Rin',
              'kaito': 'Kaito',
              'meiko': 'Meiko',
              'hachune': 'Hachune Miku',
            },
            Difficulty.hard: {
              'miku-sing': 'Miku Live',
              'miku-leek': 'Leek Spin',
              'sakura-miku': 'Sakura Miku',
              'senbonzakura': 'Senbonzakura',
              'world-is-mine': 'World Is Mine',
            },
            Difficulty.extreme: {
              'road-roller': 'Road Roller',
              'snow-miku': 'Snow Miku',
              'meiko-encore': 'Encore',
              'gumi': 'Gumi',
              'moon-song': 'Moonlit Melody',
            },
          },
          special: true,
          cover: '${sideloadCoversDir}vocaloid.png',
          tint: CourseTint.purple,
        ),
      if (_hasSideloadArt('kpop'))
        buildCourse(
          'kpop',
          'K-Pop Stage',
          'Lightsticks, photocards and comeback stages',
          const Color(0xFFB388FF),
          {
            Difficulty.easy: {
              'lightstick': 'Lightstick',
              'earphones': 'Headphones',
              'bow': 'Hair Bow',
              'dome-lightstick': 'Dome Light',
              'finger-heart': 'Finger Heart',
            },
            Difficulty.medium: {
              'idol-girl': 'Main Vocal',
              'rapper': 'Main Rapper',
              'bunny-hat': 'Bunny Hat',
              'idol-pigtails': 'Pink Twintails',
              'idol-blue-hair': 'Blue Hair',
            },
            Difficulty.hard: {
              'dance-practice': 'Dance Practice',
              'comeback': 'Comeback Stage',
              'idol-sing': 'Solo',
              'idol-heart': 'Big Heart',
              'idol-cat-ears': 'Cat Ears',
            },
            Difficulty.extreme: {
              'award-night': 'Award Night',
              'encore': 'Encore Fireworks',
              'rooftop': 'Rooftop Stage',
              'concert-solo': 'Center Stage',
              'fan-sign': 'Fan Sign',
            },
          },
          special: true,
          cover: '${sideloadCoversDir}kpop.png',
          tint: CourseTint.pink,
        ),
    ];
