import 'dart:math' as math;

import 'package:flutter/services.dart';
import 'package:material_ui/material_ui.dart';

import 'services/appwrite_service.dart';

/// NOVA AI chat screen.
///
/// Every message is sent through [AppwriteService.novaChat], which executes the
/// Appwrite function that proxies the request to the Cloudflare Workers AI
/// backend (`/v1/chat`). This screen only handles presentation and local
/// conversation state; authentication and secrets stay on the server side.
class NovaChatPage extends StatefulWidget {
  const NovaChatPage({super.key});

  @override
  State<NovaChatPage> createState() => _NovaChatPageState();
}

enum _ChatMenuAction { newChat, clearChat }

enum _NovaStatus { online, thinking, error }

class _NovaMessage {
  _NovaMessage({
    required this.id,
    required this.text,
    required this.isUser,
    required this.time,
    this.isError = false,
  });

  final int id;
  final String text;
  final bool isUser;
  final DateTime time;
  final bool isError;
}

class _SuggestedPrompt {
  const _SuggestedPrompt(this.icon, this.title, this.prompt);

  final IconData icon;
  final String title;
  final String prompt;
}

const List<_SuggestedPrompt> _suggestedPrompts = [
  _SuggestedPrompt(Icons.menu_book_rounded, 'Explain a science topic',
      'Explain photosynthesis in simple terms for a Grade 8 student.'),
  _SuggestedPrompt(Icons.calculate_rounded, 'Help with mathematics',
      'Help me solve a quadratic equation step by step.'),
  _SuggestedPrompt(Icons.lightbulb_outline_rounded, 'Make a study plan',
      'Create a 7-day study plan for my next term test.'),
  _SuggestedPrompt(Icons.history_edu_rounded, 'Summarise a lesson',
      'Summarise the key events of Sri Lanka\'s independence movement.'),
  _SuggestedPrompt(Icons.translate_rounded, 'Improve my English',
      'Improve this sentence and explain the corrections: "He go to school yesterday".'),
  _SuggestedPrompt(Icons.quiz_rounded, 'Quiz me',
      'Give me five short quiz questions about the water cycle and check my answers.'),
];

