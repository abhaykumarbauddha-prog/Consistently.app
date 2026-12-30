import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../../core/database/database_providers.dart';
import '../../../core/theme/app_colors.dart';
import '../../../core/utils/habit_ui_helpers.dart';
import '../../../l10n/generated/app_localizations.dart';
import '../../checkin/presentation/widgets/daily_top3_card.dart';
import '../../checkin/presentation/widgets/evening_checkin_prompt_card.dart';
import '../../exam/presentation/widgets/exam_mode_banner.dart';
import '../../goals/presentation/widgets/nearest_goal_card.dart';
import '../../habits/domain/habit_enums.dart';
import '../../mood/presentation/widgets/mood_today_chip.dart';
import '../../habits/presentation/habit_form_modal.dart';
import '../../settings/data/settings_repository.dart';
import '../../settings/presentation/workspace_modules_provider.dart';
import '../../stats/domain/streak_engine.dart';
import '../../stats/presentation/weekly_autopsy_provider.dart';
import '../../stats/presentation/weekly_reset_sheet.dart';
import '../../stats/presentation/widgets/lock_in_21_grid.dart';
import '../../updater/presentation/update_controller.dart';
import '../../updater/presentation/update_sheet.dart';
import '../domain/hard_day_policy.dart';
import '../domain/today_models.dart';
import 'skip_friction_sheet.dart';
import 'today_controller.dart';

