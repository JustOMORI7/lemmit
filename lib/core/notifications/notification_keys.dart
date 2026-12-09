/// SharedPreferences / secure-storage keys read by the background polling
/// isolate. These must match the keys used by the foreground app.
const kInstanceUrlKey = 'instance_url';
const kSessionTokenKey = 'lemmy_session_jwt';
const kNotificationsEnabledKey = 'settings.notificationsEnabled';
const kPollMinutesKey = 'settings.pollMinutes';
const kNotifyRepliesKey = 'settings.notifyReplies';
const kNotifyMentionsKey = 'settings.notifyMentions';
const kNotifyMessagesKey = 'settings.notifyMessages';
const kLastCountsKey = 'notif.lastCounts';
const kUnifiedPushEndpointKey = 'notif.unifiedPushEndpoint';
const kGatewayUrlKey = 'settings.gatewayUrl';

const kPollTaskName = 'lemmit-unread-poll';