class _NovaChatPageState extends State<NovaChatPage>
    with WidgetsBindingObserver {
  final TextEditingController _controller = TextEditingController();
  final ScrollController _scrollController = ScrollController();
  final List<_NovaMessage> _messages = [];

  bool _isSending = false;
  bool _lastRequestFailed = false;
  int _messageSequence = 0;
  int _conversationEpoch = 0;
  double _lastBottomInset = 0;

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addObserver(this);
  }

  @override
  void dispose() {
    WidgetsBinding.instance.removeObserver(this);
    _controller.dispose();
    _scrollController.dispose();
    super.dispose();
  }

  @override
  void didChangeMetrics() {
    // Keep the newest message visible when the Android keyboard opens/closes.
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (!mounted) return;
      final bottomInset = MediaQuery.viewInsetsOf(context).bottom;
      final keyboardOpened = bottomInset > _lastBottomInset;
      _lastBottomInset = bottomInset;
      if (keyboardOpened) _scrollToBottom();
    });
  }

  _NovaStatus get _status => _isSending
      ? _NovaStatus.thinking
      : _lastRequestFailed
          ? _NovaStatus.error
          : _NovaStatus.online;

  Future<void> _sendFromInput() => _sendMessage();

  void _sendSuggestion(_SuggestedPrompt suggestion) {
    if (_isSending) return;
    _controller.clear();
    _sendMessage(text: suggestion.prompt);
  }

  Future<void> _sendMessage({String? text, bool showUserMessage = true}) async {
    final message = (text ?? _controller.text).trim();
    if (message.isEmpty || _isSending) return;

    // Only real conversation turns are sent as context; error notices are not.
    final history = _messages
        .where((item) => !item.isError)
        .map((item) => <String, String>{
              'role': item.isUser ? 'user' : 'assistant',
              'content': item.text,
            })
        .toList();

    final epoch = _conversationEpoch;
    setState(() {
      if (text == null) _controller.clear();
      if (showUserMessage) {
        _messages.add(_NovaMessage(
          id: ++_messageSequence,
          text: message,
          isUser: true,
          time: DateTime.now(),
        ));
      }
      _isSending = true;
      _lastRequestFailed = false;
    });
    _scrollToBottom();

    try {
      final result = await AppwriteService.novaChat(
        message: message,
        history: history,
      );
      if (!mounted || epoch != _conversationEpoch) return;
      setState(() {
        _messages.add(_NovaMessage(
          id: ++_messageSequence,
          text: result['answer'].toString(),
          isUser: false,
          time: DateTime.now(),
        ));
        _isSending = false;
      });
    } catch (e) {
      if (!mounted || epoch != _conversationEpoch) return;
      final reason = e.toString().replaceFirst('Exception: ', '');
      setState(() {
        _messages.add(_NovaMessage(
          id: ++_messageSequence,
          text: 'I couldn\'t reach the NOVA engine. Please check your '
              'connection and try again.\n\n$reason',
          isUser: false,
          time: DateTime.now(),
          isError: true,
        ));
        _isSending = false;
        _lastRequestFailed = true;
      });
    }
    _scrollToBottom();
  }

  /// Re-sends the last user message after a failed request.
  Future<void> _retryLastMessage() async {
    if (_isSending) return;
    final failedIndex = _messages.lastIndexWhere((item) => item.isError);
    if (failedIndex < 0) return;

    String? prompt;
    for (var index = failedIndex - 1; index >= 0; index--) {
      if (_messages[index].isUser) {
        prompt = _messages[index].text;
        break;
      }
    }
    if (prompt == null) return;

    setState(() => _messages.removeAt(failedIndex));
    await _sendMessage(text: prompt, showUserMessage: false);
  }

  Future<void> _resetConversation({required bool isNewChat}) async {
    if (_isSending) return;

    if (_messages.isEmpty) {
      _controller.clear();
      _showSnackBar(isNewChat
          ? 'You\'re already in a new chat.'
          : 'There are no messages to clear yet.');
      return;
    }

    final confirmed = await showDialog<bool>(
      context: context,
      builder: (dialogContext) => AlertDialog(
        icon: Icon(isNewChat
            ? Icons.add_comment_outlined
            : Icons.delete_outline_rounded),
        title: Text(isNewChat ? 'Start a new chat?' : 'Clear this chat?'),
        content: Text(isNewChat
            ? 'Your current conversation with NOVA will be cleared. '
                'This cannot be undone.'
            : 'All messages in this chat will be removed. '
                'This cannot be undone.'),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(dialogContext, false),
            child: const Text('Cancel'),
          ),
          FilledButton(
            onPressed: () => Navigator.pop(dialogContext, true),
            child: Text(isNewChat ? 'New chat' : 'Clear'),
          ),
        ],
      ),
    );
    if (confirmed != true || !mounted) return;

    _conversationEpoch++;
    setState(() {
      _messages.clear();
      _lastRequestFailed = false;
      _controller.clear();
    });
    _showSnackBar(isNewChat ? 'Started a new chat.' : 'Chat cleared.');
  }

  Future<void> _copyMessage(_NovaMessage message) async {
    await Clipboard.setData(ClipboardData(text: message.text));
    if (!mounted) return;
    _showSnackBar(message.isUser ? 'Message copied.' : 'Response copied.');
  }

  void _showSnackBar(String text) {
    ScaffoldMessenger.of(context)
      ..hideCurrentSnackBar()
      ..showSnackBar(SnackBar(content: Text(text), duration: const Duration(seconds: 2)));
  }

  void _scrollToBottom() {
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (!mounted || !_scrollController.hasClients) return;
      _scrollController.animateTo(
        _scrollController.position.maxScrollExtent,
        duration: const Duration(milliseconds: 280),
        curve: Curves.easeOutCubic,
      );
    });
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final isDark = theme.brightness == Brightness.dark;

    return Scaffold(
      appBar: AppBar(
        titleSpacing: 12,
        title: Row(
          children: [
            _NovaAvatar(size: 38, status: _status),
            const SizedBox(width: 11),
            Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              mainAxisSize: MainAxisSize.min,
              children: [
                const Text('NOVA AI',
                    style: TextStyle(fontSize: 16, fontWeight: FontWeight.w800)),
                _StatusLabel(status: _status),
              ],
            ),
          ],
        ),
        actions: [
          PopupMenuButton<_ChatMenuAction>(
            tooltip: 'Chat options',
            enabled: !_isSending,
            onSelected: (action) => _resetConversation(
              isNewChat: action == _ChatMenuAction.newChat,
            ),
            itemBuilder: (context) => const [
              PopupMenuItem(
                value: _ChatMenuAction.newChat,
                child: _MenuItemRow(
                    icon: Icons.add_comment_outlined, label: 'New chat'),
              ),
              PopupMenuItem(
                value: _ChatMenuAction.clearChat,
                child: _MenuItemRow(
                    icon: Icons.delete_outline_rounded, label: 'Clear chat'),
              ),
            ],
          ),
          const SizedBox(width: 4),
        ],
      ),
      body: SafeArea(
        top: false,
        child: Column(
          children: [
            Expanded(
              child: _messages.isEmpty
                  ? _buildWelcome(theme)
                  : _buildConversation(theme, isDark),
            ),
            _buildComposer(theme),
          ],
        ),
      ),
    );
  }

  // ---------------------------------------------------------------- welcome ---

  Widget _buildWelcome(ThemeData theme) {
    final accent = theme.colorScheme.secondary;
    final muted = theme.textTheme.bodySmall?.color;

    return LayoutBuilder(
      builder: (context, constraints) {
        final contentWidth = math.min(constraints.maxWidth, 600.0);
        final columns = constraints.maxWidth >= 720
            ? 3
            : constraints.maxWidth >= 420
                ? 2
                : 1;
        final cardWidth =
            (contentWidth - 10.0 * (columns - 1)) / columns;

        return SingleChildScrollView(
          controller: _scrollController,
          padding: const EdgeInsets.fromLTRB(20, 24, 20, 24),
          child: Center(
            child: ConstrainedBox(
              constraints: const BoxConstraints(maxWidth: 600),
              child: Column(
                children: [
                  const SizedBox(height: 12),
                  _NovaAvatar(size: 92, status: _status, glowing: true),
                  const SizedBox(height: 22),
                  const Text(
                    'Hello, I\'m NOVA.',
                    style: TextStyle(fontSize: 26, fontWeight: FontWeight.w800),
                  ),
                  const SizedBox(height: 8),
                  Text(
                    'Your school AI assistant. Ask about lessons, homework, '
                    'study plans or anything you\'re curious about.',
                    textAlign: TextAlign.center,
                    style: TextStyle(fontSize: 14, height: 1.5, color: muted),
                  ),
                  const SizedBox(height: 30),
                  Align(
                    alignment: AlignmentDirectional.centerStart,
                    child: Text('SUGGESTIONS',
                        style: TextStyle(
                          color: accent,
                          fontSize: 11,
                          fontWeight: FontWeight.w800,
                          letterSpacing: 1.4,
                        )),
                  ),
                  const SizedBox(height: 12),
                  Wrap(
                    spacing: 10,
                    runSpacing: 10,
                    children: [
                      for (final prompt in _suggestedPrompts)
                        SizedBox(
                          width: cardWidth,
                          child: _PromptCard(
                            prompt: prompt,
                            onTap: _isSending ? null : () => _sendSuggestion(prompt),
                          ),
                        ),
                    ],
                  ),
                  const SizedBox(height: 24),
                  Container(
                    padding: const EdgeInsets.all(12),
                    decoration: BoxDecoration(
                      color: theme.colorScheme.primary.withValues(alpha: 0.08),
                      borderRadius: BorderRadius.circular(14),
                      border: Border.all(color: theme.dividerColor),
                    ),
                    child: Row(
                      children: [
                        Icon(Icons.info_outline_rounded, color: accent, size: 18),
                        const SizedBox(width: 10),
                        Expanded(
                          child: Text(
                            'NOVA is available to signed-in school staff when '
                            'its engine is online.',
                            style: TextStyle(fontSize: 11.5, color: muted, height: 1.4),
                          ),
                        ),
                      ],
                    ),
                  ),
                ],
              ),
            ),
          ),
        );
      },
    );
  }

  // ------------------------------------------------------------ conversation ---

  Widget _buildConversation(ThemeData theme, bool isDark) {
    return LayoutBuilder(
      builder: (context, constraints) {
        final horizontal = constraints.maxWidth > 640 ? 32.0 : 14.0;
        final bubbleMaxWidth = math.min(constraints.maxWidth * 0.8, 560.0);
        final accent = theme.colorScheme.secondary;

        return ListView.builder(
          controller: _scrollController,
          padding: EdgeInsets.fromLTRB(horizontal, 16, horizontal, 16),
          keyboardDismissBehavior: ScrollViewKeyboardDismissBehavior.onDrag,
          itemCount: _messages.length + (_isSending ? 1 : 0),
          itemBuilder: (context, index) {
            if (_isSending && index == _messages.length) {
              return _MessageEntry(
                key: const ValueKey('typing'),
                child: _TypingIndicator(accent: accent),
              );
            }
            final message = _messages[index];
            return _MessageEntry(
              key: ValueKey(message.id),
              child: _MessageBubble(
                message: message,
                maxWidth: bubbleMaxWidth,
                accent: accent,
                isDark: isDark,
                onCopy: () => _copyMessage(message),
                onRetry: message.isError ? _retryLastMessage : null,
              ),
            );
          },
        );
      },
    );
  }

  // --------------------------------------------------------------- composer ---

  Widget _buildComposer(ThemeData theme) {
    final accent = theme.colorScheme.secondary;
    final border = theme.dividerColor;

    return Container(
      padding: const EdgeInsets.fromLTRB(12, 10, 12, 12),
      decoration: BoxDecoration(
        color: theme.scaffoldBackgroundColor,
        border: Border(top: BorderSide(color: border, width: 0.6)),
      ),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.end,
        children: [
          Expanded(
            child: TextField(
              controller: _controller,
              enabled: !_isSending,
              minLines: 1,
              maxLines: 6,
              textCapitalization: TextCapitalization.sentences,
              keyboardType: TextInputType.multiline,
              textInputAction: TextInputAction.newline,
              scrollPadding: const EdgeInsets.only(bottom: 120),
              decoration: InputDecoration(
                hintText: 'Ask NOVA anything…',
                hintStyle: TextStyle(
                  color: theme.textTheme.bodySmall?.color,
                  fontSize: 14.5,
                ),
                filled: true,
                fillColor: theme.cardColor,
                contentPadding:
                    const EdgeInsets.symmetric(horizontal: 18, vertical: 14),
                border: OutlineInputBorder(
                  borderRadius: BorderRadius.circular(26),
                  borderSide: BorderSide(color: border),
                ),
                enabledBorder: OutlineInputBorder(
                  borderRadius: BorderRadius.circular(26),
                  borderSide: BorderSide(color: border),
                ),
                focusedBorder: OutlineInputBorder(
                  borderRadius: BorderRadius.circular(26),
                  borderSide: BorderSide(color: accent, width: 1.4),
                ),
                disabledBorder: OutlineInputBorder(
                  borderRadius: BorderRadius.circular(26),
                  borderSide: BorderSide(color: border.withValues(alpha: 0.5)),
                ),
              ),
              style: const TextStyle(fontSize: 14.5, height: 1.4),
            ),
          ),
          const SizedBox(width: 8),
          ValueListenableBuilder<TextEditingValue>(
            valueListenable: _controller,
            builder: (context, value, _) {
              final canSend = !_isSending && value.text.trim().isNotEmpty;
              return IconButton.filled(
                onPressed: canSend ? _sendFromInput : null,
                tooltip: 'Send message',
                style: IconButton.styleFrom(
                  backgroundColor: theme.colorScheme.primary,
                  foregroundColor: Colors.white,
                  disabledBackgroundColor: theme.colorScheme.primary
                      .withValues(alpha: 0.35),
                  disabledForegroundColor: Colors.white.withValues(alpha: 0.7),
                  padding: const EdgeInsets.all(15),
                ),
                icon: const Icon(Icons.arrow_upward_rounded, size: 22),
              );
            },
          ),
        ],
      ),
    );
  }
}

