import 'package:flutter/material.dart';
import '../../services/app_state.dart';
import '../../theme/app_colors.dart';
import '../../widgets/empty_state.dart';
import '../../widgets/glow_card.dart';
import '../../widgets/section_header.dart';
import '../../widgets/status_badge.dart';

class HistoryScreen extends StatefulWidget {
  const HistoryScreen({super.key});

  @override
  State<HistoryScreen> createState() => _HistoryScreenState();
}

class _HistoryScreenState extends State<HistoryScreen> {
  final TextEditingController _searchController = TextEditingController();
  String _searchQuery = '';

  @override
  void dispose() {
    _searchController.dispose();
    super.dispose();
  }

  void _confirmClearHistory() {
    showDialog(
      context: context,
      builder: (ctx) => AlertDialog(
        backgroundColor: AppColors.cardBackground,
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(20),
          side: const BorderSide(color: AppColors.borders),
        ),
        title: const Text('Clear Communication History?'),
        content: const Text(
          'All previously spoken sentences in this session will be cleared from local memory.',
          style: TextStyle(color: AppColors.secondaryText, fontSize: 13),
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(ctx),
            child: const Text('Cancel', style: TextStyle(color: AppColors.secondaryText)),
          ),
          FilledButton(
            style: FilledButton.styleFrom(backgroundColor: AppColors.error),
            onPressed: () {
              AppState.instance.clearMessageHistory();
              Navigator.pop(ctx);
            },
            child: const Text('Clear All'),
          ),
        ],
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    return ListenableBuilder(
      listenable: AppState.instance,
      builder: (context, _) {
        final allMessages = AppState.instance.messages;
        final filtered = allMessages.where((m) {
          return m.text.toLowerCase().contains(_searchQuery.toLowerCase());
        }).toList();

        return ListView(
          padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 20),
          children: [
            SectionHeader(
              title: 'Spoken History',
              subtitle: 'Review, repeat, and favorite previously vocalized communications.',
              trailing: allMessages.isNotEmpty
                  ? TextButton.icon(
                      onPressed: _confirmClearHistory,
                      icon: const Icon(Icons.delete_sweep_outlined, size: 18, color: AppColors.error),
                      label: const Text('Clear All', style: TextStyle(color: AppColors.error, fontSize: 13)),
                    )
                  : null,
            ),
            const SizedBox(height: 16),

            // Search Filter Bar
            TextField(
              controller: _searchController,
              onChanged: (val) => setState(() => _searchQuery = val),
              style: const TextStyle(color: AppColors.primaryText),
              decoration: InputDecoration(
                hintText: 'Search through previous phrases...',
                prefixIcon: const Icon(Icons.search, color: AppColors.secondaryText),
                suffixIcon: _searchQuery.isNotEmpty
                    ? IconButton(
                        icon: const Icon(Icons.clear, color: AppColors.secondaryText),
                        onPressed: () {
                          _searchController.clear();
                          setState(() => _searchQuery = '');
                        },
                      )
                    : null,
                fillColor: AppColors.cardBackground,
              ),
            ),
            const SizedBox(height: 18),

            if (filtered.isEmpty)
              EmptyState(
                icon: Icons.history_rounded,
                title: _searchQuery.isEmpty ? 'No Spoken Messages Yet' : 'No Messages Match Search',
                description: _searchQuery.isEmpty
                    ? 'Messages you speak using the communication synthesizer will appear here for fast re-use.'
                    : 'No previously spoken messages match "$_searchQuery". Try a different search query.',
              )
            else
              ...filtered.map((msg) {
                final timeFormatted =
                    '${msg.timestamp.hour.toString().padLeft(2, '0')}:${msg.timestamp.minute.toString().padLeft(2, '0')}';

                return GlowCard(
                  margin: const EdgeInsets.only(bottom: 10),
                  padding: const EdgeInsets.all(16),
                  child: Row(
                    children: [
                      Container(
                        padding: const EdgeInsets.all(10),
                        decoration: BoxDecoration(
                          color: AppColors.cyanAccent.withValues(alpha: 0.12),
                          borderRadius: BorderRadius.circular(12),
                        ),
                        child: const Icon(Icons.chat_bubble_outline_rounded,
                            color: AppColors.cyanAccent, size: 20),
                      ),
                      const SizedBox(width: 14),
                      Expanded(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Text(
                              msg.text,
                              style: const TextStyle(
                                fontWeight: FontWeight.bold,
                                fontSize: 15,
                                color: AppColors.primaryText,
                              ),
                            ),
                            const SizedBox(height: 4),
                            Row(
                              children: [
                                const Icon(Icons.access_time_rounded,
                                    size: 12, color: AppColors.secondaryText),
                                const SizedBox(width: 4),
                                Text(
                                  timeFormatted,
                                  style: const TextStyle(
                                    color: AppColors.secondaryText,
                                    fontSize: 11,
                                  ),
                                ),
                                if (msg.isFavorite) ...[
                                  const SizedBox(width: 8),
                                  const StatusBadge(label: 'FAVORITE', color: AppColors.warning),
                                ],
                              ],
                            ),
                          ],
                        ),
                      ),
                      IconButton(
                        tooltip: msg.isFavorite ? 'Remove Favorite' : 'Mark Favorite',
                        icon: Icon(
                          msg.isFavorite ? Icons.star_rounded : Icons.star_outline_rounded,
                          color: msg.isFavorite ? AppColors.warning : AppColors.secondaryText,
                          size: 20,
                        ),
                        onPressed: () => AppState.instance.toggleFavoriteMessage(msg.id),
                      ),
                      IconButton(
                        tooltip: 'Speak Again',
                        icon: const Icon(Icons.volume_up_rounded,
                            color: AppColors.cyanAccent, size: 22),
                        onPressed: () {
                          AppState.instance.speakText(msg.text);
                          ScaffoldMessenger.of(context).showSnackBar(
                            SnackBar(content: Text('Vocalizing: "${msg.text}"')),
                          );
                        },
                      ),
                    ],
                  ),
                );
              }),
          ],
        );
      },
    );
  }
}
