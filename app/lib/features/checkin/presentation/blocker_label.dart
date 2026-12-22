import '../../../l10n/generated/app_localizations.dart';
import '../domain/checkin_models.dart';

String localizedBlockerLabel(AppLocalizations l10n, CheckinBlocker blocker) {
  return switch (blocker) {
    CheckinBlocker.tired => l10n.blockerTired,
    CheckinBlocker.phoneOrSocialMedia => l10n.blockerPhone,
    CheckinBlocker.lowMotivation => l10n.blockerMotivation,
    CheckinBlocker.tooMuchWork => l10n.blockerWork,
    CheckinBlocker.unexpectedEvent => l10n.blockerUnexpected,
    CheckinBlocker.other => l10n.blockerOther,
  };
}