// =============================================================== components ===

class _MenuItemRow extends StatelessWidget {
  const _MenuItemRow({required this.icon, required this.label});

  final IconData icon;
  final String label;

  @override
  Widget build(BuildContext context) {
    return Row(
      children: [
        Icon(icon, size: 20),
        const SizedBox(width: 12),
        Text(label, style: const TextStyle(fontSize: 14.5)),
      ],
    );
  }
}

class _StatusLabel extends StatelessWidget {
  const _StatusLabel({required this.status});

  final _NovaStatus status;

  @override
  Widget build(BuildContext context) {
    final (label, color) = switch (status) {
      _NovaStatus.online => ('Online', const Color(0xFF2ED47A)),
      _NovaStatus.thinking => ('Thinking…', const Color(0xFFF5B62E)),
      _NovaStatus.error => ('Connection issue', const Color(0xFFFF6B6B)),
    };
    return Row(
      mainAxisSize: MainAxisSize.min,
      children: [
        Container(
          width: 7,
          height: 7,
          decoration: BoxDecoration(
            color: color,
            shape: BoxShape.circle,
            boxShadow: [BoxShadow(color: color.withValues(alpha: 0.6), blurRadius: 6)],
          ),
        ),
        const SizedBox(width: 6),
        Text(label,
            style: TextStyle(
              fontSize: 10.5,
              fontWeight: FontWeight.w600,
              letterSpacing: 0.6,
              color: color,
            )),
      ],
    );
  }
}

