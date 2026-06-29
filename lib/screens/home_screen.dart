import 'dart:async';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import '../models/timer_item.dart';
import '../services/notification_service.dart';
import '../services/sound_service.dart';
import '../services/storage_service.dart';
import '../widgets/timer_card.dart';
import '../widgets/add_timer_dialog.dart';
import '../widgets/completion_dialog.dart';

class HomeScreen extends StatefulWidget {
  const HomeScreen({super.key});

  @override
  State<HomeScreen> createState() => _HomeScreenState();
}

class _HomeScreenState extends State<HomeScreen> with WidgetsBindingObserver {
  final List<TimerItem> _timers = [];
  Timer? _ticker;
  bool _isShowingCompletion = false;
  final List<String> _completionQueue = [];
  int _tickCount = 0;
  bool _isLoading = true;
  bool _hasLoaded = false;
  DateTime? _backgroundedAt;

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addObserver(this);
    _initApp();
  }

  Future<void> _initApp() async {
    final result = await StorageService.loadTimers();
    if (!mounted) return;

    setState(() {
      _timers.addAll(result.items);
      _isLoading = false;
    });

    if (result.justCompleted.isNotEmpty) {
      _completionQueue.addAll(result.justCompleted);
      SoundService.playBeep();
      WidgetsBinding.instance.addPostFrameCallback((_) => _showNextCompletion());
    }

    _hasLoaded = true;
    _ticker = Timer.periodic(const Duration(seconds: 1), _tick);
  }

  @override
  void didChangeAppLifecycleState(AppLifecycleState state) {
    if (!_hasLoaded) return;
    if (state == AppLifecycleState.paused) {
      _onBackground();
    } else if (state == AppLifecycleState.resumed) {
      _onForeground();
    }
  }

  Future<void> _onBackground() async {
    _backgroundedAt = DateTime.now();
    await StorageService.saveTimers(_timers);
    for (final t in _timers) {
      if (t.isRunning) {
        await NotificationService.scheduleComplete(
            t.id, t.name, t.remainingSeconds);
      }
    }
  }

  Future<void> _onForeground() async {
    _ticker?.cancel();
    await NotificationService.cancelAll();

    if (_backgroundedAt != null) {
      final elapsed = DateTime.now().difference(_backgroundedAt!).inSeconds;
      _backgroundedAt = null;

      if (elapsed > 0) {
        final newlyCompleted = <String>[];
        setState(() {
          for (final t in _timers) {
            if (t.isRunning) {
              t.remainingSeconds -= elapsed;
              if (t.remainingSeconds <= 0) {
                t.remainingSeconds = 0;
                t.isCompleted = true;
                newlyCompleted.add(t.name);
              }
            }
          }
        });
        if (newlyCompleted.isNotEmpty) {
          _completionQueue.addAll(newlyCompleted);
          SoundService.playBeep();
          _showNextCompletion();
        }
        _save();
      }
    }

    if (!mounted) return;
    _ticker = Timer.periodic(const Duration(seconds: 1), _tick);
  }

  void _tick(Timer _) {
    if (!mounted) return;
    bool anyCompleted = false;

    setState(() {
      for (final t in _timers) {
        if (t.isRunning) {
          t.remainingSeconds--;
          if (t.remainingSeconds == 0) {
            t.isCompleted = true;
            _completionQueue.add(t.name);
            anyCompleted = true;
            NotificationService.cancel(t.id); // already completed in-app
          }
        }
      }
    });

    _tickCount++;
    if (anyCompleted) {
      HapticFeedback.heavyImpact();
      SoundService.playBeep();
      _save();
    } else if (_tickCount % 60 == 0) {
      _save();
    }

    _showNextCompletion();
  }

  void _showNextCompletion() {
    if (_completionQueue.isEmpty || _isShowingCompletion || !mounted) return;
    _isShowingCompletion = true;
    final name = _completionQueue.removeAt(0);

    showDialog<void>(
      context: context,
      barrierDismissible: false,
      builder: (_) => CompletionDialog(
        timerName: name,
        onDismiss: () {
          Navigator.pop(context);
          _isShowingCompletion = false;
          Future.delayed(
            const Duration(milliseconds: 300),
            _showNextCompletion,
          );
        },
      ),
    );
  }

  void _save() => StorageService.saveTimers(_timers);

  void _addTimer(String name, int minutes) {
    final id = DateTime.now().millisecondsSinceEpoch.toString();
    final seconds = minutes * 60;
    setState(() {
      _timers.add(TimerItem(id: id, name: name, totalSeconds: seconds));
    });
    _save();
    // No notification scheduled yet — only when going to background
  }

  void _togglePause(String id) {
    late final TimerItem t;
    setState(() {
      t = _timers.firstWhere((t) => t.id == id);
      t.isPaused = !t.isPaused;
    });
    if (t.isPaused) {
      NotificationService.cancel(id);
    }
    // Reschedule happens in _onBackground when app leaves foreground
    _save();
  }

  void _deleteTimer(String id) {
    NotificationService.cancel(id);
    setState(() => _timers.removeWhere((t) => t.id == id));
    _save();
  }

  void _openAddDialog() {
    showDialog<void>(
      context: context,
      builder: (_) => AddTimerDialog(onAdd: _addTimer),
    );
  }

  @override
  void dispose() {
    WidgetsBinding.instance.removeObserver(this);
    _ticker?.cancel();
    super.dispose();
  }

  int get _activeCount => _timers.where((t) => t.isRunning).length;
  int get _completedCount => _timers.where((t) => t.isCompleted).length;

  @override
  Widget build(BuildContext context) {
    if (_isLoading) return _buildLoading();

    return Scaffold(
      backgroundColor: const Color(0xFF0A0A18),
      body: CustomScrollView(
        slivers: [
          _buildAppBar(),
          if (_timers.isNotEmpty) _buildStatsBar(),
          if (_timers.isEmpty)
            SliverFillRemaining(child: _buildEmpty())
          else
            _buildList(),
        ],
      ),
      floatingActionButton: _buildFAB(),
      floatingActionButtonLocation: FloatingActionButtonLocation.centerFloat,
    );
  }

  Widget _buildLoading() {
    return const Scaffold(
      backgroundColor: Color(0xFF0A0A18),
      body: Center(
        child: CircularProgressIndicator(
          color: Color(0xFF7C6FFF),
          strokeWidth: 3,
        ),
      ),
    );
  }

  Widget _buildAppBar() {
    return SliverAppBar(
      expandedHeight: 110,
      backgroundColor: Colors.transparent,
      elevation: 0,
      pinned: false,
      flexibleSpace: FlexibleSpaceBar(
        background: Container(
          decoration: const BoxDecoration(
            gradient: LinearGradient(
              begin: Alignment.topCenter,
              end: Alignment.bottomCenter,
              colors: [Color(0xFF16162A), Color(0xFF0A0A18)],
            ),
          ),
          padding: const EdgeInsets.only(top: 56, right: 20, left: 20),
          child: Row(
            children: [
              Container(
                padding: const EdgeInsets.all(8),
                decoration: BoxDecoration(
                  color: const Color(0xFF7C6FFF).withValues(alpha: 0.2),
                  borderRadius: BorderRadius.circular(12),
                ),
                child: const Icon(
                  Icons.timer_rounded,
                  color: Color(0xFF7C6FFF),
                  size: 26,
                ),
              ),
              const SizedBox(width: 12),
              const Text(
                'المؤقتات',
                style: TextStyle(
                  color: Colors.white,
                  fontSize: 26,
                  fontWeight: FontWeight.bold,
                  letterSpacing: 0.3,
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }

  Widget _buildStatsBar() {
    return SliverToBoxAdapter(
      child: Padding(
        padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 4),
        child: Row(
          children: [
            _StatChip(
              label: '$_activeCount يعمل',
              color: const Color(0xFF7C6FFF),
              icon: Icons.play_circle_outline_rounded,
            ),
            const SizedBox(width: 10),
            _StatChip(
              label: '$_completedCount اكتمل',
              color: const Color(0xFF0BA360),
              icon: Icons.check_circle_outline_rounded,
            ),
            const SizedBox(width: 10),
            _StatChip(
              label: '${_timers.length} المجموع',
              color: const Color(0xFF00B4D8),
              icon: Icons.list_alt_rounded,
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildList() {
    return SliverPadding(
      padding: const EdgeInsets.only(bottom: 100),
      sliver: SliverList(
        delegate: SliverChildBuilderDelegate(
          (ctx, index) {
            final t = _timers[index];
            return TimerCard(
              key: ValueKey(t.id),
              item: t,
              colorIndex: index,
              onTogglePause: () => _togglePause(t.id),
              onDelete: () => _deleteTimer(t.id),
            );
          },
          childCount: _timers.length,
        ),
      ),
    );
  }

  Widget _buildEmpty() {
    return Center(
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          Container(
            width: 120,
            height: 120,
            decoration: BoxDecoration(
              color: const Color(0xFF7C6FFF).withValues(alpha: 0.1),
              shape: BoxShape.circle,
            ),
            child: Icon(
              Icons.timer_outlined,
              size: 60,
              color: const Color(0xFF7C6FFF).withValues(alpha: 0.6),
            ),
          ),
          const SizedBox(height: 24),
          Text(
            'لا يوجد مؤقتات',
            style: TextStyle(
              color: Colors.white.withValues(alpha: 0.6),
              fontSize: 20,
              fontWeight: FontWeight.w600,
            ),
          ),
          const SizedBox(height: 8),
          Text(
            'اضغط + لإضافة مؤقت جديد',
            style: TextStyle(
              color: Colors.white.withValues(alpha: 0.3),
              fontSize: 14,
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildFAB() {
    return Container(
      height: 56,
      decoration: BoxDecoration(
        gradient: const LinearGradient(
          colors: [Color(0xFF7C6FFF), Color(0xFF5A4FD4)],
        ),
        borderRadius: BorderRadius.circular(28),
        boxShadow: [
          BoxShadow(
            color: const Color(0xFF7C6FFF).withValues(alpha: 0.45),
            blurRadius: 20,
            offset: const Offset(0, 8),
          ),
        ],
      ),
      child: Material(
        color: Colors.transparent,
        child: InkWell(
          borderRadius: BorderRadius.circular(28),
          onTap: () {
                HapticFeedback.lightImpact();
                _openAddDialog();
              },
          child: const Padding(
            padding: EdgeInsets.symmetric(horizontal: 28),
            child: Row(
              mainAxisSize: MainAxisSize.min,
              children: [
                Icon(Icons.add_rounded, color: Colors.white, size: 26),
                SizedBox(width: 8),
                Text(
                  'إضافة مؤقت',
                  style: TextStyle(
                    color: Colors.white,
                    fontSize: 16,
                    fontWeight: FontWeight.bold,
                    letterSpacing: 0.3,
                  ),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}

class _StatChip extends StatelessWidget {
  final String label;
  final Color color;
  final IconData icon;

  const _StatChip({
    required this.label,
    required this.color,
    required this.icon,
  });

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 6),
      decoration: BoxDecoration(
        color: color.withValues(alpha: 0.12),
        borderRadius: BorderRadius.circular(20),
        border: Border.all(color: color.withValues(alpha: 0.2)),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          Icon(icon, color: color, size: 14),
          const SizedBox(width: 5),
          Text(
            label,
            style: TextStyle(
              color: color,
              fontSize: 12,
              fontWeight: FontWeight.w600,
            ),
          ),
        ],
      ),
    );
  }
}