class TodayScreen extends ConsumerWidget {
  const TodayScreen({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final asyncState = ref.watch(todayStateProvider);
    final modules = ref.watch(workspaceModulesProvider);
    final showWeeklyReset =
        ref.watch(showWeeklyResetCardProvider).asData?.value ?? false;
    final updateState = ref.watch(updateStateProvider);
    final l10n = AppLocalizations.of(context);

    return Scaffold(
      appBar: AppBar(
        title: const Text('Today'),
        actions: <Widget>[
          if (modules.showExamMode)
            IconButton(
              tooltip: 'Exam mode',
              icon: const Icon(Icons.school_outlined),
              onPressed: () => context.push('/exam-mode'),
            ),
          if (modules.showEveningCheckin)
            IconButton(
              tooltip: 'Evening check-in',
              icon: const Icon(Icons.nights_stay_outlined),
              onPressed: () => context.push('/checkin'),
            ),
          if (modules.showGoalsCard)
            IconButton(
              tooltip: 'Goals',
              icon: const Icon(Icons.flag_outlined),
              onPressed: () => context.push('/goals'),
            ),
          IconButton(
            tooltip: 'Focus session',
            icon: const Icon(Icons.timer_outlined),
            onPressed: () => context.push('/focus'),
          ),
        ],
      ),
      floatingActionButton: FloatingActionButton(
        tooltip: 'Add habit',
        onPressed: () => showHabitFormModal(context),
        child: const Icon(Icons.add_rounded),
      ),
      body: asyncState.when(
        loading: () => const Center(child: CircularProgressIndicator()),
        error: (Object err, StackTrace _) =>
            Center(child: Text('Could not load today: $err')),
        data: (TodayViewState state) {
          return Center(
            child: ConstrainedBox(
              constraints: const BoxConstraints(maxWidth: 720),
              child: ListView(
                padding: const EdgeInsets.all(16),
                children: <Widget>[
                  if (updateState.availableManifest != null) ...<Widget>[
                    Card(
                      child: ListTile(
                        leading: const Icon(Icons.system_update_rounded),
                        title: Text(
                          l10n.updateAvailableTitle(
                            updateState.availableManifest!.latestVersion,
                          ),
                        ),
                        subtitle: Text(l10n.updateAvailableCardSub),
                        trailing: const Icon(Icons.chevron_right_rounded),
                        onTap: () => showUpdateSheet(
                          context,
                          updateState.availableManifest!,
                        ),
                      ),
                    ),
                    const SizedBox(height: 12),
                  ],
                  _TodayHeaderCard(state: state),
                  if (state.hasAnyHabits && state.momentum != null) ...<Widget>[
                    const SizedBox(height: 12),
                    LockIn21GridCard(momentum: state.momentum!),
                  ],
                  if (showWeeklyReset) ...<Widget>[
                    const SizedBox(height: 12),
                    Card(
                      child: ListTile(
                        leading: const Icon(Icons.auto_graph_rounded),
                        title: Text(l10n.weeklyResetReadyTitle),
                        subtitle: Text(l10n.weeklyResetReadySub),
                        trailing: IconButton(
                          tooltip: l10n.weeklyResetDismiss,
                          icon: const Icon(Icons.close_rounded, size: 18),
                          onPressed: () async {
                            await ref
                                .read(settingsRepositoryProvider)
                                .setValue(
                                  SettingKeys.weeklyResetDismissedWeek,
                                  state.todayDate,
                                );
                            ref.invalidate(showWeeklyResetCardProvider);
                          },
                        ),
                        onTap: () => showWeeklyResetSheet(context),
                      ),
                    ),
                  ],
                  if (modules.showExamMode) const ExamModeBanner(),
                  if (modules.showGoalsCard) const NearestGoalCard(),
                  if (state.missedYesterdayItems.isNotEmpty) ...<Widget>[
                    const SizedBox(height: 12),
                    _NeverMissTwiceRescueCard(state: state),
                  ] else if (state.showBounceBack) ...<Widget>[
                    const SizedBox(height: 12),
                    const _BounceBackBanner(),
                  ],
                  const SizedBox(height: 16),
                  if (!state.hasAnyHabits)
                    const _StarterEmptyState()
                  else if (state.items.isEmpty)
                    const _AllDoneRestState()
                  else
                    ..._buildHabitListSections(context, ref, state),
                  if (modules.showTop3Card) const DailyTop3Card(),
                  if (modules.showEveningCheckin)
                    const EveningCheckinPromptCard(),
                  if (modules.showMoodChip) const MoodTodayChip(),
                  if (modules.showUnlockModulesPrompt) ...<Widget>[
                    const SizedBox(height: 12),
                    Card(
                      child: ListTile(
                        leading: const Icon(Icons.dashboard_customize_outlined),
                        title: Text(l10n.minimalUnlockTitle),
                        subtitle: Text(l10n.minimalUnlockSubtitle),
                        trailing: const Icon(Icons.chevron_right_rounded),
                        onTap: () => context.push('/settings'),
                      ),
                    ),
                  ],
                ],
              ),
            ),
          );
        },
      ),
    );
  }

  List<Widget> _buildHabitListSections(
    BuildContext context,
    WidgetRef ref,
    TodayViewState state,
  ) {
    final l10n = AppLocalizations.of(context);
    final activeItems = state.items
        .where((TodayHabitItem i) => !i.isPausedToday)
        .toList(growable: false);
    final pausedItems = state.items
        .where((TodayHabitItem i) => i.isPausedToday)
        .toList(growable: false);

    final bucketOrder = <TimeOfDayBucket>[
      TimeOfDayBucket.morning,
      TimeOfDayBucket.afternoon,
      TimeOfDayBucket.evening,
      TimeOfDayBucket.anytime,
    ];
    final grouped = <TimeOfDayBucket, List<TodayHabitItem>>{
      for (final b in bucketOrder)
        b: activeItems
            .where((TodayHabitItem i) => i.habit.timeOfDay == b)
            .toList(growable: false),
    };
    final nonEmptyBuckets = bucketOrder
        .where((TimeOfDayBucket b) => grouped[b]!.isNotEmpty)
        .toList(growable: false);
    final showBucketHeaders =
        nonEmptyBuckets.length > 1 ||
        (nonEmptyBuckets.length == 1 &&
            nonEmptyBuckets.single != TimeOfDayBucket.anytime);

    Widget buildReorderList(List<TodayHabitItem> bucketItems) {
      return ReorderableListView.builder(
        shrinkWrap: true,
        physics: const NeverScrollableScrollPhysics(),
        buildDefaultDragHandles: false,
        itemCount: bucketItems.length,
        onReorderItem: (int oldIndex, int newIndex) => ref
            .read(todayActionsProvider)
            .reorder(bucketItems, oldIndex, newIndex),
        itemBuilder: (BuildContext context, int index) {
          final item = bucketItems[index];
          return Padding(
            key: ValueKey<String>(item.habit.id),
            padding: const EdgeInsets.only(bottom: 10),
            child: _HabitCard(
              item: item,
              reorderIndex: bucketItems.length > 1 ? index : null,
            ),
          );
        },
      );
    }

    String bucketLabel(TimeOfDayBucket b) => switch (b) {
      TimeOfDayBucket.morning => l10n.bucketMorning,
      TimeOfDayBucket.afternoon => l10n.bucketAfternoon,
      TimeOfDayBucket.evening => l10n.bucketEvening,
      TimeOfDayBucket.anytime => l10n.bucketAnytime,
    };

    return <Widget>[
      if (activeItems.isNotEmpty)
        if (!showBucketHeaders)
          buildReorderList(activeItems)
        else
          ...nonEmptyBuckets.map((TimeOfDayBucket b) {
            final bucketItems = grouped[b]!;
            return Padding(
              padding: const EdgeInsets.only(bottom: 8),
              child: Card(
                child: ExpansionTile(
                  initiallyExpanded: true,
                  shape: const Border(),
                  collapsedShape: const Border(),
                  title: Text(
                    '${bucketLabel(b)} (${bucketItems.length})',
                    style: Theme.of(context).textTheme.titleSmall?.copyWith(
                      fontWeight: FontWeight.w600,
                    ),
                  ),
                  children: <Widget>[
                    Padding(
                      padding: const EdgeInsets.fromLTRB(12, 0, 12, 4),
                      child: buildReorderList(bucketItems),
                    ),
                  ],
                ),
              ),
            );
          }),
      if (pausedItems.isNotEmpty)
        Card(
          child: ExpansionTile(
            initiallyExpanded: false,
            title: Text(l10n.examModePausedSection(pausedItems.length)),
            children: pausedItems
                .map(
                  (TodayHabitItem item) => Padding(
                    padding: const EdgeInsets.fromLTRB(12, 0, 12, 8),
                    child: _HabitCard(item: item),
                  ),
                )
                .toList(),
          ),
        ),
    ];
  }
}

class _TodayHeaderCard extends ConsumerWidget {
  const _TodayHeaderCard({required this.state});

