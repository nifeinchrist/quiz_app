import 'package:flutter/material.dart';

import '../progress_service.dart';
import '../services/player_profile_service.dart';
import '../widgets/quest_list_components.dart';

class ProgressScreen extends StatefulWidget {
  final String username;
  final String keyStage;

  const ProgressScreen({
    super.key,
    required this.username,
    required this.keyStage,
  });

  @override
  State<ProgressScreen> createState() => _ProgressScreenState();
}

class _ProgressScreenState extends State<ProgressScreen> {
  late Future<List<ProgressRecord>> _history;
  PlayerProfile _profile = const PlayerProfile(
    totalStars: 0,
    bestStreak: 0,
    avatar: '🦉',
    unlockedBadgeIds: [],
  );

  bool get _isKeyStage2 => widget.keyStage == 'KS2';
  bool get _isAdvanced => widget.keyStage == 'ADVANCED';
  Color get _accentColor => _isAdvanced
      ? const Color(0xFF5B4B8A)
      : _isKeyStage2
      ? const Color(0xFF174A5B)
      : const Color(0xFFE76F51);
  Color get _pageColor => _isAdvanced
      ? const Color(0xFFF3F0FF)
      : _isKeyStage2
      ? const Color(0xFFEAF4F6)
      : const Color(0xFFFFF4EF);
  String get _stageName => _isAdvanced
      ? 'Advanced'
      : _isKeyStage2
      ? 'Intermediate'
      : 'Beginner';

  @override
  void initState() {
    super.initState();
    _history = ProgressService.load(widget.username);
    _loadProfile();
  }

