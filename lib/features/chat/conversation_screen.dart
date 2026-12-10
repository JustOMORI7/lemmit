import 'package:material_ui/material_ui.dart';

import '../../l10n/app_localizations.dart';
import 'package:provider/provider.dart';

import '../../core/api/api_exception.dart';
import '../../core/theme/app_colors.dart';
import '../../core/utils/relative_time.dart';
import '../../data/models/messaging.dart';
import '../../data/models/person.dart';
import '../../data/repositories/lemmy_repository.dart';
import '../../widgets/avatars.dart';
import '../../widgets/markdown_view.dart';
import '../../widgets/state_views.dart';
import '../profile/profile_screen.dart';
import '../shell/remmy_app_bar.dart';
import '../shell/session_controller.dart';
import 'chat_controller.dart';

class ConversationScreen extends StatefulWidget {
  const ConversationScreen({super.key, required this.person});

  final Person person;

  @override
  State<ConversationScreen> createState() => _ConversationScreenState();
}

class _ConversationScreenState extends State<ConversationScreen> {
  late final ConversationController _controller;
  final TextEditingController _composer = TextEditingController();
  final FocusNode _composerFocus = FocusNode();
  final ScrollController _scroll = ScrollController();

  @override
  void initState() {
    super.initState();
    _controller = ConversationController(
      repository: context.read<LemmyRepository>(),
      session: context.read<SessionController>(),
      person: widget.person,
    );
    _controller.addListener(_scrollToBottomSoon);
    _controller.load();
  }

  @override
  void dispose() {
    _controller
      ..removeListener(_scrollToBottomSoon)
      ..dispose();
    _composer.dispose();
    _composerFocus.dispose();
    _scroll.dispose();
    super.dispose();
  }

  void _scrollToBottomSoon() {
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (!mounted || !_scroll.hasClients) return;
      _scroll.animateTo(
        _scroll.position.maxScrollExtent,
        duration: const Duration(milliseconds: 180),
        curve: Curves.easeOut,
      );
    });
  }

  void _openProfile() {
    Navigator.of(context).push<void>(
      MaterialPageRoute(builder: (_) => const ProfileScreen()),
    );
  }

  Future<void> _send() async {
    final text = _composer.text.trim();
    if (text.isEmpty || _controller.sending) return;
    if (!context.read<SessionController>().isAuthenticated) return;
    _composer.clear();
    try {
      await _controller.send(text);
      _scrollToBottomSoon();
    } on Object catch (error) {
      _composer.text = text;
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
            content:
                Text(friendlyLocalized(AppLocalizations.of(context), error))),
      );
    }
  }

  @override
  Widget build(BuildContext context) {
    final l = AppLocalizations.of(context);
    final session = context.watch<SessionController>();
    return Scaffold(
      appBar: DetailAppBar(
        title: widget.person.displayNameOrName,
        session: session,
        onProfile: _openProfile,
        actions: [
          IconButton(
            tooltip: l.conversationRefresh,
            onPressed: _controller.load,
            icon: const Icon(Icons.refresh_rounded, size: 21),
          ),
        ],
      ),
      body: Column(
        children: [
          Expanded(
            child: AnimatedBuilder(
              animation: _controller,
              builder: (context, _) => _buildMessages(session),
            ),
          ),
          _buildComposer(session),
        ],
      ),
    );
  }

  Widget _buildMessages(SessionController session) {
    final l = AppLocalizations.of(context);
    if (_controller.loading && _controller.messages.isEmpty) {
      return LoadingView(message: l.loadingConversation);
    }
    if (_controller.error != null && _controller.messages.isEmpty) {
      return ErrorView(
        message:
            friendlyLocalized(AppLocalizations.of(context), _controller.error!),
        onRetry: _controller.load,
      );
    }
    if (_controller.messages.isEmpty) {
      return EmptyView(
        icon: Icons.chat_bubble_outline_rounded,
        title: l.noMessagesYet,
        message: 'Send @${widget.person.name} the first message.',
      );
    }

    return RefreshIndicator(
      color: context.colors.accent,
      backgroundColor: context.colors.surface,
      onRefresh: _controller.refresh,
      child: Center(
        child: ConstrainedBox(
          constraints: const BoxConstraints(maxWidth: 720),
          child: ListView.builder(
            controller: _scroll,
            physics: const AlwaysScrollableScrollPhysics(),
            padding: const EdgeInsets.fromLTRB(14, 16, 14, 12),
            itemCount: _controller.messages.length,
            itemBuilder: (context, index) {
              final item = _controller.messages[index];
              final mine = item.creator.id == _controller.myId;
              final previous =
                  index == 0 ? null : _controller.messages[index - 1];
              final sameSender =
                  previous != null && previous.creator.id == item.creator.id;
              return _MessageBubble(
                item: item,
                mine: mine,
                showAvatar: !mine && !sameSender,
                instanceBase: session.instanceUrl ?? '',
                person: widget.person,
              );
            },
          ),
        ),
      ),
    );
  }

  Widget _buildComposer(SessionController session) {
    final l = AppLocalizations.of(context);
    return Container(
      decoration: BoxDecoration(
        color: context.colors.surface,
        border: Border(top: BorderSide(color: context.colors.border)),
      ),
      child: SafeArea(
        top: false,
        child: session.isAuthenticated
            ? Padding(
                padding: const EdgeInsets.fromLTRB(12, 8, 12, 8),
                child: Row(
                  crossAxisAlignment: CrossAxisAlignment.end,
                  children: [
                    Expanded(
                      child: TextField(
                        controller: _composer,
                        focusNode: _composerFocus,
                        minLines: 1,
                        maxLines: 5,
                        textCapitalization: TextCapitalization.sentences,
                        keyboardType: TextInputType.multiline,
                        style: TextStyle(
                          color: context.colors.textPrimary,
                          fontSize: 13.5,
                        ),
                        decoration: const InputDecoration(
                          hintText: 'Write a private message…',
                          isDense: true,
                          contentPadding: EdgeInsets.symmetric(
                            horizontal: 14,
                            vertical: 11,
                          ),
                        ),
                      ),
                    ),
                    const SizedBox(width: 8),
                    SizedBox(
                      width: 42,
                      height: 42,
                      child: FilledButton(
                        onPressed: _controller.sending ? null : _send,
                        style: FilledButton.styleFrom(
                          padding: EdgeInsets.zero,
                          minimumSize: const Size(42, 42),
                          shape: RoundedRectangleBorder(
                            borderRadius: BorderRadius.circular(13),
                          ),
                        ),
                        child: _controller.sending
                            ? const SizedBox(
                                width: 17,
                                height: 17,
                                child: CircularProgressIndicator(
                                  strokeWidth: 2,
                                  color: Colors.white,
                                ),
                              )
                            : const Icon(
                                Icons.send_rounded,
                                size: 18,
                                color: Colors.white,
                              ),
                      ),
                    ),
                  ],
                ),
              )
            : Padding(
                padding: EdgeInsets.all(14),
                child: Text(
                  l.signInSendMessages,
                  textAlign: TextAlign.center,
                  style:
                      TextStyle(color: context.colors.textMuted, fontSize: 12),
                ),
              ),
      ),
    );
  }
}

