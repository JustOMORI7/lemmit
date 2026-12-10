/// Human-readable notice for moderator-removed vs author-deleted content.
///
/// Lemmy distinguishes the two: `removed` means a moderator removed it,
/// `deleted` means the author deleted their own content. Showing
/// "removed by moderator" for both is wrong (and confusing when it's yours).
String? deletionNotice({required bool removed, required bool deleted}) {
  if (removed) return '[removed by a moderator]';
  if (deleted) return '[deleted]';
  return null;
}
