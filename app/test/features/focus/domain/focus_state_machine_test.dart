import 'package:consistently/features/focus/domain/focus_enums.dart';
import 'package:consistently/features/focus/domain/focus_state_machine.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  test('starts, counts wall-clock remaining, and finishes on schedule', () {
    var now = DateTime.utc(2026, 12, 22, 10, 0, 0);
    final sm = FocusSessionStateMachine(clock: () => now);

    expect(sm.phase, FocusPhase.idle);
    final started = sm.start(
      id: 's1',
      habitId: 'h1',
      focusMinutes: 25,
      localDateOverride: '2026-12-22',
    );
    expect(started.plannedSeconds, 1500);
    expect(started.status, FocusSessionStatus.running);
    expect(sm.phase, FocusPhase.running);
    expect(sm.remainingSeconds(), 1500);

    // Advance 10 minutes
    now = now.add(const Duration(minutes: 10));
    expect(sm.remainingSeconds(), 900);
    expect(sm.elapsedSeconds(), 600);
    expect(sm.phase, FocusPhase.running);

    // Record distractions
    sm.recordDistraction();
    sm.recordDistraction();
    expect(sm.session?.distractionCount, 2);

    // Advance to end
    now = now.add(const Duration(minutes: 15));
    expect(sm.remainingSeconds(), 0);
    expect(sm.phase, FocusPhase.finished);

    final completed = sm.completeIfDue();
    expect(completed.status, FocusSessionStatus.completed);
    expect(completed.actualSeconds, 1500);
    expect(completed.distractionCount, 2);
  });

  test('rejects double start and invalid custom durations', () {
    final now = DateTime.utc(2026, 12, 22, 10, 0, 0);
    final sm = FocusSessionStateMachine(clock: () => now);

    expect(FocusSessionStateMachine.validateCustomMinutes(4), isNotNull);
    expect(FocusSessionStateMachine.validateCustomMinutes(181), isNotNull);
    expect(FocusSessionStateMachine.validateCustomMinutes(5), isNull);
    expect(FocusSessionStateMachine.validateCustomMinutes(180), isNull);

    expect(
      () =>
          sm.start(id: 'bad', focusMinutes: 4, localDateOverride: '2026-12-22'),
      throwsArgumentError,
    );

    sm.start(id: 's1', focusMinutes: 25, localDateOverride: '2026-12-22');
    expect(
      () =>
          sm.start(id: 's2', focusMinutes: 25, localDateOverride: '2026-12-22'),
      throwsStateError,
    );
  });

  test(
    'resumes running session after restart and auto-completes if overdue',
    () {
      var now = DateTime.utc(2026, 12, 22, 10, 0, 0);
      final started = ActiveFocusSession(
        id: 's1',
        habitId: 'h1',
        startedAtUtc: now,
        plannedSeconds: 1500,
        status: FocusSessionStatus.running,
        distractionCount: 1,
        localDate: '2026-12-22',
      );

      // 5 minutes later -> still running
      now = now.add(const Duration(minutes: 5));
      final smActive = FocusSessionStateMachine(clock: () => now);
      final resumed = smActive.restore(started);
      expect(resumed.status, FocusSessionStatus.running);
      expect(smActive.phase, FocusPhase.running);
      expect(smActive.remainingSeconds(), 1200);

      // 30 minutes later -> overdue, auto-completed with actual == planned
      now = now.add(const Duration(minutes: 25));
      final smOverdue = FocusSessionStateMachine(clock: () => now);
      final finalized = smOverdue.restore(started);
      expect(finalized.status, FocusSessionStatus.completed);
      expect(finalized.actualSeconds, 1500);
      expect(smOverdue.phase, FocusPhase.finished);
    },
  );

  test('stopEarly records clamped elapsed seconds', () {
    var now = DateTime.utc(2026, 12, 22, 10, 0, 0);
    final sm = FocusSessionStateMachine(clock: () => now);
    sm.start(id: 's1', focusMinutes: 25, localDateOverride: '2026-12-22');

    now = now.add(const Duration(seconds: 95));
    final stopped = sm.stopEarly();
    expect(stopped.status, FocusSessionStatus.stoppedEarly);
    expect(stopped.actualSeconds, 95);
    expect(sm.phase, FocusPhase.finished);
  });

  test('preserves start localDate across midnight crossing', () {
    var now = DateTime.utc(2026, 12, 22, 23, 50, 0);
    final sm = FocusSessionStateMachine(clock: () => now);
    final started = sm.start(
      id: 'midnight',
      habitId: 'h1',
      focusMinutes: 25,
      localDateOverride: '2026-12-22',
    );

    // Cross into next day
    now = DateTime.utc(2026, 12, 23, 0, 20, 0);
    final completed = sm.completeIfDue();
    expect(started.localDate, '2026-12-22');
    expect(completed.localDate, '2026-12-22');
  });

  test('creditMinutes returns 0 under 60s and rounds at/above 60s', () {
    expect(FocusSessionStateMachine.creditMinutes(0), 0);
    expect(FocusSessionStateMachine.creditMinutes(59), 0);
    expect(FocusSessionStateMachine.creditMinutes(60), 1);
    expect(FocusSessionStateMachine.creditMinutes(89), 1);
    expect(FocusSessionStateMachine.creditMinutes(90), 2);
    expect(FocusSessionStateMachine.creditMinutes(1500), 25);
  });
}
