import 'package:material_ui/material_ui.dart';
import 'package:provider/provider.dart';

import '../core/download_manager.dart';
import '../core/download_task.dart';
import '../core/utils.dart';
import 'strings_scope.dart';
import 'theme.dart';

/// Orange gradient pill button (the "New download" CTA).
class GradientButton extends StatelessWidget {
  const GradientButton({
    super.key,
    required this.onPressed,
    required this.child,
    this.padding = const EdgeInsets.symmetric(horizontal: 18, vertical: 13),
  });

  final VoidCallback? onPressed;
  final Widget child;
  final EdgeInsetsGeometry padding;

  @override
  Widget build(BuildContext context) {
    final enabled = onPressed != null;
    return DecoratedBox(
      decoration: BoxDecoration(
        gradient: enabled ? kGradientOrange : null,
        color: enabled ? null : Theme.of(context).colorScheme.surfaceContainerHigh,
        borderRadius: BorderRadius.circular(12),
        boxShadow: enabled
            ? [
                BoxShadow(
                  color: kAccentDeep.withValues(alpha: 0.35),
                  blurRadius: 18,
                  offset: const Offset(0, 4),
                ),
              ]
            : null,
      ),
      child: Material(
        type: MaterialType.transparency,
        child: InkWell(
          onTap: onPressed,
          borderRadius: BorderRadius.circular(12),
          child: Padding(
            padding: padding,
            child: DefaultTextStyle(
              style: TextStyle(
                color: enabled ? kOnAccent : Theme.of(context).colorScheme.outline,
                fontWeight: FontWeight.w700,
                fontSize: 13.5,
              ),
              child: child,
            ),
          ),
        ),
      ),
    );
  }
}

/// Small uppercase letterspaced section label (LIBRARY / CATEGORIES...).
class SectionLabel extends StatelessWidget {
  const SectionLabel(this.text, {super.key});

  final String text;

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.fromLTRB(10, 14, 10, 8),
      child: Text(
        text,
        style: TextStyle(
          fontSize: 10,
          fontWeight: FontWeight.w800,
          letterSpacing: 1.4,
          color: Theme.of(context).colorScheme.outline,
        ),
      ),
    );
  }
}

/// Rounded counter badge used in sidebar rows.
class CountBadge extends StatelessWidget {
  const CountBadge({super.key, required this.count, required this.selected});

  final int count;
  final bool selected;

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 7, vertical: 2),
      decoration: BoxDecoration(
        color: selected
            ? kAccent.withValues(alpha: 0.18)
            : scheme.surfaceContainerHigh,
        borderRadius: BorderRadius.circular(8),
      ),
      child: Text(
        '$count',
        style: TextStyle(
          fontSize: 11,
          fontWeight: FontWeight.w700,
          color: selected ? kAccent : scheme.outline,
        ),
      ),
    );
  }
}

/// Page title + optional subtitle row (replaces the old AppBar titles).
class PageHeader extends StatelessWidget {
  const PageHeader({
    super.key,
    required this.title,
    this.subtitle,
    this.trailing,
    this.padding = const EdgeInsets.fromLTRB(20, 18, 20, 14),
  });

  final String title;
  final String? subtitle;
  final Widget? trailing;
  final EdgeInsetsGeometry padding;

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: padding,
      child: Row(
        children: [
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  title,
                  style: const TextStyle(fontSize: 22, fontWeight: FontWeight.w800),
                ),
                if (subtitle != null) ...[
                  const SizedBox(height: 3),
                  Text(
                    subtitle!,
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: TextStyle(
                      fontSize: 12.5,
                      color: Theme.of(context).colorScheme.outline,
                    ),
                  ),
                ],
              ],
            ),
          ),
          ?trailing,
        ],
      ),
    );
  }
}

/// Dashed circle used by the empty state.
class DashedCircle extends StatelessWidget {
  const DashedCircle({
    super.key,
    required this.size,
    required this.color,
    required this.child,
  });