  final TodayViewState state;

  Future<void> _onToggleHardDay(
    BuildContext context,
    WidgetRef ref,
    bool enable,
  ) async {
    final actions = ref.read(todayActionsProvider);
    final l10n = AppLocalizations.of(context);
    if (enable && !(await actions.hasSeenHardDayIntro()) && context.mounted) {
      await showModalBottomSheet<void>(
        context: context,
        builder: (BuildContext ctx) => Padding(
          padding: const EdgeInsets.all(24),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.start,
            children: <Widget>[
              Text(
                l10n.hardDayIntroTitle,
                style: Theme.of(ctx).textTheme.titleLarge,
              ),
              const SizedBox(height: 12),
              Text(l10n.hardDayIntroBody),
              const SizedBox(height: 20),
              Align(
                alignment: Alignment.centerRight,
                child: FilledButton(
                  onPressed: () => Navigator.of(ctx).pop(),
                  child: Text(l10n.hardDayIntroGotIt),
                ),
              ),
            ],
          ),
        ),
      );
      await actions.markHardDayIntroSeen();
    }
    await actions.toggleHardDay(enable);
  }

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final theme = Theme.of(context);
    final colors = theme.colorScheme;
    final l10n = AppLocalizations.of(context);
    final fraction = state.items.isEmpty
        ? 0.0
        : state.completedCount / state.items.length;

    return Card(
      child: Padding(
        padding: const EdgeInsets.all(18),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: <Widget>[
            Row(
              children: <Widget>[
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: <Widget>[
                      Text(
                        '${state.completionPercent}%',
                        style: theme.textTheme.headlineLarge?.copyWith(
                          fontWeight: FontWeight.w700,
                        ),
                      ),
                      Text(
                        state.items.isEmpty
                            ? state.todayDate
                            : '${state.completedCount}/${state.items.length} done · ${state.todayDate}',
                        style: theme.textTheme.bodySmall?.copyWith(
                          color: colors.onSurface.withValues(alpha: 0.65),
                        ),
                      ),
                      if (state.momentum != null) ...<Widget>[
                        const SizedBox(height: 6),
                        Text(
                          l10n.momentum21Label(state.momentum!.percent),
                          style: theme.textTheme.labelMedium?.copyWith(
                            color: colors.primary,
                            fontWeight: FontWeight.w600,
                          ),
                        ),
                      ],
                    ],
                  ),
                ),
                Container(
                  padding: const EdgeInsets.symmetric(
                    horizontal: 12,
                    vertical: 6,
                  ),
                  decoration: BoxDecoration(
                    color: AppColors.accentSoft,
                    borderRadius: BorderRadius.circular(999),
                    border: Border.all(color: AppColors.accentBorder),
                  ),
                  child: Row(
                    mainAxisSize: MainAxisSize.min,
                    children: <Widget>[
                      Icon(
                        Icons.local_fire_department_rounded,
                        size: 16,
                        color: colors.primary,
                      ),
                      const SizedBox(width: 4),
                      Text(
                        '${state.bestActiveStreak}d streak',
                        style: theme.textTheme.labelMedium?.copyWith(
                          color: colors.primary,
                          fontWeight: FontWeight.w600,
                        ),
                      ),
                    ],
                  ),
                ),
              ],
            ),
            const SizedBox(height: 14),
            ClipRRect(
              borderRadius: BorderRadius.circular(999),
              child: LinearProgressIndicator(
                value: fraction,
                minHeight: 7,
                backgroundColor: colors.outlineVariant,
              ),
            ),
            const SizedBox(height: 12),
            Row(
              children: <Widget>[
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: <Widget>[
                      Text(
                        l10n.hardDayToggleLabel,
                        style: theme.textTheme.labelLarge,
                      ),
                      Text(
                        state.canEnableHardDay
                            ? l10n.hardDayUsage(
                                state.hardDaysUsedThisMonth,
                                HardDayPolicy.maxHardDaysPerMonth,
                              )
                            : l10n.hardDayLimitReached(
                                state.hardDaysUsedThisMonth,
                                HardDayPolicy.maxHardDaysPerMonth,
                              ),
                        style: theme.textTheme.bodySmall?.copyWith(
                          color: colors.onSurface.withValues(alpha: 0.65),
                        ),
                      ),
                    ],
                  ),
                ),
                Semantics(
                  label: l10n.hardDayToggleLabel,
                  child: Switch(
                    value: state.isHardDay,
                    onChanged: state.canEnableHardDay
                        ? (bool v) => _onToggleHardDay(context, ref, v)
                        : null,
                  ),
                ),
              ],
            ),
            if (state.isHardDay) ...<Widget>[
              const SizedBox(height: 6),
              Text(
                l10n.hardDayActiveBanner,
                style: theme.textTheme.bodySmall?.copyWith(
                  color: colors.primary,
                ),
              ),
            ],
          ],
        ),
      ),
    );
  }
}