/// Gradient NOVA avatar with an optional presence dot.
class _NovaAvatar extends StatelessWidget {
  const _NovaAvatar({
    required this.size,
    this.status,
    this.glowing = false,
  });

  final double size;
  final _NovaStatus? status;
  final bool glowing;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final primary = theme.colorScheme.primary;
    final accent = theme.colorScheme.secondary;

    return Stack(
      clipBehavior: Clip.none,
      children: [
        Container(
          width: size,
          height: size,
          decoration: BoxDecoration(
            shape: BoxShape.circle,
            gradient: LinearGradient(
              begin: Alignment.topLeft,
              end: Alignment.bottomRight,
              colors: [primary, accent.withValues(alpha: 0.85)],
            ),
            border: Border.all(color: Colors.white.withValues(alpha: 0.35), width: 1),
            boxShadow: [
              BoxShadow(
                color: primary.withValues(alpha: glowing ? 0.45 : 0.3),
                blurRadius: glowing ? 30 : 12,
              ),
            ],
          ),
          child: Icon(Icons.auto_awesome_rounded,
              size: size * 0.5, color: Colors.white),
        ),
        if (status != null)
          Positioned(
            right: -1,
            bottom: -1,
            child: _StatusDot(status: status!),
          ),
      ],
    );
  }
}

