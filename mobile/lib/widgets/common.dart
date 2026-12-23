import 'package:flutter/material.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:url_launcher/url_launcher.dart';
import '../theme/app_theme.dart';

class SoftCard extends StatelessWidget {
  final Widget child;
  final EdgeInsetsGeometry padding;
  final VoidCallback? onTap;
  final String? semanticLabel;

  const SoftCard({
    super.key,
    required this.child,
    this.padding = const EdgeInsets.all(16),
    this.onTap,
    this.semanticLabel,
  });

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final dark = theme.brightness == Brightness.dark;
    final radius = BorderRadius.circular(AppRadii.lg);
    final body = Padding(padding: padding, child: child);

    final material = Material(
      color: theme.colorScheme.surface,
      elevation: 0,
      shape: RoundedRectangleBorder(
        borderRadius: radius,
        side: BorderSide(color: theme.colorScheme.outline),
      ),
      clipBehavior: Clip.antiAlias,
      shadowColor: AppColors.teal.withValues(alpha: dark ? 0 : 0.12),
      child: onTap == null
          ? body
          : InkWell(
              onTap: onTap,
              child: body,
            ),
    );

    final card = dark
        ? material
        : DecoratedBox(
            decoration: BoxDecoration(
              borderRadius: radius,
              boxShadow: [
                BoxShadow(
                  color: AppColors.teal.withValues(alpha: 0.06),
                  blurRadius: 18,
                  offset: const Offset(0, 8),
                ),
              ],
            ),
            child: material,
          );

    if (semanticLabel == null) return card;
    return Semantics(button: onTap != null, label: semanticLabel, child: card);
  }
}

class SectionTitle extends StatelessWidget {
  final String title;
  final String? subtitle;
  final Widget? trailing;

  const SectionTitle(this.title, {super.key, this.subtitle, this.trailing});

  @override
  Widget build(BuildContext context) {
    return Row(
      crossAxisAlignment: CrossAxisAlignment.end,
      children: [
        Expanded(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                title,
                style: GoogleFonts.sora(fontSize: 20, fontWeight: FontWeight.w700, height: 1.25),
              ),
              if (subtitle != null) ...[
                const SizedBox(height: AppSpace.xs),
                Text(subtitle!, style: TextStyle(color: context.mutedColor, height: 1.4)),
              ],
            ],
          ),
        ),
        ?trailing,
      ],
    );
  }
}

class StatusPill extends StatelessWidget {
  final String label;
  final Color color;

  const StatusPill(this.label, {super.key, required this.color});

  @override
  Widget build(BuildContext context) {
    return Semantics(
      label: 'Status $label',
      child: Container(
        padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 6),
        decoration: BoxDecoration(
          color: color.withValues(alpha: 0.12),
          borderRadius: BorderRadius.circular(8),
        ),
        child: Text(
          label,
          style: TextStyle(color: color, fontWeight: FontWeight.w700, fontSize: 12, height: 1.2),
        ),
      ),
    );
  }
}

class GradientHeader extends StatelessWidget {
  final Widget child;
  final double height;

  const GradientHeader({super.key, required this.child, this.height = 210});

  @override
  Widget build(BuildContext context) {
    return Container(
      width: double.infinity,
      constraints: BoxConstraints(minHeight: height),
      decoration: const BoxDecoration(
        gradient: LinearGradient(
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
          colors: [Color(0xFF0D7377), Color(0xFF14919B), Color(0xFF1B4965)],
        ),
      ),
      child: Stack(
        children: [
          const Positioned(
            right: -40,
            top: -30,
            child: ExcludeSemantics(child: _HeaderOrb(size: 160, color: Color(0x14FFFFFF))),
          ),
          Positioned(
            left: -20,
            bottom: 10,
            child: ExcludeSemantics(
              child: _HeaderOrb(size: 100, color: AppColors.amber.withValues(alpha: 0.18)),
            ),
          ),
          SafeArea(child: child),
        ],
      ),
    );
  }
}