  final double size;
  final Color color;
  final Widget child;

  @override
  Widget build(BuildContext context) {
    return SizedBox(
      width: size,
      height: size,
      child: Stack(
        alignment: Alignment.center,
        children: [
          Positioned.fill(
            child: CustomPaint(painter: _DashedCirclePainter(color)),
          ),
          child,
        ],
      ),
    );
  }
}

class _DashedCirclePainter extends CustomPainter {
  _DashedCirclePainter(this.color);

  final Color color;

  @override
  void paint(Canvas canvas, Size size) {
    final rect = Offset.zero & size;
    final paint = Paint()
      ..color = color
      ..style = PaintingStyle.stroke
      ..strokeWidth = 1.6
      ..strokeCap = StrokeCap.round;
    const dash = 5.0;
    const gap = 7.0;
    final circumference = 2 * 3.141592653589793 * (size.width / 2);
    final n = (circumference / (dash + gap)).floor().clamp(8, 120);
    final step = circumference / n;
    for (var i = 0; i < n; i++) {
      final start = (i * step) / circumference * 2 * 3.141592653589793;
      final sweep = (dash / circumference) * 2 * 3.141592653589793;
      canvas.drawArc(rect, start, sweep, false, paint);
    }
  }

  @override
  bool shouldRepaint(_DashedCirclePainter old) => old.color != color;
}

/// Bottom status bar: engine state, queue counts, version.
class EngineStatusBar extends StatelessWidget {
  const EngineStatusBar({super.key});

  @override
  Widget build(BuildContext context) {
    final s = StringsScope.of(context);
    final manager = context.watch<DownloadManager>();
    final scheme = Theme.of(context).colorScheme;

    final active = manager.activeCount;
    final queued = manager.tasks.where((t) => t.state == TaskState.queued).length;
    final paused = manager.tasks.where((t) => t.state == TaskState.paused).length;
    final finished =
        manager.tasks.where((t) => t.state == TaskState.completed).length;

    return Container(
      width: double.infinity,
      height: 32,
      padding: const EdgeInsets.symmetric(horizontal: 14),
      decoration: BoxDecoration(
        color: scheme.surfaceContainerLowest,
        border: Border(top: BorderSide(color: scheme.outlineVariant)),
      ),
      child: LayoutBuilder(
        builder: (context, c) {
          final compact = c.maxWidth < 640;
          return Row(
            children: [
              Container(
                width: 8,
                height: 8,
                decoration: BoxDecoration(
                  color: active > 0 ? kAccent : kGreen,
                  shape: BoxShape.circle,
                ),
              ),
              const SizedBox(width: 8),
              Flexible(
                child: Text(
                  active > 0
                      ? '$active ${s.activeWord} · ${formatSpeed(manager.totalSpeed, ar: s.isAr)}'
                      : s.engineReady,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: TextStyle(fontSize: 11.5, color: scheme.outline),
                ),
              ),
              const Spacer(),
              Flexible(
                flex: 2,
                child: FittedBox(
                  fit: BoxFit.scaleDown,
                  alignment: AlignmentDirectional.centerEnd,
                  child: Text(
                    '$queued ${s.shortQueued} · $paused ${s.shortPaused} · $finished ${s.shortFinished}',
                    style: TextStyle(fontSize: 11.5, color: scheme.outline),
                  ),
                ),
              ),
              if (!compact) ...[
                const SizedBox(width: 18),
                Text(
                  '${s.appName} 1.0',
                  style: TextStyle(
                    fontSize: 11.5,
                    fontWeight: FontWeight.w700,
                    color: scheme.outline,
                  ),
                ),
                const SizedBox(width: 18),
                Text(
                  s.localEngine,
                  style: TextStyle(fontSize: 11.5, color: scheme.outline),
                ),
              ],
            ],
          );
        },
      ),
    );
  }
}
