import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../core/database/app_database.dart';
import '../../../core/database/database_providers.dart';
import '../../../l10n/generated/app_localizations.dart';
import '../../habits/domain/habit_enums.dart';
import '../../stats/domain/local_date.dart';
import '../../today/presentation/today_controller.dart';
import '../domain/focus_enums.dart';
import '../domain/focus_state_machine.dart';
import 'focus_stats_provider.dart';

/// Focus Sessions (Pomodoro) screen opened from Today (not a bottom tab).
///
/// Always derives remaining time from `startedAt + plannedSeconds - now` so
/// backgrounding or restarting the app never drifts the timer.
class FocusScreen extends ConsumerStatefulWidget {
  const FocusScreen({
    super.key,
    this.initialHabitId,
    this.targetHabitId,
    this.initialMinutes,
    this.autoStart = false,
  });

  /// Linked timed habit id stored in `focus_sessions.habit_id`.
  final String? initialHabitId;

  /// Optional non-timed habit id to mark done when a 2-min session finishes.
  final String? targetHabitId;

  /// Optional pre-configured duration in minutes (e.g. `2` for "Start 2 min").
  final int? initialMinutes;

  /// Starts the pre-configured session immediately when no session is running.
  final bool autoStart;

  @override
  ConsumerState<FocusScreen> createState() => _FocusScreenState();
}

class _FocusScreenState extends ConsumerState<FocusScreen> {
  final TextEditingController _customController = TextEditingController(
    text: '25',
  );
  Timer? _uiTick;
  FocusSession? _active;
  FocusSession? _finished;
  String? _selectedHabitId;
  int _selectedFocusMinutes = 25;
  int _selectedBreakMinutes = 5;
  bool _useCustom = false;
  DateTime? _breakEndsAtUtc;
  String? _errorText;
  bool _loading = true;

  @override
  void initState() {
    super.initState();
    _selectedHabitId = widget.initialHabitId;
    if (widget.initialMinutes != null && widget.initialMinutes! > 0) {
      _selectedFocusMinutes = widget.initialMinutes!;
    }
    unawaited(_hydrateSession());
  }

  @override
  void dispose() {
    _uiTick?.cancel();
    _customController.dispose();
    super.dispose();
  }

  Future<void> _hydrateSession() async {
    final repo = ref.read(focusRepositoryProvider);
    final nowUtc = DateTime.now().toUtc();
    final maybeSession = await repo.finalizeOverdueRunningSession(
      nowUtc: nowUtc,
    );
    if (!mounted) return;
    setState(() {
      if (maybeSession != null &&
          maybeSession.status == FocusSessionStatus.running) {
        _active = maybeSession;
        _startUiTicker();
      } else if (maybeSession != null) {
        _finished = maybeSession;
      }
      _loading = false;
    });
    if (maybeSession == null &&
        widget.autoStart &&
        widget.initialMinutes != null &&
        widget.initialMinutes! > 0 &&
        mounted) {
      await _startSessionWithSeconds(widget.initialMinutes! * 60);
    }
  }

  void _startUiTicker() {
    _uiTick?.cancel();
    // Tick is ONLY for repainting wall-clock difference (never accumulates).
    _uiTick = Timer.periodic(const Duration(seconds: 1), (_) {
      if (!mounted) return;
      final active = _active;
      if (active != null) {
        final remaining = _remainingSeconds(active);
        if (remaining <= 0) {
          unawaited(_finishCompleted(active));
          return;
        }
      }
      final breakEnd = _breakEndsAtUtc;
      if (breakEnd != null && !DateTime.now().toUtc().isBefore(breakEnd)) {
        setState(() => _breakEndsAtUtc = null);
        return;
      }
      setState(() {});
    });
  }

  int _remainingSeconds(FocusSession session) {
    final endUtc = session.startedAt.toUtc().add(
      Duration(seconds: session.plannedSeconds),
    );
    final diff = endUtc.difference(DateTime.now().toUtc()).inSeconds;
    return diff < 0 ? 0 : diff;
  }

