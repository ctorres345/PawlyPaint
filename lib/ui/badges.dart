import 'package:flutter/material.dart';

import '../state/achievements.dart';

IconData? _seriesIcon(String series) => switch (series) {
      'Perfectionist' => Icons.workspace_premium_rounded,
      'Sort combo' => Icons.bolt_rounded,
      'Gallery' => Icons.photo_library_rounded,
      'Days played' => Icons.calendar_month_rounded,
      'Time Attack' => Icons.timer_rounded,
      'Extreme' => Icons.local_fire_department_rounded,
      _ when courseMasterOf(series) != null => Icons.collections_bookmark_rounded,
      _ => null,
    };

/// The icon for [a]: every step of an active series shares the series icon shown on Badges,
/// while singles and retired badges keep their own icon.
IconData achievementIcon(Achievement a) {
  final series = a.series;
  if (series != null && !a.retired) {
    final icon = _seriesIcon(series);
    if (icon != null) return icon;
  }
  return badgeIcon(a.id);
}

/// Icon by badge id; prefer [achievementIcon] so series steps share their series icon.
IconData badgeIcon(String id) => switch (id) {
      'first' => Icons.auto_awesome_rounded,
      'hard' => Icons.grid_on_rounded,
      'extreme' => Icons.local_fire_department_rounded,
      'both' => Icons.swap_horiz_rounded,
      'sort5' => Icons.back_hand_rounded,
      'cleansort' => Icons.inventory_2_rounded,
      'stars10' => Icons.workspace_premium_rounded,
      'combo10' => Icons.bolt_rounded,
      'clock' => Icons.timer_rounded,
      'streak3' => Icons.calendar_month_rounded,
      'streak7' => Icons.whatshot_rounded,
      'course' => Icons.collections_bookmark_rounded,
      'fan' => Icons.favorite_rounded,
      'gallery.bronze' => Icons.photo_library_rounded,
      'platinum' => Icons.diamond_rounded,
      'frame.it' => Icons.filter_frames_rounded,
      'dressed.up' => Icons.checkroom_rounded,
      'night.owl' => Icons.nights_stay_rounded,
      'mochi.friend' => Icons.pets_rounded,
      _ when id.startsWith('course.') => Icons.collections_bookmark_rounded,
      _ => Icons.military_tech_rounded,
    };

/// The tier's name with a capital, as the badge rows show it.
String tierName(BadgeTier tier) => '${tier.name[0].toUpperCase()}${tier.name.substring(1)}';

/// The line that announces [b], with its tier: "New gold badge: Perfectionist". A title that already ends
/// with its tier ("Perfectionist gold") drops it, so the tier is said once.
String newBadgeLabel(Achievement b) {
  final suffix = ' ${b.tier.name}';
  final title = b.title.toLowerCase().endsWith(suffix) ? b.title.substring(0, b.title.length - suffix.length) : b.title;
  return 'New ${b.tier.name} badge: $title';
}