class _NeverMissTwiceRescueCard extends ConsumerWidget {
  const _NeverMissTwiceRescueCard({required this.state});

  final TodayViewState state;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final theme = Theme.of(context);
    final l10n = AppLocalizations.of(context);
    final actions = ref.read(todayActionsProvider);
    final missed = state.missedYesterdayItems;
    final disableAnimations = MediaQuery.disableAnimationsOf(context);

    final content = Card(
      color: const Color(0x1FFBBF24),
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(AppColors.radiusCard),
        side: const BorderSide(color: Color(0x66FBBF24)),
      ),
      child: Padding(
        padding: const EdgeInsets.all(14),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: <Widget>[
            Row(
              children: <Widget>[
                const Icon(Icons.replay_rounded, color: Color(0xFFFBBF24)),
                const SizedBox(width: 10),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: <Widget>[
                      Text(
                        l10n.rescueBannerTitle,
                        style: theme.textTheme.titleSmall?.copyWith(
                          fontWeight: FontWeight.w600,
                        ),
                      ),
                      Text(
                        'Bounce back — never miss twice',
                        style: theme.textTheme.bodySmall?.copyWith(
                          color: theme.colorScheme.onSurface.withValues(
                            alpha: 0.75,
                          ),
                        ),
                      ),
                    ],
                  ),
                ),
              ],
            ),
            const SizedBox(height: 12),
            if (state.hasTwoConsecutiveMisses) ...<Widget>[
              Text(
                (state.identityStatement?.trim().isNotEmpty ?? false)
                    ? state.identityStatement!.trim()
                    : l10n.identityFallbackQuote,
                style: theme.textTheme.bodyMedium?.copyWith(
                  fontStyle: FontStyle.italic,
                  color: theme.colorScheme.onSurface.withValues(alpha: 0.85),
                ),
              ),
              const SizedBox(height: 10),
            ],
            ...missed.map(
              (TodayHabitItem item) => Padding(
                padding: const EdgeInsets.only(bottom: 8),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: <Widget>[
                    Text(item.habit.name, style: theme.textTheme.labelLarge),
                    const SizedBox(height: 6),
                    Wrap(
                      spacing: 8,
                      runSpacing: 6,
                      children: <Widget>[
                        FilledButton(
                          onPressed: () =>
                              actions.completeFullHabit(item, context: context),
                          child: Text(l10n.rescueDoFullHabit),
                        ),
                        OutlinedButton(
                          onPressed: state.canEnableHardDay
                              ? () async {
                                  final ok = await actions.completeHardDayWin(
                                    item,
                                    context: context,
                                  );
                                  if (!ok && context.mounted) {
                                    ScaffoldMessenger.of(context).showSnackBar(
                                      SnackBar(
                                        content: Text(
                                          l10n.hardDayLimitReached(
                                            state.hardDaysUsedThisMonth,
                                            HardDayPolicy.maxHardDaysPerMonth,
                                          ),
                                        ),
                                      ),
                                    );
                                  }
                                }
                              : null,
                          child: Text(l10n.rescueHardDayWin),
                        ),
                      ],
                    ),
                  ],
                ),
              ),
            ),
            if (!state.canEnableHardDay)
              Text(
                l10n.hardDayLimitReached(
                  state.hardDaysUsedThisMonth,
                  HardDayPolicy.maxHardDaysPerMonth,
                ),
                style: theme.textTheme.bodySmall?.copyWith(
                  color: theme.colorScheme.onSurface.withValues(alpha: 0.7),
                ),
              ),
          ],
        ),
      ),
    );

    if (disableAnimations) return content;
    return AnimatedSize(
      duration: const Duration(milliseconds: 180),
      curve: Curves.easeOut,
      child: content,
    );
  }
}