  int _elapsedSeconds(FocusSession session) {
    final raw = DateTime.now()
        .toUtc()
        .difference(session.startedAt.toUtc())
        .inSeconds;
    if (raw < 0) return 0;
    if (raw > session.plannedSeconds) return session.plannedSeconds;
    return raw;
  }

  Future<void> _startSession() async {
    int minutes = _selectedFocusMinutes;
    if (_useCustom) {
      final parsed = int.tryParse(_customController.text.trim());
      final error = FocusSessionStateMachine.validateCustomMinutes(parsed);
      if (error != null) {
        setState(() => _errorText = error);
        return;
      }
      minutes = parsed!;
    }

    setState(() => _errorText = null);
    await _startSessionWithSeconds(minutes * 60);
  }

  Future<void> _startSessionWithSeconds(int plannedSeconds) async {
    try {
      final today = ref.read(todayDateProvider);
      final started = await ref
          .read(focusRepositoryProvider)
          .startSession(
            habitId: _selectedHabitId,
            plannedSeconds: plannedSeconds,
            localDate: today,
          );
      if (!mounted) return;
      setState(() {
        _active = started;
        _finished = null;
        _breakEndsAtUtc = null;
      });
      _startUiTicker();
    } catch (err) {
      if (mounted) {
        setState(() => _errorText = '$err');
      }
    }
  }

  Future<void> _markTargetHabitDone(FocusSession session) async {
    final habitId = session.habitId ?? widget.targetHabitId;
    if (habitId == null) return;
    final habits = await ref.read(todayHabitsStreamProvider.future);
    final match = habits.where((Habit h) => h.id == habitId);
    if (match.isEmpty) return;
    final habit = match.first;
    final today = ref.read(todayDateProvider);
    final value = habit.type == HabitType.yesNo ? 1 : (habit.targetValue ?? 1);
    await ref
        .read(logRepositoryProvider)
        .setLog(
          habitId: habit.id,
          date: today,
          status: HabitLogStatus.done,
          value: value,
        );
    if (!mounted) return;
    setState(() {
      _finished = null;
      _breakEndsAtUtc = null;
    });
  }

  Future<void> _finishCompleted(FocusSession session) async {
    _uiTick?.cancel();
    final completed = await ref
        .read(focusRepositoryProvider)
        .finalizeSession(
          sessionId: session.id,
          status: FocusSessionStatus.completed,
          actualSeconds: session.plannedSeconds,
        );
    ref.invalidate(focusSummaryStatsProvider);
    if (!mounted) return;
    setState(() {
      _active = null;
      _finished = completed;
    });
  }

  Future<void> _stopEarly(FocusSession session) async {
    _uiTick?.cancel();
    final stopped = await ref
        .read(focusRepositoryProvider)
        .finalizeSession(
          sessionId: session.id,
          status: FocusSessionStatus.stoppedEarly,
          actualSeconds: _elapsedSeconds(session),
        );
    ref.invalidate(focusSummaryStatsProvider);
    if (!mounted) return;
    setState(() {
      _active = null;
      _finished = stopped;
    });
  }

  Future<void> _recordDistraction(FocusSession session) async {
    final updated = await ref
        .read(focusRepositoryProvider)
        .incrementDistraction(session.id);
    if (!mounted) return;
    setState(() => _active = updated);
  }

  String _formatClock(int totalSeconds) {
    final mins = (totalSeconds ~/ 60).toString().padLeft(2, '0');
    final secs = (totalSeconds % 60).toString().padLeft(2, '0');
    return '$mins:$secs';
  }

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    final habitsAsync = ref.watch(todayHabitsStreamProvider);

