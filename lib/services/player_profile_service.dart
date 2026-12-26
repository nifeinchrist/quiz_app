import 'package:shared_preferences/shared_preferences.dart';

class PlayerRank {
  final String title;
  final String emoji;
  final int minStars;
  final int nextStars;

  const PlayerRank({
    required this.title,
    required this.emoji,
    required this.minStars,
    required this.nextStars,
  });
}

class PlayerBadge {
  final String id;
  final String title;
  final String emoji;

  const PlayerBadge({
    required this.id,
    required this.title,
    required this.emoji,
  });
}

class PlayerProfile {
  final int totalStars;
  final int bestStreak;
  final String avatar;
  final List<String> unlockedBadgeIds;

  const PlayerProfile({
    required this.totalStars,
    required this.bestStreak,
    required this.avatar,
    required this.unlockedBadgeIds,
  });

  PlayerRank get rank {
    if (totalStars >= 500) {
      return const PlayerRank(
        title: 'Word Wizard',
        emoji: '🧙',
        minStars: 500,
        nextStars: 500,
      );
    }
    if (totalStars >= 300) {
      return const PlayerRank(
        title: 'Spelling Hero',
        emoji: '🦸',
        minStars: 300,
        nextStars: 500,
      );
    }
    if (totalStars >= 150) {
      return const PlayerRank(
        title: 'Star Reader',
        emoji: '🌟',
        minStars: 150,
        nextStars: 300,
      );
    }
    if (totalStars >= 50) {
      return const PlayerRank(
        title: 'Word Explorer',
        emoji: '🧭',
        minStars: 50,
        nextStars: 150,
      );
    }
    return const PlayerRank(
      title: 'Rising Sprout',
      emoji: '🌱',
      minStars: 0,
      nextStars: 50,
    );
  }

  double get rankProgress {
    final r = rank;
    if (r.nextStars <= r.minStars) return 1.0;
    return ((totalStars - r.minStars) / (r.nextStars - r.minStars)).clamp(
      0.0,
      1.0,
    );
  }
}

class PlayerProfileService {
  static const List<String> availableAvatars = [
    '🦉',
    '🦊',
    '🚀',
    '🐉',
    '🦄',
    '🦁',
    '🐼',
    '🐢',
    '🦋',
    '🐝',
  ];

  static const List<PlayerBadge> allBadges = [
    PlayerBadge(id: 'first_quest', title: 'First Quest', emoji: '🎉'),
    PlayerBadge(id: 'streak_3', title: 'Hot Streak', emoji: '🔥'),
    PlayerBadge(id: 'speed_demon', title: 'Speed Star', emoji: '⚡'),
    PlayerBadge(id: 'perfect_round', title: 'Perfect 10', emoji: '🏆'),
    PlayerBadge(id: 'star_100', title: 'Star Collector', emoji: '⭐'),
    PlayerBadge(id: 'word_wizard', title: 'Word Wizard', emoji: '🧙'),
  ];

  static String _key(String username, String suffix) {
    final safeName = username.trim().toLowerCase().replaceAll(RegExp(r'\s+'), '_');
    return 'profile_${safeName}_$suffix';
  }

  static Future<PlayerProfile> load(String username) async {
    final prefs = await SharedPreferences.getInstance();
    return PlayerProfile(
      totalStars: prefs.getInt(_key(username, 'stars')) ?? 0,
      bestStreak: prefs.getInt(_key(username, 'best_streak')) ?? 0,
      avatar: prefs.getString(_key(username, 'avatar')) ?? '🦉',
      unlockedBadgeIds: prefs.getStringList(_key(username, 'badges')) ?? const [],
    );
  }

  static Future<void> saveAvatar(String username, String avatar) async {
    final prefs = await SharedPreferences.getInstance();
    await prefs.setString(_key(username, 'avatar'), avatar);
  }

  static Future<List<PlayerBadge>> recordSpellingQuest({
    required String username,
    required int earnedStars,
    required int bestStreakInRound,
    required int speedBonusInRound,
    required bool perfectScore,
  }) async {
    final prefs = await SharedPreferences.getInstance();
    final current = await load(username);
    final newStars = current.totalStars + earnedStars;
    final newBestStreak = bestStreakInRound > current.bestStreak
        ? bestStreakInRound
        : current.bestStreak;
    final badges = current.unlockedBadgeIds.toSet();
    final newlyUnlocked = <PlayerBadge>[];

    void unlock(String id) {
      if (badges.add(id)) {
        final match = allBadges.where((b) => b.id == id);
        if (match.isNotEmpty) newlyUnlocked.add(match.first);
      }
    }

    unlock('first_quest');
    if (bestStreakInRound >= 3) unlock('streak_3');
    if (speedBonusInRound >= 10) unlock('speed_demon');
    if (perfectScore) unlock('perfect_round');
    if (newStars >= 100) unlock('star_100');
    if (newStars >= 500) unlock('word_wizard');

    await prefs.setInt(_key(username, 'stars'), newStars);
    await prefs.setInt(_key(username, 'best_streak'), newBestStreak);
    await prefs.setStringList(_key(username, 'badges'), badges.toList());
    return newlyUnlocked;
  }
}
