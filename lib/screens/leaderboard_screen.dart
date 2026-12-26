import 'package:material_ui/material_ui.dart';
import '../l10n/app_localizations.dart';
import '../services/firebase_cloud_service.dart';
import '../state/game_state.dart';
import '../theme/app_theme.dart';

/// Live Global ENP Technician Leaderboard powered by Cloud Firestore (`neuropulse-lab-db`).
/// Displays strictly PII-free technician rankings by Clinical XP and 90s ICU Stat Blitz score.
class LeaderboardScreen extends StatefulWidget {
  final GameState gameState;

  const LeaderboardScreen({super.key, required this.gameState});

  @override
  State<LeaderboardScreen> createState() => _LeaderboardScreenState();
}

class _LeaderboardScreenState extends State<LeaderboardScreen> {
  bool _byBlitz = false;
  bool _syncing = false;
  int _streamRevision = 0;
  Stream<List<LeaderboardEntry>>? _cachedStream;
  bool? _cachedByBlitz;
  String? _cachedUid;
  int? _cachedRevision;

  Stream<List<LeaderboardEntry>> _getStream(FirebaseCloudService cloud) {
    final uid = cloud.currentUser?.uid;
    if (_cachedStream == null ||
        _cachedByBlitz != _byBlitz ||
        _cachedUid != uid ||
        _cachedRevision != _streamRevision) {
      _cachedByBlitz = _byBlitz;
      _cachedUid = uid;
      _cachedRevision = _streamRevision;
      _cachedStream = cloud.watchTopLeaderboard(byBlitz: _byBlitz);
    }
    return _cachedStream!;
  }