    return Scaffold(
      appBar: AppBar(title: Text(l10n.focusTitle)),
      body: _loading
          ? const Center(child: CircularProgressIndicator())
          : Center(
              child: ConstrainedBox(
                constraints: const BoxConstraints(maxWidth: 520),
                child: _active != null
                    ? _buildRunning(l10n, _active!)
                    : _finished != null
                    ? _buildSummary(l10n, _finished!)
                    : _buildSetup(l10n, habitsAsync),
              ),
            ),
    );
  }

  Widget _buildSetup(
    AppLocalizations l10n,
    AsyncValue<List<Habit>> habitsAsync,
  ) {
    final theme = Theme.of(context);
    final timedHabits = (habitsAsync.asData?.value ?? const <Habit>[])
        .where((Habit h) => h.type == HabitType.timed)
        .toList(growable: false);

    return ListView(
      padding: const EdgeInsets.all(20),
      children: <Widget>[
        DropdownButtonFormField<String?>(
          initialValue: timedHabits.any((Habit h) => h.id == _selectedHabitId)
              ? _selectedHabitId
              : null,
          decoration: InputDecoration(labelText: l10n.focusTitle),
          items: <DropdownMenuItem<String?>>[
            DropdownMenuItem<String?>(
              value: null,
              child: Text(l10n.focusFreeFocus),
            ),
            ...timedHabits.map(
              (Habit h) =>
                  DropdownMenuItem<String?>(value: h.id, child: Text(h.name)),
            ),
          ],
          onChanged: (String? value) =>
              setState(() => _selectedHabitId = value),
        ),
        const SizedBox(height: 16),
        Wrap(
          spacing: 8,
          runSpacing: 8,
          children: <Widget>[
            ...FocusPreset.defaults.map(
              (FocusPreset p) => ChoiceChip(
                label: Text(p.label),
                selected:
                    !_useCustom && _selectedFocusMinutes == p.focusMinutes,
                onSelected: (_) => setState(() {
                  _useCustom = false;
                  _selectedFocusMinutes = p.focusMinutes;
                  _selectedBreakMinutes = p.breakMinutes;
                  _errorText = null;
                }),
              ),
            ),
            ChoiceChip(
              label: Text(l10n.focusCustomMinutes),
              selected: _useCustom,
              onSelected: (_) => setState(() {
                _useCustom = true;
                _errorText = null;
              }),
            ),
          ],
        ),
        if (_useCustom) ...<Widget>[
          const SizedBox(height: 12),
          TextField(
            controller: _customController,
            keyboardType: TextInputType.number,
            inputFormatters: <TextInputFormatter>[
              FilteringTextInputFormatter.digitsOnly,
            ],
            decoration: InputDecoration(labelText: l10n.focusCustomMinutes),
          ),
        ],
        if (_errorText != null) ...<Widget>[
          const SizedBox(height: 8),
          Text(_errorText!, style: TextStyle(color: theme.colorScheme.error)),
        ],
        const SizedBox(height: 24),
        SizedBox(
          width: double.infinity,
          child: FilledButton.icon(
            icon: const Icon(Icons.play_arrow_rounded),
            label: Text(l10n.focusStart),
            onPressed: _startSession,
          ),
        ),
        const SizedBox(height: 12),
        Text(
          l10n.focusNoPauseHint,
          textAlign: TextAlign.center,
          style: theme.textTheme.bodySmall?.copyWith(
            color: theme.colorScheme.onSurface.withValues(alpha: 0.6),
          ),
        ),
      ],
    );
  }

  Widget _buildRunning(AppLocalizations l10n, FocusSession session) {
    final theme = Theme.of(context);
    final remaining = _remainingSeconds(session);

    return ListView(
      padding: const EdgeInsets.all(24),
      children: <Widget>[
        const SizedBox(height: 24),
        Center(
          child: Semantics(
            label: 'Remaining time ${_formatClock(remaining)}',
            child: Text(
              _formatClock(remaining),
              style: theme.textTheme.displayLarge?.copyWith(
                fontWeight: FontWeight.w700,
                fontFeatures: const <FontFeature>[FontFeature.tabularFigures()],
              ),
            ),
          ),
        ),
        const SizedBox(height: 12),
        Center(
          child: Text(
            '${l10n.focusDistractionsLabel}: ${session.distractionCount}',
            style: theme.textTheme.titleMedium,
          ),
        ),
        const SizedBox(height: 32),
        OutlinedButton.icon(
          icon: const Icon(Icons.flash_on_outlined),
          label: Text(l10n.focusDistracted),
          onPressed: () => _recordDistraction(session),
        ),
        const SizedBox(height: 12),
        TextButton(
          onPressed: () => _stopEarly(session),
          child: Text(l10n.focusStopEarly),
        ),
        const SizedBox(height: 8),
        Text(
          l10n.focusNoPauseHint,
          textAlign: TextAlign.center,
          style: theme.textTheme.bodySmall?.copyWith(
            color: theme.colorScheme.onSurface.withValues(alpha: 0.55),
          ),
        ),
      ],
    );
  }

  Widget _buildSummary(AppLocalizations l10n, FocusSession session) {
    final theme = Theme.of(context);
    final actual = session.actualSeconds ?? 0;
    final credited = FocusSessionStateMachine.creditMinutes(actual);
    final title = session.status == FocusSessionStatus.completed
        ? l10n.focusCompletedTitle
        : l10n.focusStoppedTitle;

    final breakRemaining = _breakEndsAtUtc == null
        ? 0
        : _breakEndsAtUtc!
              .difference(DateTime.now().toUtc())
              .inSeconds
              .clamp(0, 3600);

    return ListView(
      padding: const EdgeInsets.all(24),
      children: <Widget>[
        Card(
          child: Padding(
            padding: const EdgeInsets.all(20),
            child: Column(
              children: <Widget>[
                Text(title, style: theme.textTheme.headlineSmall),
                const SizedBox(height: 12),
                Text(
                  _formatClock(actual),
                  style: theme.textTheme.displaySmall?.copyWith(
                    fontWeight: FontWeight.w700,
                  ),
                ),
                const SizedBox(height: 8),
                Text(
                  '${l10n.focusDistractionsLabel}: ${session.distractionCount}',
                ),
                if (credited == 0 && session.habitId != null) ...<Widget>[
                  const SizedBox(height: 8),
                  Text(
                    l10n.focusCreditedUnderMin,
                    textAlign: TextAlign.center,
                    style: theme.textTheme.bodySmall,
                  ),
                ],
                if (_breakEndsAtUtc != null) ...<Widget>[
                  const SizedBox(height: 16),
                  Text(
                    _formatClock(breakRemaining),
                    style: theme.textTheme.headlineMedium,
                  ),
                ],
                const SizedBox(height: 20),
                if (session.habitId != null ||
                    widget.targetHabitId != null) ...<Widget>[
                  SizedBox(
                    width: double.infinity,
                    child: FilledButton.icon(
                      icon: const Icon(Icons.play_arrow_rounded),
                      label: Text(l10n.focusKeepGoingTenMin),
                      onPressed: () {
                        _uiTick?.cancel();
                        unawaited(_startSessionWithSeconds(10 * 60));
                      },
                    ),
                  ),
                  const SizedBox(height: 8),
                  SizedBox(
                    width: double.infinity,
                    child: OutlinedButton.icon(
                      icon: const Icon(Icons.check_rounded),
                      label: Text(l10n.focusMarkDone),
                      onPressed: () => unawaited(_markTargetHabitDone(session)),
                    ),
                  ),
                  const SizedBox(height: 8),
                ],
                if (_breakEndsAtUtc == null)
                  OutlinedButton(
                    onPressed: () {
                      setState(() {
                        _breakEndsAtUtc = DateTime.now().toUtc().add(
                          Duration(minutes: _selectedBreakMinutes),
                        );
                      });
                      _startUiTicker();
                    },
                    child: Text(
                      '${l10n.focusStartBreak} (${_selectedBreakMinutes}m)',
                    ),
                  ),
                const SizedBox(height: 8),
                TextButton(
                  onPressed: () {
                    _uiTick?.cancel();
                    setState(() {
                      _finished = null;
                      _breakEndsAtUtc = null;
                    });
                  },
                  child: Text(l10n.focusSkipBreak),
                ),
              ],
            ),
          ),
        ),
        const SizedBox(height: 8),
        Text(
          LocalDate.format(DateTime.now()),
          textAlign: TextAlign.center,
          style: theme.textTheme.bodySmall?.copyWith(
            color: theme.colorScheme.onSurface.withValues(alpha: 0.4),
          ),
        ),
      ],
    );
  }
}
