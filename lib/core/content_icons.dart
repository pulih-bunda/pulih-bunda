import 'package:flutter/material.dart';

/// Pemetaan nama ikon dari tabel konten Supabase ke ikon Material.
IconData iconForKey(String key) {
  switch (key) {
    case 'favorite':
      return Icons.favorite_outline;
    case 'water_drop':
      return Icons.water_drop_outlined;
    case 'restaurant':
      return Icons.restaurant_outlined;
    case 'monitor_heart':
      return Icons.monitor_heart_outlined;
    case 'visibility':
      return Icons.visibility_outlined;
    case 'child_care':
      return Icons.child_care_outlined;
    case 'music_note':
      return Icons.music_note_outlined;
    case 'back_hand':
      return Icons.back_hand_outlined;
    default:
      return Icons.article_outlined;
  }
}
