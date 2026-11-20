import 'package:flutter/material.dart';
import 'package:intl/intl.dart';
import 'package:provider/provider.dart';
import '../../models/models.dart';
import '../../services/api_client.dart';
import '../../state/auth_state.dart';
import '../../widgets/common.dart';

class ScheduleLessonScreen extends StatefulWidget {
  final LessonModel? existing;

  const ScheduleLessonScreen({super.key, this.existing});

  @override
  State<ScheduleLessonScreen> createState() => _ScheduleLessonScreenState();
}

class _ScheduleLessonScreenState extends State<ScheduleLessonScreen> {
  final title = TextEditingController();
  List<Map<String, dynamic>> students = [];
  int? studentId;
  DateTime when = DateTime.now().add(const Duration(hours: 1));
  int minutes = 60;
  bool loading = true;
  bool saving = false;

  @override
  void initState() {
    super.initState();
    final existing = widget.existing;
    if (existing != null) {
      title.text = existing.title;
      studentId = existing.student?.id;
      when = existing.scheduledAt ?? when;
      minutes = existing.durationMinutes;
    }
    WidgetsBinding.instance.addPostFrameCallback((_) => _load());
  }

  @override
  void dispose() {
    title.dispose();
    super.dispose();
  }

  Future<void> _load() async {
    try {
      final rows = await context.read<ApiClient>().lessonStudents();
      if (!mounted) return;
      setState(() {
        students = rows;
        studentId ??= rows.isEmpty ? null : rows.first['student']?['id'] as int?;
        loading = false;
      });
    } catch (e) {
      if (!mounted) return;
      setState(() => loading = false);
      ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text('$e')));
    }
  }

  Future<void> _pickWhen() async {
    final day = await showDatePicker(
      context: context,
      initialDate: when,
      firstDate: DateTime.now(),
      lastDate: DateTime.now().add(const Duration(days: 180)),
    );
    if (day == null || !mounted) return;
    final clock = await showTimePicker(
      context: context,
      initialTime: TimeOfDay.fromDateTime(when),
    );
    if (clock == null || !mounted) return;
    setState(() {
      when = DateTime(day.year, day.month, day.day, clock.hour, clock.minute);
    });
  }

  Future<void> _save() async {
    if (widget.existing == null && studentId == null) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('A paid student is needed before you can set a class time.')),
      );
      return;
    }
    setState(() => saving = true);
    try {
      final api = context.read<ApiClient>();
      if (widget.existing == null) {
        await api.scheduleLesson(
          studentId: studentId!,
          title: title.text.trim(),
          scheduledAt: when,
          durationMinutes: minutes,
        );
      } else {
        await api.updateLesson(
          widget.existing!.id,
          title: title.text.trim(),
          scheduledAt: when,
          durationMinutes: minutes,
        );
      }
      if (!mounted) return;
      Navigator.of(context).pop(true);
    } catch (e) {
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text('$e')));
    } finally {
      if (mounted) setState(() => saving = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    final law = context.watch<AuthState>().user?.isLaw ?? false;
    final editing = widget.existing != null;
    return Scaffold(
      appBar: AppBar(title: Text(editing ? (law ? 'Move consultation' : 'Move class') : (law ? 'Set consultation' : 'Schedule class'))),
      body: loading
          ? const PageSkeleton.list()
          : ListView(
              padding: const EdgeInsets.all(20),
              children: [
                SoftCard(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        law
                            ? 'Pick the client and the time. Video and screen share open in the same room when you both join.'
                            : 'Pick the student and the time. Video and screen share open in the same room when you both join.',
                        style: const TextStyle(height: 1.35),
                      ),
                      const SizedBox(height: 16),
                      if (!editing)
                        DropdownButtonFormField<int>(
                          initialValue: studentId,
                          items: [
                            for (final row in students)
                              if (row['student'] is Map)
                                DropdownMenuItem(
                                  value: row['student']['id'] as int,
                                  child: Text('${row['student']['name']} · ${row['package']?['name'] ?? 'Package'}'),
                                ),
                          ],
                          onChanged: (value) => setState(() => studentId = value),
                          decoration: InputDecoration(labelText: law ? 'Client' : 'Student'),
                        ),
                      if (!editing && students.isEmpty)
                        Padding(
                          padding: const EdgeInsets.only(top: 8),
                          child: Text(
                            law
                                ? 'No active paid client yet. After admin verifies a payment, that person appears here.'
                                : 'No active paid student yet. After admin verifies a payment, that student appears here.',
                            style: const TextStyle(height: 1.35),
                          ),
                        ),
                      const SizedBox(height: 12),
                      TextField(
                        controller: title,
                        decoration: InputDecoration(labelText: law ? 'Title (optional)' : 'Class title (optional)'),
                      ),
                      const SizedBox(height: 12),
                      ListTile(
                        contentPadding: EdgeInsets.zero,
                        title: const Text('Day and time'),
                        subtitle: Text(DateFormat('EEE d MMM · HH:mm').format(when)),
                        trailing: const Icon(Icons.event),
                        onTap: _pickWhen,
                      ),
                      const SizedBox(height: 8),
                      DropdownButtonFormField<int>(
                        initialValue: minutes,
                        items: const [
                          DropdownMenuItem(value: 30, child: Text('30 minutes')),
                          DropdownMenuItem(value: 45, child: Text('45 minutes')),
                          DropdownMenuItem(value: 60, child: Text('1 hour')),
                          DropdownMenuItem(value: 90, child: Text('1 hour 30 minutes')),
                          DropdownMenuItem(value: 120, child: Text('2 hours')),
                        ],
                        onChanged: (value) => setState(() => minutes = value ?? 60),
                        decoration: const InputDecoration(labelText: 'Length'),
                      ),
                      const SizedBox(height: 16),
                      SizedBox(
                        width: double.infinity,
                        child: ElevatedButton(
                          onPressed: saving || (!editing && students.isEmpty) ? null : _save,
                          child: Text(saving ? 'Saving…' : (editing ? 'Save time' : 'Save class')),
                        ),
                      ),
                    ],
                  ),
                ),
              ],
            ),
    );
  }
}