class _BounceBackBanner extends StatelessWidget {
  const _BounceBackBanner();

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    return Card(
      color: const Color(0x1FFBBF24),
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(AppColors.radiusCard),
        side: const BorderSide(color: Color(0x66FBBF24)),
      ),
      child: Padding(
        padding: const EdgeInsets.all(14),
        child: Row(
          children: <Widget>[
            const Icon(Icons.replay_rounded, color: Color(0xFFFBBF24)),
            const SizedBox(width: 12),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: <Widget>[
                  Text(
                    'Bounce back — never miss twice',
                    style: theme.textTheme.titleSmall?.copyWith(
                      fontWeight: FontWeight.w600,
                    ),
                  ),
                  Text(
                    'You missed your last scheduled day. One check-in today keeps the momentum.',
                    style: theme.textTheme.bodySmall?.copyWith(
                      color: theme.colorScheme.onSurface.withValues(alpha: 0.7),
                    ),
                  ),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _StarterEmptyState extends ConsumerWidget {
  const _StarterEmptyState();

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final theme = Theme.of(context);
    final actions = ref.read(todayActionsProvider);

    return Card(
      child: Padding(
        padding: const EdgeInsets.all(20),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: <Widget>[
            Text('Start with one habit', style: theme.textTheme.titleLarge),
            const SizedBox(height: 6),
            Text(
              'Tap any starter habit below to add it to Today.',
              style: theme.textTheme.bodyMedium?.copyWith(
                color: theme.colorScheme.onSurface.withValues(alpha: 0.65),
              ),
            ),
            const SizedBox(height: 16),
            ...StarterHabitSpec.defaults.map((StarterHabitSpec spec) {
              final accent = habitColorFromHex(spec.color);
              return Padding(
                padding: const EdgeInsets.only(bottom: 10),
                child: InkWell(
                  borderRadius: BorderRadius.circular(AppColors.radiusControl),
                  onTap: () => actions.createStarterHabit(spec),
                  child: Container(
                    padding: const EdgeInsets.all(14),
                    decoration: BoxDecoration(
                      borderRadius: BorderRadius.circular(
                        AppColors.radiusControl,
                      ),
                      border: Border.all(
                        color: theme.colorScheme.outlineVariant,
                      ),
                    ),
                    child: Row(
                      children: <Widget>[
                        CircleAvatar(
                          backgroundColor: accent.withValues(alpha: 0.16),
                          child: Icon(
                            habitIconFromKey(spec.icon),
                            color: accent,
                          ),
                        ),
                        const SizedBox(width: 12),
                        Expanded(
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: <Widget>[
                              Text(
                                spec.name,
                                style: theme.textTheme.titleSmall,
                              ),
                              Text(
                                spec.subtitle,
                                style: theme.textTheme.bodySmall?.copyWith(
                                  color: theme.colorScheme.onSurface.withValues(
                                    alpha: 0.6,
                                  ),
                                ),
                              ),
                            ],
                          ),
                        ),
                        const Icon(Icons.add_circle_outline_rounded),
                      ],
                    ),
                  ),
                ),
              );
            }),
          ],
        ),
      ),
    );
  }
}

class _AllDoneRestState extends StatelessWidget {
  const _AllDoneRestState();

  @override
  Widget build(BuildContext context) {
    return const Card(
      child: Padding(
        padding: EdgeInsets.all(24),
        child: Center(child: Text('No habits scheduled for today.')),
      ),
    );
  }
}

class _HabitCard extends ConsumerWidget {
  const _HabitCard({required this.item, this.reorderIndex});

  final TodayHabitItem item;
  final int? reorderIndex;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final theme = Theme.of(context);
    final colors = theme.colorScheme;
    final accent = habitColorFromHex(item.habit.color);
    final actions = ref.read(todayActionsProvider);

    final l10n = AppLocalizations.of(context);
    final baseStatus = item.isSkipped
        ? 'Skipped today'
        : item.isFrozen
        ? 'Frozen today'
        : item.isTinyDone
        ? '${l10n.hardDayDoneLabel} · ${item.stats.currentStreak}d streak'
        : '${item.stats.currentStreak}d streak';
    final statusLabel =
        item.isHardDay &&
            item.habit.type != HabitType.yesNo &&
            item.effectiveTarget != null
        ? '$baseStatus · ${l10n.hardDayReducedTarget(item.effectiveTarget!)}'
        : baseStatus;

    return Card(
      child: InkWell(
        borderRadius: BorderRadius.circular(AppColors.radiusCard),
        onTap: item.habit.type == HabitType.yesNo
            ? () => actions.toggleYesNo(item, context: context)
            : null,
        onLongPress: () => _showQuickActions(context, ref, item),
        child: Padding(
          padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 12),
          child: Row(
            children: <Widget>[
              CircleAvatar(
                radius: 20,
                backgroundColor: accent.withValues(alpha: 0.16),
                child: Icon(habitIconFromKey(item.habit.icon), color: accent),
              ),
              const SizedBox(width: 12),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: <Widget>[
                    Text(
                      item.habit.name,
                      style: theme.textTheme.titleSmall?.copyWith(
                        fontWeight: FontWeight.w600,
                        decoration: item.isDone
                            ? TextDecoration.lineThrough
                            : null,
                      ),
                    ),
                    if (item.habit.cueText != null &&
                        item.habit.cueText!.isNotEmpty) ...<Widget>[
                      const SizedBox(height: 2),
                      Text(
                        item.habit.cueText!,
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: theme.textTheme.bodySmall?.copyWith(
                          color: colors.onSurface.withValues(alpha: 0.65),
                        ),
                      ),
                    ],
                    const SizedBox(height: 2),
                    Text(
                      item.note != null && item.note!.isNotEmpty
                          ? '$statusLabel · ${item.note}'
                          : statusLabel,
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: theme.textTheme.bodySmall?.copyWith(
                        color: colors.onSurface.withValues(alpha: 0.6),
                      ),
                    ),
                  ],
                ),
              ),
              const SizedBox(width: 8),
              _HabitInlineControl(item: item),
              IconButton(
                icon: const Icon(Icons.more_vert_rounded, size: 20),
                tooltip: 'Quick actions',
                onPressed: () => _showQuickActions(context, ref, item),
              ),
              if (reorderIndex != null)
                ReorderableDragStartListener(
                  index: reorderIndex!,
                  child: const Padding(
                    padding: EdgeInsets.only(left: 2),
                    child: Icon(Icons.drag_handle_rounded, size: 20),
                  ),
                ),
            ],
          ),
        ),
      ),
    );
  }

  Future<void> _showQuickActions(
    BuildContext context,
    WidgetRef ref,
    TodayHabitItem item,
  ) async {
    final actions = ref.read(todayActionsProvider);
    final limitReached = !item.canFreeze;

    await showModalBottomSheet<void>(
      context: context,
      isScrollControlled: true,
      builder: (BuildContext sheetContext) {
        return SafeArea(
          child: SingleChildScrollView(
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: <Widget>[
                ListTile(
                  title: Text(
                    item.habit.name,
                    style: Theme.of(sheetContext).textTheme.titleMedium,
                  ),
                  subtitle: Text(
                    '${item.freezesUsedThisMonth}/${StreakEngine.maxFreezesPerMonth} freezes used this month',
                  ),
                ),
                const Divider(height: 1),
                ListTile(
                  leading: const Icon(Icons.timer_outlined),
                  title: Text(
                    AppLocalizations.of(sheetContext).focusStartTwoMin,
                  ),
                  subtitle: Text(
                    AppLocalizations.of(sheetContext).focusStartTwoMinSub,
                  ),
                  onTap: () {
                    Navigator.pop(sheetContext);
                    final route = item.habit.type == HabitType.timed
                        ? '/focus?habitId=${item.habit.id}&minutes=2&autoStart=1'
                        : '/focus?targetHabitId=${item.habit.id}&minutes=2&autoStart=1';
                    context.push(route);
                  },
                ),
                ListTile(
                  leading: const Icon(Icons.skip_next_rounded),
                  title: const Text('Skip today'),
                  onTap: () async {
                    Navigator.pop(sheetContext);
                    final identityStatement = await ref
                        .read(settingsRepositoryProvider)
                        .getValue(SettingKeys.identityStatement);
                    final hardDaysUsed =
                        ref.read(hardDaysMonthCountProvider).asData?.value ?? 0;
                    final isHardDayToday =
                        ref.read(isHardDayTodayProvider).asData?.value ?? false;
                    final canUseHardDay = HardDayPolicy.canEnableHardDay(
                      usedThisMonth: hardDaysUsed,
                      alreadyActiveToday: isHardDayToday,
                    );
                    if (!context.mounted) return;
                    final choice = await showSkipFrictionSheet(
                      context,
                      habitName: item.habit.name,
                      identityStatement: identityStatement,
                      canUseHardDay: canUseHardDay,
                    );
                    if (choice == null || !context.mounted) return;

                    if (choice == SkipFrictionChoice.doTwoMin) {
                      final route = item.habit.type == HabitType.timed
                          ? '/focus?habitId=${item.habit.id}&minutes=2&autoStart=1'
                          : '/focus?targetHabitId=${item.habit.id}&minutes=2&autoStart=1';
                      context.push(route);
                      return;
                    }

                    if (choice == SkipFrictionChoice.useHardDay) {
                      await actions.completeHardDayWin(item, context: context);
                      return;
                    }

                    final why = item.habit.whyNote?.trim();
                    final today = ref.read(todayDateProvider);
                    final shownNotifier = ref.read(
                      whyPromptShownProvider.notifier,
                    );
                    if (why != null &&
                        why.isNotEmpty &&
                        !shownNotifier.hasShown(item.habit.id, today) &&
                        context.mounted) {
                      shownNotifier.markShown(item.habit.id, today);
                      final l10n = AppLocalizations.of(context);
                      final skipAnyway = await showModalBottomSheet<bool>(
                        context: context,
                        useSafeArea: true,
                        builder: (BuildContext whyCtx) => Padding(
                          padding: const EdgeInsets.all(24),
                          child: Column(
                            mainAxisSize: MainAxisSize.min,
                            crossAxisAlignment: CrossAxisAlignment.stretch,
                            children: <Widget>[
                              Text(
                                l10n.skipWhyTitle,
                                style: Theme.of(whyCtx).textTheme.titleLarge,
                              ),
                              const SizedBox(height: 8),
                              Text(
                                why,
                                style: Theme.of(whyCtx).textTheme.bodyLarge,
                              ),
                              const SizedBox(height: 20),
                              FilledButton(
                                onPressed: () => Navigator.pop(whyCtx, false),
                                child: Text(l10n.skipWhyDoIt),
                              ),
                              const SizedBox(height: 8),
                              TextButton(
                                onPressed: () => Navigator.pop(whyCtx, true),
                                child: Text(l10n.skipWhySkipAnyway),
                              ),
                            ],
                          ),
                        ),
                      );
                      if (skipAnyway != true) return;
                    }
                    await actions.skip(item);
                  },
                ),
                ListTile(
                  enabled: !limitReached,
                  leading: const Icon(Icons.ac_unit_rounded),
                  title: const Text('Freeze today'),
                  subtitle: limitReached
                      ? const Text(
                          'Monthly freeze limit reached (2/2 used this month).',
                        )
                      : const Text(
                          'Protects your streak without adding to it.',
                        ),
                  onTap: limitReached
                      ? null
                      : () async {
                          Navigator.pop(sheetContext);
                          await actions.freeze(item);
                        },
                ),
                ListTile(
                  leading: const Icon(Icons.note_add_outlined),
                  title: Text(item.note == null ? 'Add note' : 'Edit note'),
                  onTap: () async {
                    Navigator.pop(sheetContext);
                    await _showNoteDialog(context, actions, item);
                  },
                ),
                ListTile(
                  leading: const Icon(Icons.info_outline_rounded),
                  title: const Text('View details / Edit'),
                  onTap: () {
                    Navigator.pop(sheetContext);
                    context.push('/habits/${item.habit.id}');
                  },
                ),
              ],
            ),
          ),
        );
      },
    );
  }

  Future<void> _showNoteDialog(
    BuildContext context,
    TodayActions actions,
    TodayHabitItem item,
  ) async {
    final saved = await showDialog<String>(
      context: context,
      builder: (_) =>
          _NoteInputDialog(habitName: item.habit.name, initialNote: item.note),
    );
    if (saved != null) {
      await actions.saveNote(item, saved);
    }
  }
}

