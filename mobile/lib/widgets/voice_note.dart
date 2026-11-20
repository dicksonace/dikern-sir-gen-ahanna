import 'dart:async';
import 'dart:io';

import 'package:audioplayers/audioplayers.dart';
import 'package:flutter/material.dart';
import 'package:path_provider/path_provider.dart';
import 'package:record/record.dart';
import '../theme/app_theme.dart';

class VoiceNoteDraft {
  final String path;
  final String name;

  const VoiceNoteDraft(this.path, this.name);
}

class VoiceNoteBar extends StatefulWidget {
  final VoiceNoteDraft? value;
  final ValueChanged<VoiceNoteDraft?> onChanged;
  final bool enabled;

  const VoiceNoteBar({
    super.key,
    required this.value,
    required this.onChanged,
    this.enabled = true,
  });

  @override
  State<VoiceNoteBar> createState() => _VoiceNoteBarState();
}

class _VoiceNoteBarState extends State<VoiceNoteBar> {
  final recorder = AudioRecorder();
  bool recording = false;
  int seconds = 0;
  Timer? tick;

  @override
  void dispose() {
    tick?.cancel();
    recorder.dispose();
    super.dispose();
  }

  Future<void> _toggle() async {
    if (!widget.enabled) return;
    if (recording) {
      tick?.cancel();
      final path = await recorder.stop();
      setState(() => recording = false);
      if (path == null || path.isEmpty) return;
      widget.onChanged(VoiceNoteDraft(path, 'voice-note.m4a'));
      return;
    }
    final allowed = await recorder.hasPermission();
    if (!allowed) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(content: Text('Allow the microphone to send a voice note.')),
        );
      }
      return;
    }
    final dir = await getTemporaryDirectory();
    final path = '${dir.path}/voice-${DateTime.now().millisecondsSinceEpoch}.m4a';
    await recorder.start(const RecordConfig(encoder: AudioEncoder.aacLc), path: path);
    seconds = 0;
    tick?.cancel();
    tick = Timer.periodic(const Duration(seconds: 1), (_) {
      if (mounted) setState(() => seconds++);
    });
    setState(() => recording = true);
  }

  @override
  Widget build(BuildContext context) {
    final draft = widget.value;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Row(
          children: [
            Expanded(
              child: OutlinedButton.icon(
                onPressed: widget.enabled ? _toggle : null,
                icon: Icon(recording ? Icons.stop_circle_outlined : Icons.mic_none_rounded),
                label: Text(recording ? 'Stop · ${seconds}s' : 'Voice note'),
              ),
            ),
            if (draft != null) ...[
              const SizedBox(width: 8),
              IconButton(
                onPressed: widget.enabled
                    ? () => widget.onChanged(null)
                    : null,
                icon: const Icon(Icons.close),
                tooltip: 'Remove voice note',
              ),
            ],
          ],
        ),
        if (draft != null && !recording) ...[
          const SizedBox(height: 8),
          VoicePlayer(path: draft.path, label: 'Voice note ready'),
        ],
      ],
    );
  }
}

class VoicePlayer extends StatefulWidget {
  final String? path;
  final String? url;
  final Map<String, String>? headers;
  final String label;

  const VoicePlayer({
    super.key,
    this.path,
    this.url,
    this.headers,
    this.label = 'Voice note',
  });

  @override
  State<VoicePlayer> createState() => _VoicePlayerState();
}

class _VoicePlayerState extends State<VoicePlayer> {
  final player = AudioPlayer();
  bool playing = false;
  bool loading = false;

  @override
  void dispose() {
    player.dispose();
    super.dispose();
  }

  Future<void> _toggle() async {
    if (playing) {
      await player.stop();
      setState(() => playing = false);
      return;
    }
    setState(() => loading = true);
    try {
      if (widget.path != null) {
        await player.play(DeviceFileSource(widget.path!));
      } else if (widget.url != null) {
        final file = await _cached(widget.url!, widget.headers ?? const {});
        await player.play(DeviceFileSource(file.path));
      }
      player.onPlayerComplete.first.then((_) {
        if (mounted) setState(() => playing = false);
      });
      setState(() => playing = true);
    } catch (_) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(content: Text('This voice note could not play.')),
        );
      }
    } finally {
      if (mounted) setState(() => loading = false);
    }
  }

  Future<File> _cached(String url, Map<String, String> headers) async {
    final dir = await getTemporaryDirectory();
    final file = File('${dir.path}/play-${url.hashCode}.m4a');
    if (await file.exists() && await file.length() > 0) return file;
    final client = HttpClient();
    try {
      final request = await client.getUrl(Uri.parse(url));
      headers.forEach(request.headers.set);
      final response = await request.close();
      final bytes = await response.fold<List<int>>(<int>[], (all, chunk) => all..addAll(chunk));
      await file.writeAsBytes(bytes, flush: true);
      return file;
    } finally {
      client.close(force: true);
    }
  }

  @override
  Widget build(BuildContext context) {
    return Material(
      color: AppColors.teal.withValues(alpha: 0.08),
      borderRadius: BorderRadius.circular(14),
      child: InkWell(
        onTap: loading ? null : _toggle,
        borderRadius: BorderRadius.circular(14),
        child: Padding(
          padding: const EdgeInsets.all(12),
          child: Row(
            children: [
              if (loading)
                const SizedBox(width: 22, height: 22, child: CircularProgressIndicator(strokeWidth: 2))
              else
                Icon(playing ? Icons.stop_circle_outlined : Icons.play_circle_fill_rounded, color: AppColors.tealDeep),
              const SizedBox(width: 10),
              Expanded(child: Text(widget.label, style: const TextStyle(fontWeight: FontWeight.w700))),
            ],
          ),
        ),
      ),
    );
  }
}
