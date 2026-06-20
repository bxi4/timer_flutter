import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import '../models/timer_item.dart';

class TimerCard extends StatelessWidget {
  final TimerItem item;
  final int colorIndex;
  final VoidCallback onTogglePause;
  final VoidCallback onDelete;

  const TimerCard({
    super.key,
    required this.item,
    required this.colorIndex,
    required this.onTogglePause,
    required this.onDelete,
  });

  static const List<List<Color>> _gradients = [
    [Color(0xFF7C6FFF), Color(0xFF4A3FCC)],
    [Color(0xFF00B4D8), Color(0xFF0077A8)],
    [Color(0xFFFF6B6B), Color(0xFFCC3030)],
    [Color(0xFFFF9F43), Color(0xFFCC7A20)],
    [Color(0xFFEE5A9D), Color(0xFFBB2070)],
    [Color(0xFF26D0CE), Color(0xFF1A9E9C)],
  ];

  List<Color> get _colors {
    if (item.isCompleted) return [const Color(0xFF0BA360), const Color(0xFF3CBA92)];
    if (item.isPaused) return [const Color(0xFF3A3A5C), const Color(0xFF252540)];
    if (item.isUrgent) return [const Color(0xFFFF4757), const Color(0xFFCC1A2A)];
    return _gradients[colorIndex % _gradients.length];
  }

  Color get _shadowColor {
    if (item.isCompleted) return const Color(0xFF0BA360);
    if (item.isPaused) return Colors.black;
    if (item.isUrgent) return const Color(0xFFFF4757);
    return _gradients[colorIndex % _gradients.length][0];
  }

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 7),
      child: Container(
        decoration: BoxDecoration(
          gradient: LinearGradient(
            begin: Alignment.topLeft,
            end: Alignment.bottomRight,
            colors: _colors,
          ),
          borderRadius: BorderRadius.circular(24),
          boxShadow: [
            BoxShadow(
              color: _shadowColor.withValues(alpha: 0.35),
              blurRadius: 18,
              offset: const Offset(0, 7),
            ),
          ],
        ),
        child: Padding(
          padding: const EdgeInsets.all(18),
          child: Row(
            children: [
              _buildProgressRing(),
              const SizedBox(width: 16),
              Expanded(child: _buildInfo()),
              const SizedBox(width: 12),
              _buildButtons(),
            ],
          ),
        ),
      ),
    );
  }

  Widget _buildProgressRing() {
    return SizedBox(
      width: 76,
      height: 76,
      child: Stack(
        alignment: Alignment.center,
        children: [
          SizedBox(
            width: 76,
            height: 76,
            child: CircularProgressIndicator(
              value: item.isCompleted ? 1.0 : item.progress,
              strokeWidth: 5,
              backgroundColor: Colors.white.withValues(alpha: 0.2),
              valueColor: AlwaysStoppedAnimation<Color>(
                item.isPaused
                    ? Colors.white.withValues(alpha: 0.5)
                    : Colors.white,
              ),
            ),
          ),
          if (item.isCompleted)
            const Icon(Icons.check_rounded, color: Colors.white, size: 32)
          else
            Text(
              item.formattedTime,
              style: TextStyle(
                color: Colors.white,
                fontSize: item.remainingSeconds >= 600 ? 13 : 15,
                fontWeight: FontWeight.bold,
                letterSpacing: 0.5,
              ),
            ),
        ],
      ),
    );
  }

  Widget _buildInfo() {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(
          item.name,
          style: const TextStyle(
            color: Colors.white,
            fontSize: 18,
            fontWeight: FontWeight.bold,
          ),
          maxLines: 1,
          overflow: TextOverflow.ellipsis,
        ),
        const SizedBox(height: 6),
        _buildStatusChip(),
        if (!item.isCompleted) ...[
          const SizedBox(height: 6),
          Text(
            'من ${_formatTotal(item.totalSeconds)}',
            style: TextStyle(
              color: Colors.white.withValues(alpha: 0.5),
              fontSize: 11,
            ),
          ),
        ],
      ],
    );
  }

  Widget _buildStatusChip() {
    final (label, icon) = switch (true) {
      _ when item.isCompleted => ('اكتمل ✓', null),
      _ when item.isUrgent => ('عاجل!', Icons.warning_amber_rounded),
      _ when item.isPaused => ('متوقف', Icons.pause_rounded),
      _ => ('يعمل', Icons.play_arrow_rounded),
    };

    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 3),
      decoration: BoxDecoration(
        color: Colors.white.withValues(alpha: 0.2),
        borderRadius: BorderRadius.circular(20),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          if (icon != null) ...[
            Icon(icon, color: Colors.white, size: 12),
            const SizedBox(width: 3),
          ],
          Text(
            label,
            style: const TextStyle(
              color: Colors.white,
              fontSize: 11,
              fontWeight: FontWeight.w600,
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildButtons() {
    return Column(
      mainAxisSize: MainAxisSize.min,
      children: [
        if (!item.isCompleted) ...[
          _IconBtn(
            icon: item.isPaused ? Icons.play_arrow_rounded : Icons.pause_rounded,
            onTap: onTogglePause,
            color: Colors.white.withValues(alpha: 0.2),
          ),
          const SizedBox(height: 8),
        ],
        _IconBtn(
          icon: Icons.delete_outline_rounded,
          onTap: onDelete,
          color: item.isCompleted
              ? Colors.white.withValues(alpha: 0.3)
              : Colors.red.withValues(alpha: 0.3),
        ),
      ],
    );
  }

  String _formatTotal(int seconds) {
    final m = seconds ~/ 60;
    return m >= 60 ? '${m ~/ 60} ساعة' : '$m دقيقة';
  }
}

class _IconBtn extends StatelessWidget {
  final IconData icon;
  final VoidCallback onTap;
  final Color color;

  const _IconBtn({
    required this.icon,
    required this.onTap,
    required this.color,
  });

  @override
  Widget build(BuildContext context) {
    return GestureDetector(
      onTap: () {
        HapticFeedback.lightImpact();
        onTap();
      },
      child: Container(
        width: 42,
        height: 42,
        decoration: BoxDecoration(color: color, shape: BoxShape.circle),
        child: Icon(icon, color: Colors.white, size: 22),
      ),
    );
  }
}