class _StatusDot extends StatelessWidget {
  const _StatusDot({required this.status});

  final _NovaStatus status;

  @override
  Widget build(BuildContext context) {
    final color = switch (status) {
      _NovaStatus.online => const Color(0xFF2ED47A),
      _NovaStatus.thinking => const Color(0xFFF5B62E),
      _NovaStatus.error => const Color(0xFFFF6B6B),
    };
    return Container(
      width: 13,
      height: 13,
      decoration: BoxDecoration(
        color: color,
        shape: BoxShape.circle,
        border: Border.all(color: Theme.of(context).scaffoldBackgroundColor, width: 2),
      ),
    );
  }
}

class _MessageEntry extends StatelessWidget {
  const _MessageEntry({required this.child, super.key});

  final Widget child;

  @override
  Widget build(BuildContext context) {
    return TweenAnimationBuilder<double>(
      tween: Tween(begin: 0, end: 1),
      duration: const Duration(milliseconds: 300),
      curve: Curves.easeOutCubic,
      builder: (context, value, _) => Opacity(
        opacity: value,
        child: Transform.translate(
          offset: Offset(0, 14 * (1 - value)),
          child: child,
        ),
      ),
    );
  }
}

class _PromptCard extends StatelessWidget {
  const _PromptCard({required this.prompt, required this.onTap});

  final _SuggestedPrompt prompt;
  final VoidCallback? onTap;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final accent = theme.colorScheme.secondary;
    final radius = BorderRadius.circular(18);