class _NoteInputDialog extends StatefulWidget {
  const _NoteInputDialog({required this.habitName, this.initialNote});

  final String habitName;
  final String? initialNote;

  @override
  State<_NoteInputDialog> createState() => _NoteInputDialogState();
}

class _NoteInputDialogState extends State<_NoteInputDialog> {
  late final TextEditingController _controller;

  @override
  void initState() {
    super.initState();
    _controller = TextEditingController(text: widget.initialNote ?? '');
  }

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return AlertDialog(
      title: Text('Note for ${widget.habitName}'),
      content: TextField(
        controller: _controller,
        autofocus: true,
        maxLines: 3,
        decoration: const InputDecoration(
          hintText: 'Add a quick reflection...',
        ),
      ),
      actions: <Widget>[
        TextButton(
          onPressed: () => Navigator.pop(context),
          child: const Text('Cancel'),
        ),
        FilledButton(
          onPressed: () => Navigator.pop(context, _controller.text),
          child: const Text('Save'),
        ),
      ],
    );
  }
}

class _HabitInlineControl extends ConsumerWidget {
  const _HabitInlineControl({required this.item});

  final TodayHabitItem item;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final actions = ref.read(todayActionsProvider);
    final colors = Theme.of(context).colorScheme;

    switch (item.habit.type) {
      case HabitType.yesNo:
        return IconButton(
          tooltip: item.isDone ? 'Mark incomplete' : 'Mark done',
          onPressed: () => actions.toggleYesNo(item),
          icon: Icon(
            item.isDone
                ? Icons.check_circle_rounded
                : Icons.radio_button_unchecked_rounded,
            color: item.isDone ? colors.primary : colors.outline,
            size: 28,
          ),
        );

      case HabitType.count:
        final target = item.habit.targetValue;
        final label = target != null
            ? '${item.loggedValue}/$target'
            : '${item.loggedValue}';
        return Row(
          mainAxisSize: MainAxisSize.min,
          children: <Widget>[
            IconButton(
              tooltip: 'Decrease count',
              visualDensity: VisualDensity.compact,
              onPressed: item.loggedValue > 0
                  ? () => actions.setNumericValue(item, item.loggedValue - 1)
                  : null,
              icon: const Icon(Icons.remove_circle_outline_rounded, size: 20),
            ),
            InkWell(
              onTap: () => _showNumberDialog(
                context,
                title: item.habit.name,
                label: 'Count',
                initialValue: item.loggedValue,
                onSubmit: (int value) => actions.setNumericValue(item, value),
              ),
              child: Padding(
                padding: const EdgeInsets.symmetric(horizontal: 4, vertical: 2),
                child: Text(
                  label,
                  style: Theme.of(context).textTheme.labelLarge,
                ),
              ),
            ),
            IconButton(
              tooltip: 'Increase count',
              visualDensity: VisualDensity.compact,
              onPressed: () =>
                  actions.setNumericValue(item, item.loggedValue + 1),
              icon: Icon(
                Icons.add_circle_rounded,
                size: 20,
                color: colors.primary,
              ),
            ),
          ],
        );

      case HabitType.timed:
        final target = item.habit.targetValue;
        final label = target != null
            ? '${item.loggedValue}/${target}m'
            : '${item.loggedValue}m';
        return OutlinedButton(
          style: OutlinedButton.styleFrom(
            visualDensity: VisualDensity.compact,
            padding: const EdgeInsets.symmetric(horizontal: 10),
          ),
          onPressed: () => _showNumberDialog(
            context,
            title: item.habit.name,
            label: 'Minutes',
            initialValue: item.loggedValue > 0
                ? item.loggedValue
                : (target ?? 30),
            onSubmit: (int value) => actions.setNumericValue(item, value),
          ),
          child: Text(label),
        );
    }
  }

  Future<void> _showNumberDialog(
    BuildContext context, {
    required String title,
    required String label,
    required int initialValue,
    required Future<void> Function(int value) onSubmit,
  }) async {
    final result = await showDialog<int>(
      context: context,
      builder: (_) => _NumberInputDialog(
        title: title,
        label: label,
        initialValue: initialValue,
      ),
    );
    if (result != null) {
      await onSubmit(result);
    }
  }
}

class _NumberInputDialog extends StatefulWidget {
  const _NumberInputDialog({
    required this.title,
    required this.label,
    required this.initialValue,
  });

  final String title;
  final String label;
  final int initialValue;

  @override
  State<_NumberInputDialog> createState() => _NumberInputDialogState();
}

class _NumberInputDialogState extends State<_NumberInputDialog> {
  late final TextEditingController _controller;

  @override
  void initState() {
    super.initState();
    _controller = TextEditingController(text: '${widget.initialValue}');
  }

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return AlertDialog(
      title: Text(widget.title),
      content: TextField(
        controller: _controller,
        autofocus: true,
        keyboardType: TextInputType.number,
        inputFormatters: <TextInputFormatter>[
          FilteringTextInputFormatter.digitsOnly,
        ],
        decoration: InputDecoration(labelText: widget.label),
      ),
      actions: <Widget>[
        TextButton(
          onPressed: () => Navigator.pop(context),
          child: const Text('Cancel'),
        ),
        FilledButton(
          onPressed: () {
            final parsed = int.tryParse(_controller.text.trim()) ?? 0;
            Navigator.pop(context, parsed);
          },
          child: const Text('Save'),
        ),
      ],
    );
  }
}