class _HeaderOrb extends StatelessWidget {
  final double size;
  final Color color;
  const _HeaderOrb({required this.size, required this.color});

  @override
  Widget build(BuildContext context) {
    return Container(
      width: size,
      height: size,
      decoration: BoxDecoration(shape: BoxShape.circle, color: color),
    );
  }
}

bool textMatches(String query, Iterable<String?> parts) {
  final needle = query.trim().toLowerCase();
  if (needle.isEmpty) return true;
  return parts.any((part) => (part ?? '').toLowerCase().contains(needle));
}

class AppSearchField extends StatelessWidget {
  final String hint;
  final ValueChanged<String> onChanged;

  const AppSearchField({super.key, required this.onChanged, this.hint = 'Search'});

  @override
  Widget build(BuildContext context) {
    return TextField(
      onChanged: onChanged,
      textInputAction: TextInputAction.search,
      style: const TextStyle(fontSize: 16, height: 1.4),
      decoration: InputDecoration(
        labelText: hint,
        hintText: hint,
        prefixIcon: ExcludeSemantics(child: Icon(Icons.search_rounded, color: context.mutedColor)),
        filled: true,
        fillColor: Theme.of(context).colorScheme.surface,
      ),
    );
  }
}

class PersonAvatar extends StatelessWidget {
  final String name;
  final double radius;

  const PersonAvatar(this.name, {super.key, this.radius = 28});

  @override
  Widget build(BuildContext context) {
    final letter = name.trim().isNotEmpty ? name.trim()[0].toUpperCase() : '?';
    return CircleAvatar(
      radius: radius,
      backgroundColor: AppColors.teal.withValues(alpha: 0.15),
      child: Text(
        letter,
        style: GoogleFonts.sora(
          fontWeight: FontWeight.w700,
          color: AppColors.tealDeep,
          fontSize: radius * 0.72,
        ),
      ),
    );
  }
}

class FormBanner extends StatelessWidget {
  final String text;
  final bool error;

  const FormBanner(this.text, {super.key, this.error = true});

  @override
  Widget build(BuildContext context) {
    final color = error ? Theme.of(context).colorScheme.error : AppColors.tealDeep;
    return Semantics(
      liveRegion: true,
      container: true,
      child: Container(
        width: double.infinity,
        padding: const EdgeInsets.all(12),
        decoration: BoxDecoration(
          color: color.withValues(alpha: 0.1),
          borderRadius: BorderRadius.circular(AppRadii.sm),
          border: Border.all(color: color.withValues(alpha: 0.35)),
        ),
        child: Text(text, style: TextStyle(color: color, fontWeight: FontWeight.w700, height: 1.35)),
      ),
    );
  }
}

class LoadingPulse extends StatefulWidget {
  final Widget child;
  const LoadingPulse({super.key, required this.child});

  @override
  State<LoadingPulse> createState() => _LoadingPulseState();
}

class _LoadingPulseState extends State<LoadingPulse> with SingleTickerProviderStateMixin {
  late final AnimationController _controller = AnimationController(
    vsync: this,
    duration: const Duration(milliseconds: 900),
  );

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    final reduce = MediaQuery.of(context).disableAnimations;
    if (reduce) {
      _controller.stop();
    } else if (!_controller.isAnimating) {
      _controller.repeat(reverse: true);
    }
  }

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    if (MediaQuery.of(context).disableAnimations) return widget.child;
    final dark = Theme.of(context).brightness == Brightness.dark;
    final color = dark ? const Color(0xFF2A383B) : const Color(0xFFE4E9EB);
    return AnimatedBuilder(
      animation: _controller,
      builder: (context, child) {
        return Opacity(
          opacity: 0.45 + (_controller.value * 0.55),
          child: IconTheme(
            data: IconThemeData(color: color),
            child: child!,
          ),
        );
      },
      child: widget.child,
    );
  }
}

class SkeletonBox extends StatelessWidget {
  final double height;
  final double width;
  final double radius;

