import 'package:flutter/material.dart';
import '../../models/participant.dart';
import '../../services/app_state.dart';
import '../../theme/app_colors.dart';
import '../../widgets/empty_state.dart';
import '../../widgets/glow_card.dart';
import '../../widgets/section_header.dart';
import '../../widgets/status_badge.dart';

class ParticipantsScreen extends StatefulWidget {
  const ParticipantsScreen({super.key});

  @override
  State<ParticipantsScreen> createState() => _ParticipantsScreenState();
}

class _ParticipantsScreenState extends State<ParticipantsScreen> {
  final TextEditingController _searchController = TextEditingController();
  String _searchQuery = '';

  @override
  void dispose() {
    _searchController.dispose();
    super.dispose();
  }

  void _showAddEditDialog([Participant? existing]) {
    final nameCtrl = TextEditingController(text: existing?.name ?? '');
    final ageCtrl = TextEditingController(text: existing?.age?.toString() ?? '');
    final notesCtrl = TextEditingController(text: existing?.notes ?? '');
    final formKey = GlobalKey<FormState>();

    showDialog(
      context: context,
      builder: (dialogCtx) => AlertDialog(
        backgroundColor: AppColors.cardBackground,
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(20),
          side: const BorderSide(color: AppColors.borders),
        ),
        title: Text(
          existing == null ? 'Register Study Participant' : 'Edit Participant',
          style: const TextStyle(fontWeight: FontWeight.bold, color: AppColors.primaryText),
        ),
        content: SizedBox(
          width: 440,
          child: Form(
            key: formKey,
            child: SingleChildScrollView(
              child: Column(
                mainAxisSize: MainAxisSize.min,
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  const Text(
                    'De-identification standard: Use aliases or alphanumeric study codes only. Do not record government IDs or private medical numbers.',
                    style: TextStyle(color: AppColors.secondaryText, fontSize: 11, height: 1.4),
                  ),
                  const SizedBox(height: 16),
                  TextFormField(
                    controller: nameCtrl,
                    style: const TextStyle(color: AppColors.primaryText),
                    decoration: const InputDecoration(
                      labelText: 'Participant Alias / Code *',
                      hintText: 'e.g. Participant Delta',
                      prefixIcon: Icon(Icons.badge_outlined, color: AppColors.secondaryText),
                    ),
                    validator: (val) =>
                        (val == null || val.trim().isEmpty) ? 'Please enter a participant alias' : null,
                  ),
                  const SizedBox(height: 14),
                  TextFormField(
                    controller: ageCtrl,
                    keyboardType: TextInputType.number,
                    style: const TextStyle(color: AppColors.primaryText),
                    decoration: const InputDecoration(
                      labelText: 'Optional Age (Years)',
                      hintText: 'e.g. 42',
                      prefixIcon: Icon(Icons.cake_outlined, color: AppColors.secondaryText),
                    ),
                  ),
                  const SizedBox(height: 14),
                  TextFormField(
                    controller: notesCtrl,
                    minLines: 2,
                    maxLines: 4,
                    style: const TextStyle(color: AppColors.primaryText),
                    decoration: const InputDecoration(
                      labelText: 'Clinical & Sensor Placement Notes',
                      hintText: 'e.g. Right submental electrode, neckband circumference 36cm',
                      prefixIcon: Icon(Icons.note_alt_outlined, color: AppColors.secondaryText),
                    ),
                  ),
                ],
              ),
            ),
          ),
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(dialogCtx),
            child: const Text('Cancel', style: TextStyle(color: AppColors.secondaryText)),
          ),
          FilledButton(
            onPressed: () {
              if (formKey.currentState!.validate()) {
                final ageVal = int.tryParse(ageCtrl.text.trim());
                final notesVal = notesCtrl.text.trim().isEmpty ? null : notesCtrl.text.trim();

                if (existing == null) {
                  AppState.instance.addParticipant(
                    nameCtrl.text.trim(),
                    age: ageVal,
                    notes: notesVal,
                  );
                } else {
                  AppState.instance.updateParticipant(
                    existing.id,
                    name: nameCtrl.text.trim(),
                    age: ageVal,
                    notes: notesVal,
                  );
                }
                Navigator.pop(dialogCtx);
              }
            },
            child: Text(existing == null ? 'Register' : 'Save Changes'),
          ),
        ],
      ),
    );
  }

  void _showDetailsDialog(Participant p) {
    showDialog(
      context: context,
      builder: (ctx) => AlertDialog(
        backgroundColor: AppColors.cardBackground,
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(20),
          side: const BorderSide(color: AppColors.borders),
        ),
        title: Row(
          children: [
            Container(
              padding: const EdgeInsets.all(8),
              decoration: BoxDecoration(
                color: AppColors.cyanAccent.withValues(alpha: 0.15),
                borderRadius: BorderRadius.circular(10),
              ),
              child: const Icon(Icons.person, color: AppColors.cyanAccent, size: 22),
            ),
            const SizedBox(width: 12),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(p.name, style: const TextStyle(fontSize: 18, fontWeight: FontWeight.bold)),
                  Text(p.id, style: const TextStyle(color: AppColors.cyanAccent, fontSize: 12)),
                ],
              ),
            ),
          ],
        ),
        content: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          mainAxisSize: MainAxisSize.min,
          children: [
            _DetailField(label: 'Unique Study ID', value: p.id),
            _DetailField(label: 'Age', value: p.age != null ? '${p.age} years' : 'Not recorded'),
            _DetailField(
              label: 'Registration Date',
              value: '${p.createdAt.year}-${p.createdAt.month.toString().padLeft(2, '0')}-${p.createdAt.day.toString().padLeft(2, '0')}',
            ),
            _DetailField(label: 'Notes & Sensor Fit', value: p.notes ?? 'No clinical notes provided.'),
            const SizedBox(height: 12),
            const StatusBadge(
              label: 'DE-IDENTIFIED PROTOCOL',
              color: AppColors.success,
            ),
          ],
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(ctx),
            child: const Text('Close', style: TextStyle(color: AppColors.cyanAccent)),
          ),
        ],
      ),
    );
  }

  void _confirmDelete(Participant p) {
    showDialog(
      context: context,
      builder: (ctx) => AlertDialog(
        backgroundColor: AppColors.cardBackground,
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(20),
          side: const BorderSide(color: AppColors.borders),
        ),
        title: const Text('Delete Participant Record?'),
        content: Text(
          'Are you sure you want to delete ${p.name} (${p.id})? Associated mock dataset references will be decoupled.',
          style: const TextStyle(color: AppColors.secondaryText, fontSize: 13),
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(ctx),
            child: const Text('Cancel', style: TextStyle(color: AppColors.secondaryText)),
          ),
          FilledButton(
            style: FilledButton.styleFrom(backgroundColor: AppColors.error),
            onPressed: () {
              AppState.instance.deleteParticipant(p.id);
              Navigator.pop(ctx);
            },
            child: const Text('Delete'),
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
        final allParticipants = AppState.instance.participants;
        final filtered = allParticipants.where((p) {
          final query = _searchQuery.toLowerCase();
          return p.name.toLowerCase().contains(query) ||
              p.id.toLowerCase().contains(query) ||
              (p.notes?.toLowerCase().contains(query) ?? false);
        }).toList();

        return ListView(
          padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 24),
          children: [
            SectionHeader(
              title: 'Participants',
              subtitle: 'De-identified registry for speech muscle sensor calibration and data capture.',
              trailing: FilledButton.icon(
                onPressed: () => _showAddEditDialog(),
                icon: const Icon(Icons.person_add_alt_1, size: 18),
                label: const Text('Add Participant'),
              ),
            ),
            const SizedBox(height: 18),

            // Search Bar
            TextField(
              controller: _searchController,
              onChanged: (val) => setState(() => _searchQuery = val),
              style: const TextStyle(color: AppColors.primaryText),
              decoration: InputDecoration(
                hintText: 'Search by ID, alias, or sensor notes...',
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

            // Privacy Assurance Card
            Container(
              padding: const EdgeInsets.all(14),
              decoration: BoxDecoration(
                color: AppColors.elevatedSurface.withValues(alpha: 0.6),
                borderRadius: BorderRadius.circular(14),
                border: Border.all(color: AppColors.borders.withValues(alpha: 0.7)),
              ),
              child: const Row(
                children: [
                  Icon(Icons.privacy_tip_outlined, color: AppColors.cyanAccent, size: 22),
                  SizedBox(width: 12),
                  Expanded(
                    child: Text(
                      'Privacy Notice: Personal and health records are held locally in-memory during testing. No biometric data is uploaded without verified institutional consent.',
                      style: TextStyle(color: AppColors.secondaryText, fontSize: 11, height: 1.4),
                    ),
                  ),
                ],
              ),
            ),
            const SizedBox(height: 18),

            if (filtered.isEmpty)
              EmptyState(
                icon: Icons.people_outline,
                title: _searchQuery.isEmpty ? 'No Participants Registered' : 'No Matching Participants',
                description: _searchQuery.isEmpty
                    ? 'Start by registering a study volunteer or subject code to collect calibration sEMG signals.'
                    : 'No participant records match "$_searchQuery". Try searching by another keyword or clear the filter.',
                buttonLabel: _searchQuery.isEmpty ? 'Register Participant' : null,
                onButtonPressed: _searchQuery.isEmpty ? () => _showAddEditDialog() : null,
              )
            else
              ...filtered.map((participant) {
                return GlowCard(
                  margin: const EdgeInsets.only(bottom: 12),
                  padding: const EdgeInsets.all(16),
                  onTap: () => _showDetailsDialog(participant),
                  child: Row(
                    children: [
                      CircleAvatar(
                        radius: 22,
                        backgroundColor: AppColors.primaryElectricBlue.withValues(alpha: 0.18),
                        child: Text(
                          participant.id.split('-').last,
                          style: const TextStyle(
                            color: AppColors.cyanAccent,
                            fontSize: 12,
                            fontWeight: FontWeight.bold,
                          ),
                        ),
                      ),
                      const SizedBox(width: 16),
                      Expanded(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Row(
                              children: [
                                Text(
                                  participant.name,
                                  style: const TextStyle(
                                    fontWeight: FontWeight.bold,
                                    fontSize: 15,
                                    color: AppColors.primaryText,
                                  ),
                                ),
                                const SizedBox(width: 8),
                                if (participant.age != null)
                                  Container(
                                    padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 2),
                                    decoration: BoxDecoration(
                                      color: AppColors.elevatedSurface,
                                      borderRadius: BorderRadius.circular(6),
                                      border: Border.all(color: AppColors.borders),
                                    ),
                                    child: Text(
                                      '${participant.age}y',
                                      style: const TextStyle(
                                        color: AppColors.secondaryText,
                                        fontSize: 10,
                                      ),
                                    ),
                                  ),
                              ],
                            ),
                            const SizedBox(height: 4),
                            Text(
                              participant.notes ?? 'No clinical notes recorded.',
                              maxLines: 1,
                              overflow: TextOverflow.ellipsis,
                              style: const TextStyle(
                                color: AppColors.secondaryText,
                                fontSize: 12,
                              ),
                            ),
                          ],
                        ),
                      ),
                      IconButton(
                        tooltip: 'Edit Participant',
                        icon: const Icon(Icons.edit_outlined, size: 18, color: AppColors.cyanAccent),
                        onPressed: () => _showAddEditDialog(participant),
                      ),
                      IconButton(
                        tooltip: 'Delete Participant',
                        icon: const Icon(Icons.delete_outline, size: 18, color: AppColors.error),
                        onPressed: () => _confirmDelete(participant),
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

class _DetailField extends StatelessWidget {
  final String label;
  final String value;

  const _DetailField({required this.label, required this.value});

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.only(bottom: 10),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            label.toUpperCase(),
            style: const TextStyle(
              color: AppColors.secondaryText,
              fontSize: 10,
              fontWeight: FontWeight.bold,
              letterSpacing: 1.0,
            ),
          ),
          const SizedBox(height: 3),
          Text(
            value,
            style: const TextStyle(color: AppColors.primaryText, fontSize: 13, height: 1.35),
          ),
        ],
      ),
    );
  }
}
