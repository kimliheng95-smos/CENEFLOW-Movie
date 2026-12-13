import 'package:flutter/material.dart';
import '../../core/theme/cineflow_theme.dart';

/// Animated CINEFLOW cinema emblem with entrance scale/fade and subtle spotlight pulse.
class CineflowAnimatedLogo extends StatefulWidget {
  final bool compact;
  final String? subtitle;

  const CineflowAnimatedLogo({
    super.key,
    this.compact = false,
    this.subtitle,
  });

  @override
  State<CineflowAnimatedLogo> createState() => _CineflowAnimatedLogoState();
}

class _CineflowAnimatedLogoState extends State<CineflowAnimatedLogo>
    with TickerProviderStateMixin {
  late final AnimationController _introCtrl;
  late final AnimationController _pulseCtrl;
  late final Animation<double> _scale;
  late final Animation<double> _fade;
  late final Animation<Offset> _slide;
  late final Animation<double> _pulse;

  @override
  void initState() {
    super.initState();
    _introCtrl = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 850),
    );
    _pulseCtrl = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 2200),
    )..repeat(reverse: true);

    _scale = CurvedAnimation(parent: _introCtrl, curve: Curves.easeOutBack);
    _fade = CurvedAnimation(parent: _introCtrl, curve: Curves.easeOut);
    _slide = Tween<Offset>(
      begin: const Offset(0, 0.22),
      end: Offset.zero,
    ).animate(CurvedAnimation(parent: _introCtrl, curve: Curves.easeOutCubic));
    _pulse = Tween<double>(begin: 0.35, end: 0.85).animate(
      CurvedAnimation(parent: _pulseCtrl, curve: Curves.easeInOut),
    );

    _introCtrl.forward();
  }

  @override
  void dispose() {
    _introCtrl.dispose();
    _pulseCtrl.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final badgeSize = widget.compact ? 64.0 : 88.0;
    final iconSize = widget.compact ? 32.0 : 44.0;
    final titleSize = widget.compact ? 24.0 : 32.0;

    return FadeTransition(
      opacity: _fade,
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          ScaleTransition(
            scale: _scale,
            child: AnimatedBuilder(
              animation: _pulse,
              builder: (_, child) {
                return Container(
                  width: badgeSize,
                  height: badgeSize,
                  decoration: BoxDecoration(
                    shape: BoxShape.circle,
                    gradient: const LinearGradient(
                      begin: Alignment.topLeft,
                      end: Alignment.bottomRight,
                      colors: [
                        CineflowTheme.accentCrimson,
                        CineflowTheme.accentViolet,
                      ],
                    ),
                    border: Border.all(
                      color: Color.lerp(
                        const Color(0x66FBBF24),
                        const Color(0xCCFBBF24),
                        _pulse.value,
                      )!,
                      width: 1.8,
                    ),
                    boxShadow: [
                      BoxShadow(
                        color: CineflowTheme.accentCrimson.withValues(alpha: 0.42 * _pulse.value),
                        blurRadius: widget.compact ? 24 : 36,
                        spreadRadius: widget.compact ? 2 : 5,
                      ),
                      BoxShadow(
                        color: CineflowTheme.accentViolet.withValues(alpha: 0.28 * _pulse.value),
                        blurRadius: widget.compact ? 26 : 40,
                        spreadRadius: 1,
                      ),
                    ],
                  ),
                  child: child,
                );
              },
              child: Stack(
                alignment: Alignment.center,
                children: [
                  Container(
                    width: badgeSize * 0.78,
                    height: badgeSize * 0.78,
                    decoration: BoxDecoration(
                      shape: BoxShape.circle,
                      border: Border.all(color: const Color(0x44FFFFFF), width: 1),
                    ),
                  ),
                  Icon(Icons.play_circle_fill_rounded, size: iconSize, color: Colors.white),
                ],
              ),
            ),
          ),
          SizedBox(height: widget.compact ? 14 : 18),
          SlideTransition(
            position: _slide,
            child: Column(
              children: [
                Text(
                  'CINEFLOW',
                  style: TextStyle(
                    fontSize: titleSize,
                    fontWeight: FontWeight.w900,
                    letterSpacing: widget.compact ? 2.4 : 3.2,
                    color: CineflowTheme.textPrimary,
                  ),
                ),
                const SizedBox(height: 5),
                Row(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    Container(width: 20, height: 1.5, color: CineflowTheme.accentCyan),
                    Padding(
                      padding: const EdgeInsets.symmetric(horizontal: 8),
                      child: Text(
                        widget.subtitle ?? 'CINEMA',
                        style: const TextStyle(
                          fontSize: 10.5,
                          fontWeight: FontWeight.w800,
                          letterSpacing: 2.6,
                          color: CineflowTheme.accentGold,
                        ),
                      ),
                    ),
                    Container(width: 20, height: 1.5, color: CineflowTheme.accentCyan),
                  ],
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}