  const SkeletonBox({super.key, this.height = 14, this.width = double.infinity, this.radius = 8});

  @override
  Widget build(BuildContext context) {
    final dark = Theme.of(context).brightness == Brightness.dark;
    return Container(
      height: height,
      width: width,
      decoration: BoxDecoration(
        color: dark ? const Color(0xFF2A383B) : const Color(0xFFE4E9EB),
        borderRadius: BorderRadius.circular(radius),
      ),
    );
  }
}

class PageSkeleton extends StatelessWidget {
  final bool home;
  const PageSkeleton.home({super.key}) : home = true;
  const PageSkeleton.list({super.key}) : home = false;

  @override
  Widget build(BuildContext context) {
    return LoadingPulse(
      child: ListView(
        physics: const AlwaysScrollableScrollPhysics(),
        padding: const EdgeInsets.fromLTRB(20, 16, 20, 28),
        children: [
          if (home) ...[
            const SkeletonBox(height: 28, width: 180),
            const SizedBox(height: 10),
            const SkeletonBox(height: 14, width: 120),
            const SizedBox(height: 18),
          ] else ...[
            const SkeletonBox(height: 48, radius: 14),
            const SizedBox(height: 16),
          ],
          for (var i = 0; i < 4; i++) ...[
            SoftCard(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  const SkeletonBox(height: 16, width: 160),
                  const SizedBox(height: 10),
                  const SkeletonBox(height: 12),
                  const SizedBox(height: 8),
                  SkeletonBox(height: 12, width: i.isEven ? 220 : 140),
                ],
              ),
            ),
            const SizedBox(height: 12),
          ],
        ],
      ),
    );
  }
}

class EmptyHint extends StatelessWidget {
  final String text;
  final IconData icon;
  final String? actionLabel;
  final VoidCallback? onAction;

  const EmptyHint(
    this.text, {
    super.key,
    this.icon = Icons.inbox_outlined,
    this.actionLabel,
    this.onAction,
  });

  @override
  Widget build(BuildContext context) {
    return SoftCard(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Icon(icon, color: AppColors.teal, size: 28),
          const SizedBox(height: AppSpace.sm),
          Text(text, style: TextStyle(color: context.mutedColor, height: 1.45, fontSize: 15)),
          if (actionLabel != null && onAction != null) ...[
            const SizedBox(height: 12),
            Align(
              alignment: Alignment.centerLeft,
              child: OutlinedButton(onPressed: onAction, child: Text(actionLabel!)),
            ),
          ],
        ],
      ),
    );
  }
}

class ShellNav extends InheritedWidget {
  final void Function(int index) goTo;

  const ShellNav({super.key, required this.goTo, required super.child});

  static ShellNav? maybeOf(BuildContext context) {
    return context.dependOnInheritedWidgetOfExactType<ShellNav>();
  }

  @override
  bool updateShouldNotify(ShellNav oldWidget) => false;
}


/// Small "Developed & maintained by Adikern" line. Tapping opens adikern.com.
class DeveloperCredit extends StatelessWidget {
  const DeveloperCredit({super.key});

  @override
  Widget build(BuildContext context) {
    final color = Theme.of(context).colorScheme.onSurfaceVariant.withValues(alpha: 0.75);
    return Center(
      child: Semantics(
        link: true,
        label: 'Developed and maintained by Adikern. Opens adikern.com',
        child: InkWell(
          borderRadius: BorderRadius.circular(8),
          onTap: () => launchUrl(Uri.parse('https://adikern.com'), mode: LaunchMode.externalApplication),
          child: Padding(
            padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 10),
            child: ExcludeSemantics(
              child: Text.rich(
                TextSpan(
                  text: 'Developed & maintained by ',
                  children: [TextSpan(text: 'Adikern', style: TextStyle(fontWeight: FontWeight.w700, color: color))],
                ),
                textAlign: TextAlign.center,
                style: TextStyle(fontSize: 11.5, color: color),
              ),
            ),
          ),
        ),
      ),
    );
  }
}