class _MessageBubble extends StatelessWidget {
  const _MessageBubble({
    required this.item,
    required this.mine,
    required this.showAvatar,
    required this.instanceBase,
    required this.person,
  });

  final PrivateMessageView item;
  final bool mine;
  final bool showAvatar;
  final String instanceBase;
  final Person person;

  @override
  Widget build(BuildContext context) {
    final time = RelativeTime.short(item.message.published);
    final bubble = Container(
      constraints: BoxConstraints(
        maxWidth: MediaQuery.sizeOf(context).width * 0.74,
      ),
      padding: const EdgeInsets.fromLTRB(12, 8, 12, 8),
      decoration: BoxDecoration(
        color: mine
            ? context.colors.accent.withValues(alpha: 0.16)
            : context.colors.surface,
        borderRadius: BorderRadius.only(
          topLeft: const Radius.circular(15),
          topRight: const Radius.circular(15),
          bottomLeft: Radius.circular(mine ? 15 : 4),
          bottomRight: Radius.circular(mine ? 4 : 15),
        ),
        border: Border.all(
          color: mine
              ? context.colors.accent.withValues(alpha: 0.38)
              : context.colors.border,
        ),
      ),
      child: Column(
        crossAxisAlignment:
            mine ? CrossAxisAlignment.end : CrossAxisAlignment.start,
        children: [
          MarkdownView(
            data: item.message.content,
            instanceBase: instanceBase,
            compact: true,
          ),
          const SizedBox(height: 3),
          Text(
            time,
            style: TextStyle(
              color: context.colors.textFaint,
              fontSize: 9,
            ),
          ),
        ],
      ),
    );

    return Padding(
      padding: EdgeInsets.only(bottom: 8, top: showAvatar ? 6 : 0),
      child: Row(
        mainAxisAlignment:
            mine ? MainAxisAlignment.end : MainAxisAlignment.start,
        crossAxisAlignment: CrossAxisAlignment.end,
        children: [
          if (!mine)
            SizedBox(
              width: 30,
              child: showAvatar
                  ? UserAvatar(
                      name: person.name,
                      imageUrl: person.avatar,
                      size: 26,
                    )
                  : null,
            ),
          if (!mine) const SizedBox(width: 6),
          Flexible(child: bubble),
          if (mine) const SizedBox(width: 4),
        ],
      ),
    );
  }
}
