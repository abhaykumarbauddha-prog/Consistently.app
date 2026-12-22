import '../../stats/domain/local_date.dart';
import 'focus_enums.dart';

/// Injected clock returning current UTC time for deterministic tests.
typedef FocusClock = DateTime Function();

/// Focus session preset (break duration is UI-only and never persisted).
class FocusPreset {
  const FocusPreset({
    required this.focusMinutes,
    required this.breakMinutes,
    required this.label,
  });

  final int focusMinutes;
  final int breakMinutes;
  final String label;

  static const List<FocusPreset> defaults = <FocusPreset>[
    FocusPreset(focusMinutes: 25, breakMinutes: 5, label: '25 / 5'),
    FocusPreset(focusMinutes: 50, breakMinutes: 10, label: '50 / 10'),
  ];
}

/// High-level state of the pure-Dart focus state machine.
enum FocusPhase { idle, running, finished }

/// Immutable snapshot of a focus session held in memory or loaded from Drift.
class ActiveFocusSession {
  const ActiveFocusSession({
    required this.id,
    this.habitId,
    required this.startedAtUtc,
    required this.plannedSeconds,
    this.actualSeconds,
    required this.status,
    required this.distractionCount,
    required this.localDate,
  });

  final String id;
  final String? habitId;
  final DateTime startedAtUtc;
  final int plannedSeconds;
  final int? actualSeconds;
  final FocusSessionStatus status;
  final int distractionCount;

  /// Local calendar day (`"YYYY-MM-DD"`) when the session STARTED.
  /// Always credited to this day even if the session crosses midnight.
  final String localDate;

  DateTime get endsAtUtc =>
      startedAtUtc.toUtc().add(Duration(seconds: plannedSeconds));

  ActiveFocusSession copyWith({
    int? actualSeconds,
    FocusSessionStatus? status,
    int? distractionCount,
  }) {
    return ActiveFocusSession(
      id: id,
      habitId: habitId,
      startedAtUtc: startedAtUtc,
      plannedSeconds: plannedSeconds,
      actualSeconds: actualSeconds ?? this.actualSeconds,
      status: status ?? this.status,
      distractionCount: distractionCount ?? this.distractionCount,
      localDate: localDate,
    );
  }
}

/// Pure-Dart state machine for focus sessions.
///
/// Computes remaining time from `startedAtUtc + plannedSeconds - clock()`
/// rather than counting ticks, so backgrounding and app restarts never drift.
class FocusSessionStateMachine {
  FocusSessionStateMachine({required FocusClock clock}) : _clock = clock;

  static const int minCustomMinutes = 5;
  static const int maxCustomMinutes = 180;
  static const int minCreditSeconds = 60;

  final FocusClock _clock;
  ActiveFocusSession? _session;

  ActiveFocusSession? get session => _session;

  FocusPhase get phase {
    final s = _session;
    if (s == null) return FocusPhase.idle;
    if (s.status != FocusSessionStatus.running) return FocusPhase.finished;
    if (remainingSeconds() <= 0) return FocusPhase.finished;
    return FocusPhase.running;
  }

  /// Validates custom focus duration (`5..180` minutes).
  static String? validateCustomMinutes(int? minutes) {
    if (minutes == null ||
        minutes < minCustomMinutes ||
        minutes > maxCustomMinutes) {
      return 'Enter between $minCustomMinutes and $maxCustomMinutes minutes.';
    }
    return null;
  }

  /// Computes minutes to credit to a linked timed habit.
  /// Sessions under 60 seconds credit 0 minutes.
  static int creditMinutes(int actualSeconds) {
    if (actualSeconds < minCreditSeconds) return 0;
    return (actualSeconds / 60).round();
  }

  /// Starts a new session; rejects double-starts while another is running.
  ActiveFocusSession start({
    required String id,
    String? habitId,
    required int focusMinutes,
    String? localDateOverride,
  }) {
    if (_session != null && _session!.status == FocusSessionStatus.running) {
      throw StateError('A focus session is already running.');
    }
    final validation = validateCustomMinutes(focusMinutes);
    if (validation != null) {
      throw ArgumentError(validation);
    }

    final nowUtc = _clock().toUtc();
    final localStart = nowUtc.toLocal();
    final started = ActiveFocusSession(
      id: id,
      habitId: habitId,
      startedAtUtc: nowUtc,
      plannedSeconds: focusMinutes * 60,
      status: FocusSessionStatus.running,
      distractionCount: 0,
      localDate: localDateOverride ?? LocalDate.format(localStart),
    );
    _session = started;
    return started;
  }

  /// Restores a persisted running session (e.g. after app restart).
  ///
  /// If its end time has already passed, finalizes it as `completed` with
  /// `actualSeconds == plannedSeconds`.
  ActiveFocusSession restore(ActiveFocusSession persisted) {
    if (persisted.status == FocusSessionStatus.running &&
        !_clock().toUtc().isBefore(persisted.endsAtUtc)) {
      final completed = persisted.copyWith(
        actualSeconds: persisted.plannedSeconds,
        status: FocusSessionStatus.completed,
      );
      _session = completed;
      return completed;
    }
    _session = persisted;
    return persisted;
  }

  /// Remaining seconds computed strictly from wall clock.
  int remainingSeconds() {
    final s = _session;
    if (s == null) return 0;
    if (s.status != FocusSessionStatus.running) return 0;
    final diff = s.endsAtUtc.difference(_clock().toUtc()).inSeconds;
    return diff < 0 ? 0 : diff;
  }

  /// Elapsed seconds clamped to `[0, plannedSeconds]`.
  int elapsedSeconds() {
    final s = _session;
    if (s == null) return 0;
    if (s.actualSeconds != null) return s.actualSeconds!;
    final raw = _clock().toUtc().difference(s.startedAtUtc.toUtc()).inSeconds;
    if (raw < 0) return 0;
    if (raw > s.plannedSeconds) return s.plannedSeconds;
    return raw;
  }

  ActiveFocusSession recordDistraction() {
    final s = _session;
    if (s == null || s.status != FocusSessionStatus.running) {
      throw StateError('No running focus session.');
    }
    final updated = s.copyWith(distractionCount: s.distractionCount + 1);
    _session = updated;
    return updated;
  }

  /// Finalizes as `completed` when time is up (`actual == planned`).
  ActiveFocusSession completeIfDue() {
    final s = _session;
    if (s == null) throw StateError('No active focus session.');
    if (s.status != FocusSessionStatus.running) return s;
    final completed = s.copyWith(
      actualSeconds: s.plannedSeconds,
      status: FocusSessionStatus.completed,
    );
    _session = completed;
    return completed;
  }

  /// Ends the running session early, recording elapsed seconds.
  ActiveFocusSession stopEarly() {
    final s = _session;
    if (s == null || s.status != FocusSessionStatus.running) {
      throw StateError('No running focus session.');
    }
    final stopped = s.copyWith(
      actualSeconds: elapsedSeconds(),
      status: FocusSessionStatus.stoppedEarly,
    );
    _session = stopped;
    return stopped;
  }

  void reset() {
    _session = null;
  }
}