  Future<void> _signIn() async {
    final ok =
        await FirebaseCloudService.instance.signInWithGoogle(widget.gameState);
    if (!mounted) return;
    final l10n = AppLocalizations.of(context);
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        content: Text(
          ok ? l10n.tr('cloud_signin_success') : l10n.tr('cloud_signin_failed'),
        ),
      ),
    );
  }

  Future<void> _syncNow() async {
    if (_syncing) return;
    setState(() => _syncing = true);
    final ok = await FirebaseCloudService.instance
        .syncProgressToCloud(widget.gameState);
    if (!mounted) return;
    setState(() => _syncing = false);
    final l10n = AppLocalizations.of(context);
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        content: Text(
          ok ? l10n.tr('cloud_sync_success') : l10n.tr('cloud_sync_failed'),
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    final cloud = FirebaseCloudService.instance;

    return ListenableBuilder(
      listenable: cloud,
      builder: (context, _) {
        return Scaffold(
          appBar: AppBar(
            title: Text(l10n.tr('leaderboard_title')),
            actions: [
              if (cloud.hasCloudSession)
                IconButton(
                  tooltip: l10n.tr('cloud_sync_now'),
                  onPressed: _syncing ? null : _syncNow,
                  icon: _syncing
                      ? const SizedBox(
                          width: 18,
                          height: 18,
                          child: CircularProgressIndicator(strokeWidth: 2),
                        )
                      : const Icon(Icons.cloud_upload_outlined,
                          color: AppColors.teal),
                ),
            ],
          ),
          body: SafeArea(
            child: Column(
              children: [
                // Mode Toggle: Clinical XP vs ICU Stat Blitz
                Padding(
                  padding: const EdgeInsets.fromLTRB(16, 10, 16, 10),
                  child: Row(
                    children: [
                      Expanded(
                        child: _ModeTabButton(
                          label: l10n.tr('leaderboard_tab_xp'),
                          icon: Icons.military_tech_outlined,
                          selected: !_byBlitz,
                          accent: AppColors.teal,
                          onTap: () => setState(() => _byBlitz = false),
                        ),
                      ),
                      const SizedBox(width: 10),
                      Expanded(
                        child: _ModeTabButton(
                          label: l10n.tr('leaderboard_tab_blitz'),
                          icon: Icons.flash_on_rounded,
                          selected: _byBlitz,
                          accent: AppColors.coral,
                          onTap: () => setState(() => _byBlitz = true),
                        ),
                      ),
                    ],
                  ),
                ),

                // Content
                Expanded(
                  child: !cloud.hasCloudSession
                      ? _buildSignInPrompt(l10n, cloud.isBusy)
                      : StreamBuilder<List<LeaderboardEntry>>(
                          stream: _getStream(cloud),
                          builder: (context, snapshot) {
                            if (snapshot.connectionState ==
                                ConnectionState.waiting) {
                              return const Center(
                                child: CircularProgressIndicator(),
                              );
                            }
                            if (snapshot.hasError) {
                              return _buildMessageState(
                                icon: Icons.cloud_off_outlined,
                                color: AppColors.amber,
                                title: l10n.tr('leaderboard_error_title'),
                                subtitle: l10n.tr('leaderboard_error_desc'),
                                actionLabel: l10n.tr('cloud_sync_now'),
                                onAction: () =>
                                    setState(() => _streamRevision++),
                              );
                            }
                            final entries = snapshot.data ?? const [];
                            if (entries.isEmpty) {
                              return _buildMessageState(
                                icon: Icons.emoji_events_outlined,
                                color: AppColors.teal,
                                title: l10n.tr('leaderboard_empty_title'),
                                subtitle: l10n.tr('leaderboard_empty_desc'),
                              );
                            }

                            final myUid = cloud.currentUser?.uid;
                            return ListView.builder(
                              padding:
                                  const EdgeInsets.fromLTRB(16, 4, 16, 24),
                              itemCount: entries.length + 1,
                              itemBuilder: (context, index) {
                                if (index == entries.length) {
                                  return Padding(
                                    padding: const EdgeInsets.only(top: 10),
                                    child: Text(
                                      l10n.tr('leaderboard_privacy_note'),
                                      textAlign: TextAlign.center,
                                      style: const TextStyle(
                                        fontSize: 11.5,
                                        color: AppColors.textMuted,
                                      ),
                                    ),
                                  );
                                }
                                final entry = entries[index];
                                final isMe = entry.uid == myUid;
                                return _LeaderboardRow(
                                  position: index + 1,
                                  entry: entry,
                                  byBlitz: _byBlitz,
                                  isCurrentUser: isMe,
                                  rankTitle:
                                      l10n.tr('rank_${entry.rankIndex + 1}'),
                                  youLabel: l10n.tr('leaderboard_you'),
                                );
                              },
                            );
                          },
                        ),
                ),
              ],
            ),
          ),
        );
      },
    );
  }

  Widget _buildSignInPrompt(AppLocalizations l10n, bool isBusy) {
    return Center(
      child: SingleChildScrollView(
        padding: const EdgeInsets.all(24),
        child: Container(
          padding: const EdgeInsets.all(22),
          decoration: BoxDecoration(
            color: AppColors.surface,
            borderRadius: BorderRadius.circular(20),
            border: Border.all(color: AppColors.teal.withValues(alpha: 0.45)),
          ),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              Container(
                width: 60,
                height: 60,
                decoration: BoxDecoration(
                  color: AppColors.teal.withValues(alpha: 0.14),
                  borderRadius: BorderRadius.circular(18),
                ),
                child: const Icon(
                  Icons.emoji_events_rounded,
                  color: AppColors.gold,
                  size: 32,
                ),
              ),
              const SizedBox(height: 14),
              Text(
                l10n.tr('leaderboard_signin_title'),
                textAlign: TextAlign.center,
                style: const TextStyle(
                  fontSize: 18,
                  fontWeight: FontWeight.w800,
                ),
              ),
              const SizedBox(height: 8),
              Text(
                l10n.tr('leaderboard_signin_desc'),
                textAlign: TextAlign.center,
                style: const TextStyle(
                  fontSize: 13,
                  color: AppColors.textSecondary,
                  height: 1.45,
                ),
              ),
              const SizedBox(height: 18),
              SizedBox(
                width: double.infinity,
                child: ElevatedButton.icon(
                  onPressed: isBusy ? null : _signIn,
                  icon: isBusy
                      ? const SizedBox(
                          width: 16,
                          height: 16,
                          child: CircularProgressIndicator(strokeWidth: 2),
                        )
                      : const Icon(Icons.login_rounded, size: 19),
                  label: Text(l10n.tr('cloud_signin_btn')),
                ),
              ),
              const SizedBox(height: 10),
              Text(
                l10n.tr('leaderboard_privacy_note'),
                textAlign: TextAlign.center,
                style: const TextStyle(
                  fontSize: 11,
                  color: AppColors.textMuted,
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }

  Widget _buildMessageState({
    required IconData icon,
    required Color color,
    required String title,
    required String subtitle,
    String? actionLabel,
    VoidCallback? onAction,
  }) {
    return Center(
      child: SingleChildScrollView(
        padding: const EdgeInsets.all(28),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Icon(icon, color: color, size: 42),
            const SizedBox(height: 12),
            Text(
              title,
              textAlign: TextAlign.center,
              style: const TextStyle(fontSize: 16, fontWeight: FontWeight.w800),
            ),
            const SizedBox(height: 6),
            Text(
              subtitle,
              textAlign: TextAlign.center,
              style: const TextStyle(
                fontSize: 13,
                color: AppColors.textSecondary,
              ),
            ),
            if (actionLabel != null && onAction != null) ...[
              const SizedBox(height: 16),
              OutlinedButton.icon(
                onPressed: onAction,
                icon: const Icon(Icons.refresh_rounded, size: 18),
                label: Text(actionLabel),
              ),
            ],
          ],
        ),
      ),
    );
  }
}

class _ModeTabButton extends StatelessWidget {
  final String label;
  final IconData icon;
  final bool selected;
  final Color accent;
  final VoidCallback onTap;

  const _ModeTabButton({
    required this.label,
    required this.icon,
    required this.selected,
    required this.accent,
    required this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    return InkWell(
      onTap: onTap,
      borderRadius: BorderRadius.circular(14),
      child: Container(
        padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 11),
        decoration: BoxDecoration(
          color: selected ? accent.withValues(alpha: 0.16) : AppColors.surface,
          borderRadius: BorderRadius.circular(14),
          border: Border.all(
            color: selected ? accent : AppColors.border,
            width: selected ? 1.4 : 1,
          ),
        ),
        child: Row(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            Icon(icon,
                size: 17, color: selected ? accent : AppColors.textSecondary),
            const SizedBox(width: 6),
            Flexible(
              child: Text(
                label,
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
                style: TextStyle(
                  fontSize: 12.5,
                  fontWeight: FontWeight.w800,
                  color: selected ? accent : AppColors.textSecondary,
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _LeaderboardRow extends StatelessWidget {
  final int position;
  final LeaderboardEntry entry;
  final bool byBlitz;
  final bool isCurrentUser;
  final String rankTitle;
  final String youLabel;

  const _LeaderboardRow({
    required this.position,
    required this.entry,
    required this.byBlitz,
    required this.isCurrentUser,
    required this.rankTitle,
    required this.youLabel,
  });

  Color get _medalColor {
    switch (position) {
      case 1:
        return AppColors.gold;
      case 2:
        return const Color(0xFFC0C9D6);
      case 3:
        return const Color(0xFFD98A54);
      default:
        return AppColors.textSecondary;
    }
  }

  @override
  Widget build(BuildContext context) {
    final scoreValue = byBlitz ? '${entry.bestBlitzScore}' : '${entry.totalXp}';
    final scoreUnit = byBlitz ? 'PTS' : 'XP';

    return Container(
      margin: const EdgeInsets.only(bottom: 10),
      padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 12),
      decoration: BoxDecoration(
        color: isCurrentUser
            ? AppColors.teal.withValues(alpha: 0.12)
            : AppColors.surface,
        borderRadius: BorderRadius.circular(16),
        border: Border.all(
          color: isCurrentUser ? AppColors.teal : AppColors.border,
          width: isCurrentUser ? 1.4 : 1,
        ),
      ),
      child: Row(
        children: [
          ConstrainedBox(
            constraints: const BoxConstraints(minWidth: 38, minHeight: 34),
            child: Container(
              padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 6),
              alignment: Alignment.center,
              decoration: BoxDecoration(
                color:
                    _medalColor.withValues(alpha: position <= 3 ? 0.18 : 0.08),
                borderRadius: BorderRadius.circular(10),
              ),
              child: Text(
                '#$position',
                textDirection: TextDirection.ltr,
                style: TextStyle(
                  fontFamily: 'monospace',
                  fontSize: 12.5,
                  fontWeight: FontWeight.w900,
                  color: _medalColor,
                ),
              ),
            ),
          ),
          const SizedBox(width: 12),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Row(
                  children: [
                    Flexible(
                      child: Text(
                        entry.displayName,
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: const TextStyle(
                          fontSize: 14,
                          fontWeight: FontWeight.w800,
                        ),
                      ),
                    ),
                    if (isCurrentUser) ...[
                      const SizedBox(width: 6),
                      Container(
                        padding: const EdgeInsets.symmetric(
                            horizontal: 6, vertical: 2),
                        decoration: BoxDecoration(
                          color: AppColors.teal.withValues(alpha: 0.2),
                          borderRadius: BorderRadius.circular(6),
                        ),
                        child: Text(
                          youLabel,
                          style: const TextStyle(
                            fontSize: 10,
                            fontWeight: FontWeight.w800,
                            color: AppColors.teal,
                          ),
                        ),
                      ),
                    ],
                  ],
                ),
                const SizedBox(height: 2),
                Text(
                  '$rankTitle • ${entry.accuracyPct}%',
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: const TextStyle(
                    fontSize: 11.5,
                    color: AppColors.textSecondary,
                  ),
                ),
              ],
            ),
          ),
          const SizedBox(width: 10),
          Column(
            crossAxisAlignment: CrossAxisAlignment.end,
            children: [
              Text(
                scoreValue,
                style: TextStyle(
                  fontFamily: 'monospace',
                  fontSize: 16,
                  fontWeight: FontWeight.w900,
                  color: byBlitz ? AppColors.coral : AppColors.teal,
                ),
              ),
              Text(
                scoreUnit,
                style: const TextStyle(
                  fontFamily: 'monospace',
                  fontSize: 10,
                  fontWeight: FontWeight.w700,
                  color: AppColors.textMuted,
                ),
              ),
            ],
          ),
        ],
      ),
    );
  }
}
