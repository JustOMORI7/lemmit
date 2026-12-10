import '../l10n/app_localizations.dart';

/// Human-readable notice for moderator-removed vs author-deleted content.
///
/// Lemmy distinguishes the two: `removed` means a moderator removed it,
/// `deleted` means the author deleted their own content. Showing
/// "removed by moderator" for both is wrong (and confusing when it's yours).
String? deletionNotice(
  AppLocalizations l, {
  required bool removed,
  required bool deleted,
}) {
  if (removed) return l.removedLabel;
  if (deleted) return l.deletedLabel;
  return null;
}
