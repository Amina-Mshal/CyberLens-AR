import 'package:flutter/material.dart';

import '../utils/theme.dart';

class CyberCard extends StatelessWidget {
  final Widget child;
  final EdgeInsets padding;
  final VoidCallback? onTap;
  final Color? borderColor;
  const CyberCard({super.key, required this.child, this.padding = const EdgeInsets.all(16), this.onTap, this.borderColor});

  @override
  Widget build(BuildContext context) => Material(
        color: AppColors.surface,
        borderRadius: BorderRadius.circular(18),
        child: InkWell(
          borderRadius: BorderRadius.circular(18),
          onTap: onTap,
          child: Container(
            padding: padding,
            decoration: BoxDecoration(
              borderRadius: BorderRadius.circular(18),
              border: Border.all(color: borderColor ?? Colors.white10),
            ),
            child: child,
          ),
        ),
      );
}

class SeverityBadge extends StatelessWidget {
  final String severity;
  final double? score;
  const SeverityBadge({super.key, required this.severity, this.score});

  @override
  Widget build(BuildContext context) {
    final c = AppColors.severity(severity);
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
      decoration: BoxDecoration(color: c.withOpacity(0.18), borderRadius: BorderRadius.circular(20), border: Border.all(color: c)),
      child: Text(score != null ? '$severity  ${score!.toStringAsFixed(1)}' : severity,
          style: TextStyle(color: c, fontWeight: FontWeight.w700, fontSize: 12)),
    );
  }
}

class Chip2 extends StatelessWidget {
  final String label;
  final Color color;
  final IconData? icon;
  const Chip2(this.label, {super.key, this.color = AppColors.cyan, this.icon});

  @override
  Widget build(BuildContext context) => Container(
        padding: const EdgeInsets.symmetric(horizontal: 9, vertical: 4),
        decoration: BoxDecoration(color: color.withOpacity(0.15), borderRadius: BorderRadius.circular(8)),
        child: Row(mainAxisSize: MainAxisSize.min, children: [
          if (icon != null) ...[Icon(icon, size: 13, color: color), const SizedBox(width: 4)],
          Text(label, style: TextStyle(color: color, fontSize: 12, fontWeight: FontWeight.w600)),
        ]),
      );
}

class SectionTitle extends StatelessWidget {
  final String text;
  final String? subtitle;
  const SectionTitle(this.text, {super.key, this.subtitle});
  @override
  Widget build(BuildContext context) => Padding(
        padding: const EdgeInsets.only(top: 22, bottom: 8),
        child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
          Text(text, style: const TextStyle(fontSize: 17, fontWeight: FontWeight.w700)),
          if (subtitle != null) Text(subtitle!, style: const TextStyle(color: AppColors.muted, fontSize: 12.5)),
        ]),
      );
}

class DemoBanner extends StatelessWidget {
  const DemoBanner({super.key});
  @override
  Widget build(BuildContext context) => Container(
        width: double.infinity,
        padding: const EdgeInsets.all(10),
        decoration: BoxDecoration(color: AppColors.medium.withOpacity(0.15), borderRadius: BorderRadius.circular(12)),
        child: const Row(children: [
          Icon(Icons.science_outlined, color: AppColors.medium, size: 18),
          SizedBox(width: 8),
          Expanded(
              child: Text('DEMO DATA - fictional devices and DEMO-* records, not real CVEs.',
                  style: TextStyle(color: AppColors.medium, fontSize: 12.5, fontWeight: FontWeight.w600))),
        ]),
      );
}

class LoadingPulse extends StatefulWidget {
  final String message;
  const LoadingPulse(this.message, {super.key});
  @override
  State<LoadingPulse> createState() => _LoadingPulseState();
}

class _LoadingPulseState extends State<LoadingPulse> with SingleTickerProviderStateMixin {
  late final AnimationController _c = AnimationController(vsync: this, duration: const Duration(milliseconds: 1400))..repeat();
  @override
  void dispose() {
    _c.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) => Center(
        child: Column(mainAxisSize: MainAxisSize.min, children: [
          SizedBox(
            width: 90,
            height: 90,
            child: AnimatedBuilder(
              animation: _c,
              builder: (_, __) => Stack(alignment: Alignment.center, children: [
                for (final k in [0.0, 0.5])
                  Opacity(
                    opacity: 1 - ((_c.value + k) % 1.0),
                    child: Container(
                      width: 90 * ((_c.value + k) % 1.0),
                      height: 90 * ((_c.value + k) % 1.0),
                      decoration: BoxDecoration(shape: BoxShape.circle, border: Border.all(color: AppColors.cyan, width: 2)),
                    ),
                  ),
                const Icon(Icons.shield_outlined, color: AppColors.cyan, size: 34),
              ]),
            ),
          ),
          const SizedBox(height: 18),
          Text(widget.message, style: const TextStyle(color: AppColors.muted)),
        ]),
      );
}

void showError(BuildContext context, String msg) {
  ScaffoldMessenger.of(context)
    ..hideCurrentSnackBar()
    ..showSnackBar(SnackBar(
      backgroundColor: AppColors.critical.withOpacity(0.92),
      behavior: SnackBarBehavior.floating,
      duration: const Duration(seconds: 6),
      content: Text(msg),
    ));
}