    return Material(
      color: theme.cardColor,
      elevation: 0,
      shape: RoundedRectangleBorder(
        borderRadius: radius,
        side: BorderSide(color: theme.dividerColor),
      ),
      child: InkWell(
        borderRadius: radius,
        onTap: onTap,
        child: Padding(
          padding: const EdgeInsets.all(13),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Container(
                width: 34,
                height: 34,
                decoration: BoxDecoration(
                  color: accent.withValues(alpha: 0.14),
                  borderRadius: BorderRadius.circular(11),
                ),
                child: Icon(prompt.icon, size: 18, color: accent),
              ),
              const SizedBox(height: 10),
              Text(prompt.title,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: const TextStyle(fontSize: 13.5, fontWeight: FontWeight.w700)),
              const SizedBox(height: 3),
              Text(
                prompt.prompt,
                maxLines: 2,
                overflow: TextOverflow.ellipsis,
                style: TextStyle(
                  fontSize: 11.5,
                  height: 1.35,
                  color: theme.textTheme.bodySmall?.color,
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class _TypingIndicator extends StatefulWidget {
  const _TypingIndicator({required this.accent});

  final Color accent;

  @override
  State<_TypingIndicator> createState() => _TypingIndicatorState();
}

class _TypingIndicatorState extends State<_TypingIndicator>
    with SingleTickerProviderStateMixin {
  late final AnimationController _controller = AnimationController(
    vsync: this,
    duration: const Duration(milliseconds: 1100),
  )..repeat();

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  Widget _dot(int index) {
    final curve = Interval(index * 0.18, index * 0.18 + 0.55,
        curve: Curves.easeInOut);
    return AnimatedBuilder(
      animation: _controller,
      builder: (context, _) {
        final t = curve.transform(_controller.value);
        return Transform.translate(
          offset: Offset(0, -4 * t),
          child: Opacity(
            opacity: 0.3 + 0.7 * t,
            child: Container(
              width: 8,
              height: 8,
              decoration: BoxDecoration(
                color: widget.accent,
                shape: BoxShape.circle,
              ),
            ),
          ),
        );
      },
    );
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    return Padding(
      padding: const EdgeInsets.only(bottom: 16),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.end,
        children: [
          _NovaAvatar(size: 28),
          const SizedBox(width: 10),
          Semantics(
            label: 'NOVA is thinking',
            child: Container(
              padding: const EdgeInsets.symmetric(horizontal: 18, vertical: 16),
              decoration: BoxDecoration(
                color: theme.cardColor,
                borderRadius: const BorderRadius.only(
                  topLeft: Radius.circular(20),
                  topRight: Radius.circular(20),
                  bottomRight: Radius.circular(20),
                  bottomLeft: Radius.circular(6),
                ),
                border: Border.all(
                  color: theme.colorScheme.primary.withValues(alpha: 0.25),
                ),
              ),
              child: Row(
                mainAxisSize: MainAxisSize.min,
                children: [
                  _dot(0),
                  const SizedBox(width: 5),
                  _dot(1),
                  const SizedBox(width: 5),
                  _dot(2),
                ],
              ),
            ),
          ),
        ],
      ),
    );
  }
}

class _MessageBubble extends StatelessWidget {
  const _MessageBubble({
    required this.message,
    required this.maxWidth,
    required this.accent,
    required this.isDark,
    required this.onCopy,
    this.onRetry,
  });

  final _NovaMessage message;
  final double maxWidth;
  final Color accent;
  final bool isDark;
  final VoidCallback onCopy;
  final VoidCallback? onRetry;

  String _formatTime(DateTime time) {
    final hour = time.hour.toString().padLeft(2, '0');
    final minute = time.minute.toString().padLeft(2, '0');
    return '$hour:$minute';
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final radius = BorderRadius.circular(20);

    if (message.isUser) {
      final bubble = Container(
        constraints: BoxConstraints(maxWidth: maxWidth),
        padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
        decoration: BoxDecoration(
          gradient: LinearGradient(
            begin: Alignment.topLeft,
            end: Alignment.bottomRight,
            colors: [
              theme.colorScheme.primary,
              theme.colorScheme.primary.withValues(alpha: 0.78),
            ],
          ),
          borderRadius: radius.copyWith(bottomRight: const Radius.circular(6)),
          boxShadow: [
            BoxShadow(
              color: theme.colorScheme.primary.withValues(alpha: isDark ? 0.35 : 0.2),
              blurRadius: 14,
              offset: const Offset(0, 4),
            ),
          ],
        ),
        child: Text(
          message.text,
          style: const TextStyle(
            color: Colors.white,
            fontSize: 14.5,
            height: 1.45,
          ),
        ),
      );

      return Padding(
        padding: const EdgeInsets.only(bottom: 14),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.end,
          children: [
            Align(
              alignment: Alignment.centerRight,
              child: GestureDetector(
                onLongPress: onCopy,
                child: Tooltip(
                  message: 'Long press to copy',
                  child: bubble,
                ),
              ),
            ),
            const SizedBox(height: 4),
            Text(_formatTime(message.time),
                style: TextStyle(
                  fontSize: 10.5,
                  color: theme.textTheme.bodySmall?.color,
                )),
          ],
        ),
      );
    }

    final isError = message.isError;
    final textColor = isError
        ? (isDark ? const Color(0xFFFFB4B4) : const Color(0xFFB3261E))
        : null;
    final bubble = Container(
      constraints: BoxConstraints(maxWidth: maxWidth),
      padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
      decoration: BoxDecoration(
        color: isError
            ? (isDark
                ? const Color(0xFF3A1A1A)
                : const Color(0xFFFFF1F0))
            : theme.cardColor,
        borderRadius: radius.copyWith(bottomLeft: const Radius.circular(6)),
        border: Border.all(
          color: isError
              ? (isDark ? const Color(0xFF7A2E2E) : const Color(0xFFF2C4C1))
              : theme.colorScheme.primary.withValues(alpha: 0.22),
        ),
        boxShadow: isDark
            ? []
            : [
                BoxShadow(
                  color: Colors.black.withValues(alpha: 0.04),
                  blurRadius: 10,
                  offset: const Offset(0, 3),
                ),
              ],
      ),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          if (isError)
            Padding(
              padding: const EdgeInsets.only(right: 10, top: 1.5),
              child: Icon(Icons.error_outline_rounded,
                  size: 18, color: textColor),
            ),
          Expanded(
            child: GestureDetector(
              onLongPress: onCopy,
              child: Tooltip(
                message: 'Long press to copy',
                child: Text(
                  message.text,
                  style: TextStyle(
                    color: textColor,
                    fontSize: 14.5,
                    height: 1.5,
                  ),
                ),
              ),
            ),
          ),
        ],
      ),
    );

    return Padding(
      padding: const EdgeInsets.only(bottom: 14),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          _NovaAvatar(size: 28),
          const SizedBox(width: 10),
          Flexible(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                bubble,
                const SizedBox(height: 2),
                Row(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    Text(_formatTime(message.time),
                        style: TextStyle(
                          fontSize: 10.5,
                          color: theme.textTheme.bodySmall?.color,
                        )),
                    const SizedBox(width: 4),
                    _BubbleAction(
                      icon: Icons.copy_rounded,
                      label: 'Copy',
                      onTap: onCopy,
                    ),
                    if (onRetry != null)
                      _BubbleAction(
                        icon: Icons.refresh_rounded,
                        label: 'Try again',
                        accentColor: accent,
                        onTap: onRetry!,
                      ),
                  ],
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}

class _BubbleAction extends StatelessWidget {
  const _BubbleAction({
    required this.icon,
    required this.label,
    required this.onTap,
    this.accentColor,
  });

  final IconData icon;
  final String label;
  final VoidCallback onTap;
  final Color? accentColor;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    return TextButton.icon(
      onPressed: onTap,
      style: TextButton.styleFrom(
        visualDensity: VisualDensity.compact,
        padding: const EdgeInsets.symmetric(horizontal: 8),
        foregroundColor: accentColor ?? theme.textTheme.bodySmall?.color,
        textStyle: const TextStyle(fontSize: 11.5, fontWeight: FontWeight.w600),
      ),
      icon: Icon(icon, size: 14),
      label: Text(label),
    );
  }
}
