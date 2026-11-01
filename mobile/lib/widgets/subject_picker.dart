import 'package:flutter/material.dart';
import '../models/models.dart';
import '../theme/app_theme.dart';

class SubjectGroup {
  final String label;
  final List<Subject> subjects;

  const SubjectGroup(this.label, this.subjects);
}

class SubjectPicker extends StatelessWidget {
  final List<SubjectGroup> groups;
  final Set<int> selected;
  final ValueChanged<Set<int>> onChanged;
  final String emptyHint;

  const SubjectPicker({
    super.key,
    required this.groups,
    required this.selected,
    required this.onChanged,
    this.emptyHint = 'No subjects are listed yet.',
  });

  @override
  Widget build(BuildContext context) {
    if (groups.every((group) => group.subjects.isEmpty)) {
      return Text(emptyHint, style: const TextStyle(color: AppColors.muted, height: 1.35));
    }
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        for (final group in groups)
          if (group.subjects.isNotEmpty) ...[
            Text(group.label, style: const TextStyle(fontWeight: FontWeight.w800)),
            const SizedBox(height: 8),
            Wrap(
              spacing: 8,
              runSpacing: 8,
              children: [
                for (final subject in group.subjects)
                  FilterChip(
                    label: Text(subject.name),
                    selected: selected.contains(subject.id),
                    onSelected: (on) {
                      final next = {...selected};
                      if (on) {
                        next.add(subject.id);
                      } else {
                        next.remove(subject.id);
                      }
                      onChanged(next);
                    },
                  ),
              ],
            ),
            const SizedBox(height: 14),
          ],
      ],
    );
  }
}