  Future<void> _loadProfile() async {
    final loaded = await PlayerProfileService.load(widget.username);
    if (!mounted) return;
    setState(() => _profile = loaded);
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: _pageColor,
      appBar: AppBar(
        backgroundColor: _accentColor,
        foregroundColor: Colors.white,
        elevation: 0,
        title: Text(
          '$_stageName Progress',
          style: const TextStyle(fontWeight: FontWeight.bold),
        ),
      ),
      body: Container(
        decoration: BoxDecoration(
          gradient: LinearGradient(
            begin: Alignment.topCenter,
            end: Alignment.bottomCenter,
            colors: [
              _accentColor.withValues(alpha: 0.12),
              _pageColor,
              _pageColor,
            ],
          ),
        ),
        child: FutureBuilder<List<ProgressRecord>>(
          future: _history,
          builder: (context, snapshot) {
            if (snapshot.connectionState != ConnectionState.done) {
              return const Center(child: CircularProgressIndicator());
            }
            final records = (snapshot.data ?? [])
                .where(_belongsToThisStage)
                .toList();
            return RefreshIndicator(
              onRefresh: () async {
                setState(() => _history = ProgressService.load(widget.username));
                await Future.wait([_history, _loadProfile()]);
              },
              child: ListView(
                physics: const AlwaysScrollableScrollPhysics(),
                padding: const EdgeInsets.all(20),
                children: [
                  QuestHeroBanner(
                    accentColor: _accentColor,
                    eyebrow: '${_profile.rank.emoji} ${_profile.rank.title}',
                    title: 'Keep growing, ${widget.username}!',
                    subtitle:
                        '${_profile.totalStars} stars · ${_profile.unlockedBadgeIds.length}/${PlayerProfileService.allBadges.length} badges unlocked',
                    badgeIcon: Icons.workspace_premium_rounded,
                    pills: [
                      QuestHeroPill(
                        icon: Icons.star_rounded,
                        label: '${_profile.totalStars} Stars',
                      ),
                      QuestHeroPill(
                        icon: Icons.whatshot_rounded,
                        label: 'Best streak ${_profile.bestStreak}',
                      ),
                    ],
                  ),
                  const SizedBox(height: 16),
                  _buildBadgeShelf(),
                  const SizedBox(height: 18),
                  _buildSummary(records),
                  const SizedBox(height: 20),
                  _buildAwards(records),
                  const SizedBox(height: 20),
                  _buildProgressChart(records),
                  const SizedBox(height: 20),
                  Text(
                    'Recent activity',
                    style: TextStyle(
                      color: _accentColor,
                      fontSize: 21,
                      fontWeight: FontWeight.bold,
                    ),
                  ),
                  const SizedBox(height: 10),
                  if (records.isEmpty)
                    _buildEmptyState()
                  else
                    ...records.take(20).map(_buildRecord),
                ],
              ),
            );
          },
        ),
      ),
    );
  }

  bool _belongsToThisStage(ProgressRecord record) {
    if (_isAdvanced) {
      return record.section == 'ADVANCED' ||
          record.section.startsWith('Advanced ');
    }
    if (_isKeyStage2) {
      return record.section == 'KS2' || record.section.startsWith('KS2 ');
    }
    return record.section == 'KS1' ||
        (!record.section.startsWith('KS2') &&
            record.section != 'ADVANCED' &&
            !record.section.startsWith('Advanced '));
  }

  Widget _buildBadgeShelf() {
    return Container(
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(20),
        border: Border.all(
          color: _accentColor.withValues(alpha: 0.18),
          width: 1.4,
        ),
        boxShadow: [
          BoxShadow(
            color: _accentColor.withValues(alpha: 0.08),
            blurRadius: 10,
            offset: const Offset(0, 4),
          ),
        ],
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Text(_profile.avatar, style: const TextStyle(fontSize: 22)),
              const SizedBox(width: 8),
              Expanded(
                child: Text(
                  'Your Badges',
                  style: TextStyle(
                    color: _accentColor,
                    fontSize: 17,
                    fontWeight: FontWeight.w900,
                  ),
                ),
              ),
              Text(
                '${_profile.unlockedBadgeIds.length}/${PlayerProfileService.allBadges.length}',
                style: TextStyle(
                  color: _accentColor,
                  fontWeight: FontWeight.w800,
                ),
              ),
            ],
          ),
          const SizedBox(height: 10),
          Wrap(
            spacing: 8,
            runSpacing: 8,
            children: PlayerProfileService.allBadges.map((b) {
              final unlocked = _profile.unlockedBadgeIds.contains(b.id);
              return Container(
                padding: const EdgeInsets.symmetric(
                  horizontal: 10,
                  vertical: 6,
                ),
                decoration: BoxDecoration(
                  color: unlocked
                      ? _accentColor.withValues(alpha: 0.12)
                      : Colors.grey.shade100,
                  borderRadius: BorderRadius.circular(14),
                  border: Border.all(
                    color: unlocked
                        ? _accentColor.withValues(alpha: 0.45)
                        : Colors.grey.shade300,
                  ),
                ),
                child: Text(
                  '${unlocked ? b.emoji : '🔒'} ${b.title}',
                  style: TextStyle(
                    fontSize: 12,
                    fontWeight: FontWeight.w700,
                    color: unlocked ? _accentColor : Colors.grey.shade500,
                  ),
                ),
              );
            }).toList(),
          ),
        ],
      ),
    );
  }

  Widget _buildSummary(List<ProgressRecord> records) {
    final average = records.isEmpty
        ? 0
        : (records.map((record) => record.percentage).reduce((a, b) => a + b) /
                  records.length)
              .round();
    final xp = records.fold<int>(
      0,
      (total, record) => total + (record.percentage / 10).ceil(),
    );
    final streak = _calculateStreak(records);
    return Wrap(
      spacing: 10,
      runSpacing: 10,
      children: [
        SizedBox(
          width: (MediaQuery.sizeOf(context).width - 50) / 2,
          child: _stat('Activities', '${records.length}', Icons.school_rounded),
        ),
        SizedBox(
          width: (MediaQuery.sizeOf(context).width - 50) / 2,
          child: _stat('Average', '$average%', Icons.trending_up_rounded),
        ),
        SizedBox(
          width: (MediaQuery.sizeOf(context).width - 50) / 2,
          child: _stat('Learning XP', '$xp', Icons.bolt_rounded),
        ),
        SizedBox(
          width: (MediaQuery.sizeOf(context).width - 50) / 2,
          child: _stat('Day streak', '$streak', Icons.local_fire_department),
        ),
      ],
    );
  }

  int _calculateStreak(List<ProgressRecord> records) {
    if (records.isEmpty) return 0;

    final days =
        records
            .map(
              (record) => DateTime(
                record.completedAt.year,
                record.completedAt.month,
                record.completedAt.day,
              ),
            )
            .toSet()
            .toList()
          ..sort((a, b) => b.compareTo(a));

    final today = DateTime.now();
    final currentDay = DateTime(today.year, today.month, today.day);
    final newest = days.first;
    if (newest != currentDay &&
        newest != currentDay.subtract(const Duration(days: 1))) {
      return 0;
    }

    var streak = 1;
    for (var index = 1; index < days.length; index++) {
      if (days[index - 1].difference(days[index]).inDays == 1) {
        streak++;
      } else {
        break;
      }
    }
    return streak;
  }

  Widget _stat(String label, String value, IconData icon) {
    return Container(
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(16),
        border: Border.all(color: _accentColor.withValues(alpha: 0.2)),
      ),
      child: Column(
        children: [
          Icon(icon, color: _accentColor, size: 30),
          const SizedBox(height: 8),
          Text(
            value,
            style: const TextStyle(fontSize: 22, fontWeight: FontWeight.bold),
          ),
          Text(label, style: const TextStyle(color: Colors.black54)),
        ],
      ),
    );
  }

  Widget _buildAwards(List<ProgressRecord> records) {
    final spellingRecords = records
        .where((record) => record.activity.startsWith('Spelling | '))
        .toList();
    final highScoringRecords = records
        .where((record) => record.percentage >= 90)
        .length;
    final streak = _calculateStreak(records);
    final xp = records.fold<int>(
      0,
      (total, record) => total + (record.percentage / 10).ceil(),
    );
    final awards =
        <({String title, String detail, IconData icon, bool earned})>[
          (
            title: 'First steps',
            detail: 'Complete your first activity',
            icon: Icons.flag_rounded,
            earned: records.isNotEmpty,
          ),
          (
            title: 'Perfect score',
            detail: 'Get 100% in an activity',
            icon: Icons.star_rounded,
            earned: records.any((record) => record.percentage == 100),
          ),
          (
            title: 'Outstanding',
            detail: 'Score 85% or higher',
            icon: Icons.emoji_events_rounded,
            earned: records.any((record) => record.percentage >= 85),
          ),
          (
            title: 'Three in a row',
            detail: 'Complete three activities',
            icon: Icons.local_fire_department_rounded,
            earned: records.length >= 3,
          ),
          (
            title: 'All-round learner',
            detail: 'Try all three sections',
            icon: Icons.workspace_premium_rounded,
            earned: records.map((record) => record.section).toSet().length >= 3,
          ),
          (
            title: 'Spelling Starter',
            detail: 'Complete a spelling adventure',
            icon: Icons.hearing_rounded,
            earned: spellingRecords.isNotEmpty,
          ),
          (
            title: 'Word Explorer',
            detail: 'Complete three spelling adventures',
            icon: Icons.explore_rounded,
            earned: spellingRecords.length >= 3,
          ),
          (
            title: 'Perfect Speller',
            detail: 'Get every spelling word right',
            icon: Icons.spellcheck_rounded,
            earned: spellingRecords.any((record) => record.percentage == 100),
          ),
          (
            title: 'Super Learner',
            detail: 'Complete five activities',
            icon: Icons.school_rounded,
            earned: records.length >= 5,
          ),
          (
            title: 'High Scorer',
            detail: 'Score 90% or higher in three activities',
            icon: Icons.trending_up_rounded,
            earned: highScoringRecords >= 3,
          ),
          (
            title: 'Busy Learner',
            detail: 'Complete ten activities',
            icon: Icons.rocket_launch_rounded,
            earned: records.length >= 10,
          ),
          (
            title: 'Word Champion',
            detail: 'Complete ten spelling adventures',
            icon: Icons.emoji_events_rounded,
            earned: spellingRecords.length >= 10,
          ),
          (
            title: 'Three-Day Streak',
            detail: 'Learn on three consecutive days',
            icon: Icons.local_fire_department_rounded,
            earned: streak >= 3,
          ),
          (
            title: 'Week of Learning',
            detail: 'Keep a seven-day streak',
            icon: Icons.calendar_month_rounded,
            earned: streak >= 7,
          ),
          (
            title: 'XP Collector',
            detail: 'Earn 100 Learning XP',
            icon: Icons.bolt_rounded,
            earned: xp >= 100,
          ),
        ];
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(
          'Awards',
          style: TextStyle(
            color: _accentColor,
            fontSize: 21,
            fontWeight: FontWeight.bold,
          ),
        ),
        const SizedBox(height: 10),
        SizedBox(
          height: 180,
          child: ListView.separated(
            scrollDirection: Axis.horizontal,
            itemCount: awards.length,
            separatorBuilder: (_, index) => const SizedBox(width: 10),
            itemBuilder: (context, index) {
              final award = awards[index];
              return Container(
                width: 150,
                padding: const EdgeInsets.all(12),
                decoration: BoxDecoration(
                  color: award.earned
                      ? Colors.amber.shade50
                      : Colors.grey.shade100,
                  borderRadius: BorderRadius.circular(14),
                  border: Border.all(
                    color: award.earned ? Colors.amber : Colors.grey.shade300,
                  ),
                ),
                child: Column(
                  children: [
                    Icon(
                      award.icon,
                      size: 34,
                      color: award.earned ? Colors.amber.shade800 : Colors.grey,
                    ),
                    const SizedBox(height: 6),
                    Text(
                      award.title,
                      textAlign: TextAlign.center,
                      maxLines: 2,
                      overflow: TextOverflow.ellipsis,
                      style: const TextStyle(
                        fontSize: 15,
                        fontWeight: FontWeight.bold,
                        color: Colors.black87,
                      ),
                    ),
                    const SizedBox(height: 3),
                    Expanded(
                      child: Text(
                        award.detail,
                        textAlign: TextAlign.center,
                        maxLines: 3,
                        overflow: TextOverflow.ellipsis,
                        style: const TextStyle(
                          fontSize: 13,
                          height: 1.2,
                          color: Colors.black87,
                        ),
                      ),
                    ),
                    const SizedBox(height: 5),
                    Text(
                      award.earned ? 'Earned' : 'Not earned yet',
                      textAlign: TextAlign.center,
                      style: TextStyle(
                        fontSize: 13,
                        fontWeight: FontWeight.w700,
                        color: award.earned
                            ? Colors.green.shade800
                            : Colors.black54,
                      ),
                    ),
                  ],
                ),
              );
            },
          ),
        ),
      ],
    );
  }

  Widget _buildProgressChart(List<ProgressRecord> records) {
    final chartRecords = records.take(8).toList();
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(
          'Progress chart',
          style: TextStyle(
            color: _accentColor,
            fontSize: 21,
            fontWeight: FontWeight.bold,
          ),
        ),
        const SizedBox(height: 10),
        Card(
          child: Padding(
            padding: const EdgeInsets.all(16),
            child: chartRecords.isEmpty
                ? const Text(
                    'Complete an activity to see your scores here.',
                    style: TextStyle(fontSize: 15),
                  )
                : Column(
                    children: chartRecords.map((record) {
                      final progress = record.percentage / 100;
                      return Padding(
                        padding: const EdgeInsets.only(bottom: 14),
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Row(
                              children: [
                                Expanded(
                                  child: Text(
                                    record.activity,
                                    maxLines: 2,
                                    overflow: TextOverflow.ellipsis,
                                    style: const TextStyle(
                                      fontSize: 15,
                                      fontWeight: FontWeight.w600,
                                    ),
                                  ),
                                ),
                                const SizedBox(width: 12),
                                Text(
                                  '${record.percentage}%',
                                  style: TextStyle(
                                    color: _accentColor,
                                    fontSize: 15,
                                    fontWeight: FontWeight.bold,
                                  ),
                                ),
                              ],
                            ),
                            const SizedBox(height: 6),
                            LinearProgressIndicator(
                              value: progress.clamp(0.0, 1.0),
                              minHeight: 10,
                              borderRadius: BorderRadius.circular(8),
                              backgroundColor: _accentColor.withValues(
                                alpha: 0.15,
                              ),
                              valueColor: AlwaysStoppedAnimation<Color>(
                                _accentColor,
                              ),
                            ),
                          ],
                        ),
                      );
                    }).toList(),
                  ),
          ),
        ),
      ],
    );
  }

  Widget _buildRecord(ProgressRecord record) {
    return Card(
      margin: const EdgeInsets.only(bottom: 10),
      child: Padding(
        padding: const EdgeInsets.all(16),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Expanded(
                  child: Text(
                    record.activity,
                    style: const TextStyle(
                      fontSize: 17,
                      fontWeight: FontWeight.bold,
                    ),
                  ),
                ),
                const SizedBox(width: 12),
                Container(
                  padding: const EdgeInsets.symmetric(
                    horizontal: 10,
                    vertical: 6,
                  ),
                  decoration: BoxDecoration(
                    color: _accentColor,
                    borderRadius: BorderRadius.circular(10),
                  ),
                  child: Text(
                    '${record.percentage}%',
                    style: const TextStyle(
                      color: Colors.white,
                      fontSize: 16,
                      fontWeight: FontWeight.bold,
                    ),
                  ),
                ),
              ],
            ),
            const SizedBox(height: 8),
            Text(
              record.section,
              style: TextStyle(
                color: _accentColor,
                fontSize: 14,
                fontWeight: FontWeight.w600,
              ),
            ),
            const SizedBox(height: 12),
            Wrap(
              spacing: 16,
              runSpacing: 6,
              children: [
                if (record.activity.startsWith('Spelling | '))
                  Text(
                    'Spelling: ${record.writtenScore}/${record.writtenTotal}',
                    style: const TextStyle(fontSize: 14),
                  )
                else ...[
                  Text(
                    'MCQ: ${record.multipleChoiceScore}/${record.multipleChoiceTotal}',
                    style: const TextStyle(fontSize: 14),
                  ),
                  Text(
                    'Theory: ${record.writtenScore == record.writtenScore.roundToDouble() ? record.writtenScore.toStringAsFixed(0) : record.writtenScore.toStringAsFixed(1)}/${record.writtenTotal}',
                    style: const TextStyle(fontSize: 14),
                  ),
                ],
                Text(
                  _date(record.completedAt),
                  style: const TextStyle(fontSize: 14, color: Colors.black54),
                ),
              ],
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildEmptyState() {
    return Card(
      child: Padding(
        padding: const EdgeInsets.all(24),
        child: Column(
          children: [
            Icon(Icons.insights_rounded, size: 48, color: _accentColor),
            const SizedBox(height: 8),
            const Text(
              'No results yet',
              style: TextStyle(fontSize: 18, fontWeight: FontWeight.bold),
            ),
            const SizedBox(height: 4),
            const Text(
              'Complete an activity to start building your progress.',
              textAlign: TextAlign.center,
            ),
          ],
        ),
      ),
    );
  }

  String _date(DateTime date) => '${date.day}/${date.month}/${date.year}';
}
