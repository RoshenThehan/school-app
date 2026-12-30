import 'package:material_ui/material_ui.dart';
import 'services/appwrite_service.dart';

class NovaChatPage extends StatefulWidget {
  const NovaChatPage({super.key});

  @override
  State<NovaChatPage> createState() => _NovaChatPageState();
}

class _NovaChatPageState extends State<NovaChatPage> {
  final TextEditingController _controller = TextEditingController();
  final ScrollController _scrollController = ScrollController();
  final List<_NovaMessage> _messages = [];
  bool _isSending = false;

  @override
  void dispose() {
    _controller.dispose();
    _scrollController.dispose();
    super.dispose();
  }

  Future<void> _sendMessage() async {
    final message = _controller.text.trim();
    if (message.isEmpty || _isSending) return;

    final history = _messages
        .map((item) => <String, String>{
              'role': item.isUser ? 'user' : 'assistant',
              'content': item.text,
            })
        .toList();

    setState(() {
      _messages.add(_NovaMessage(message, true));
      _controller.clear();
      _isSending = true;
    });
    _scrollToBottom();

    try {
      final result = await AppwriteService.novaChat(
        message: message,
        history: history,
      );
      if (!mounted) return;
      setState(() {
        _messages.add(_NovaMessage(result['answer'].toString(), false));
        _isSending = false;
      });
    } catch (e) {
      if (!mounted) return;
      setState(() {
        _messages.add(_NovaMessage(
          'I could not reach the NOVA AI engine. ${e.toString().replaceFirst("Exception: ", "")}',
          false,
        ));
        _isSending = false;
      });
    }
    _scrollToBottom();
  }

  void _scrollToBottom() {
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (_scrollController.hasClients) {
        _scrollController.animateTo(
          _scrollController.position.maxScrollExtent,
          duration: const Duration(milliseconds: 250),
          curve: Curves.easeOut,
        );
      }
    });
  }

  void _usePrompt(String prompt) {
    _controller.text = prompt;
    _controller.selection = TextSelection.collapsed(offset: prompt.length);
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final isDark = theme.brightness == Brightness.dark;
    final accent = theme.colorScheme.secondary;

    return Scaffold(
      appBar: AppBar(
        title: Row(
          children: [
            Container(
              width: 36,
              height: 36,
              decoration: BoxDecoration(
                color: theme.colorScheme.primary.withValues(alpha: 0.16),
                borderRadius: BorderRadius.circular(12),
                border: Border.all(color: accent.withValues(alpha: 0.55)),
              ),
              child: Icon(Icons.auto_awesome_rounded,
                  color: accent, size: 20),
            ),
            const SizedBox(width: 10),
            const Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text('NOVA AI', style: TextStyle(fontSize: 16)),
                Text('YOUR SCHOOL AI ASSISTANT',
                    style: TextStyle(fontSize: 8, letterSpacing: 1.1)),
              ],
            ),
          ],
        ),
      ),
      body: Column(
        children: [
          Expanded(
            child: _messages.isEmpty
                ? ListView(
                    padding: const EdgeInsets.fromLTRB(20, 28, 20, 20),
                    children: [
                      const SizedBox(height: 20),
                      Center(
                        child: Container(
                          width: 86,
                          height: 86,
                          decoration: BoxDecoration(
                            shape: BoxShape.circle,
                            color: theme.colorScheme.primary.withValues(alpha: 0.13),
                            border: Border.all(color: accent, width: 1.4),
                            boxShadow: isDark
                                ? [BoxShadow(color: accent.withValues(alpha: 0.16), blurRadius: 28)]
                                : [],
                          ),
                          child: Icon(Icons.auto_awesome_rounded,
                              size: 43, color: accent),
                        ),
                      ),
                      const SizedBox(height: 22),
                      const Center(
                        child: Text('Hello! I’m NOVA.',
                            style: TextStyle(fontSize: 25, fontWeight: FontWeight.w900)),
                      ),
                      const SizedBox(height: 8),
                      Text(
                        'Your intelligent school companion. Ask questions, explore ideas, and get help with learning.',
                        textAlign: TextAlign.center,
                        style: theme.textTheme.bodyMedium?.copyWith(height: 1.5),
                      ),
                      const SizedBox(height: 24),
                      Text('TRY ASKING',
                          style: TextStyle(color: accent, fontSize: 10,
                              fontWeight: FontWeight.w900, letterSpacing: 1.5)),
                      const SizedBox(height: 10),
                      _promptCard(context, Icons.menu_book_rounded,
                          'Explain a science topic', 'Help me understand photosynthesis.'),
                      _promptCard(context, Icons.calculate_rounded,
                          'Help me with mathematics', 'Explain how to solve a quadratic equation.'),
                      _promptCard(context, Icons.lightbulb_outline_rounded,
                          'Give me a study plan', 'Create a study plan for my next term test.'),
                      const SizedBox(height: 14),
                      Container(
                        padding: const EdgeInsets.all(12),
                        decoration: BoxDecoration(
                          color: theme.colorScheme.primary.withValues(alpha: 0.08),
                          borderRadius: BorderRadius.circular(13),
                          border: Border.all(color: theme.dividerColor),
                        ),
                        child: Row(
                          children: [
                            Icon(Icons.info_outline_rounded, color: accent, size: 18),
                            const SizedBox(width: 9),
                            const Expanded(
                              child: Text('NOVA's AI service is being prepared. Chat will work after the backend is deployed.',
                                  style: TextStyle(fontSize: 11)),
                            ),
                          ],
                        ),
                      ),
                    ],
                  )
                : ListView.builder(
                    controller: _scrollController,
                    padding: const EdgeInsets.all(16),
                    itemCount: _messages.length + (_isSending ? 1 : 0),
                    itemBuilder: (context, index) {
                      if (_isSending && index == _messages.length) {
                        return const Align(
                          alignment: Alignment.centerLeft,
                          child: Padding(
                            padding: EdgeInsets.only(bottom: 14, left: 8),
                            child: Row(
                              mainAxisSize: MainAxisSize.min,
                              children: [
                                SizedBox(width: 15, height: 15,
                                  child: CircularProgressIndicator(strokeWidth: 2)),
                                SizedBox(width: 10),
                                Text('NOVA is thinking...', style: TextStyle(fontSize: 12)),
                              ],
                            ),
                          ),
                        );
                      }
                      final item = _messages[index];
                      return Align(
                        alignment: item.isUser
                            ? Alignment.centerRight
                            : Alignment.centerLeft,
                        child: Container(
                          constraints: BoxConstraints(
                              maxWidth: MediaQuery.of(context).size.width * 0.84),
                          margin: const EdgeInsets.only(bottom: 12),
                          padding: const EdgeInsets.all(14),
                          decoration: BoxDecoration(
                            color: item.isUser
                                ? theme.colorScheme.primary.withValues(alpha: 0.18)
                                : theme.cardColor,
                            borderRadius: BorderRadius.circular(17),
                            border: Border.all(color: theme.dividerColor),
                          ),
                          child: Text(item.text,
                              style: const TextStyle(fontSize: 13, height: 1.45)),
                        ),
                      );
                    },
                  ),
          ),
          SafeArea(
            top: false,
            child: Container(
              padding: const EdgeInsets.fromLTRB(12, 10, 12, 12),
              decoration: BoxDecoration(
                color: theme.scaffoldBackgroundColor,
                border: Border(top: BorderSide(color: theme.dividerColor)),
              ),
              child: Row(
                children: [
                  Expanded(
                    child: TextField(
                      controller: _controller,
                      enabled: !_isSending,
                      minLines: 1,
                      maxLines: 4,
                      textInputAction: TextInputAction.send,
                      onSubmitted: (_) => _sendMessage(),
                      decoration: InputDecoration(
                        hintText: 'Message NOVA...',
                        filled: true,
                        fillColor: theme.cardColor,
                        contentPadding: const EdgeInsets.symmetric(
                            horizontal: 16, vertical: 13),
                        border: OutlineInputBorder(
                          borderRadius: BorderRadius.circular(18),
                          borderSide: BorderSide(color: theme.dividerColor),
                        ),
                        enabledBorder: OutlineInputBorder(
                          borderRadius: BorderRadius.circular(18),
                          borderSide: BorderSide(color: theme.dividerColor),
                        ),
                      ),
                    ),
                  ),
                  const SizedBox(width: 8),
                  IconButton.filled(
                    onPressed: _isSending ? null : _sendMessage,
                    tooltip: 'Send message',
                    icon: const Icon(Icons.arrow_upward_rounded),
                  ),
                ],
              ),
            ),
          ),
        ],
      ),
    );
  }

  Widget _promptCard(BuildContext context, IconData icon,
      String title, String prompt) {
    final theme = Theme.of(context);
    return Card(
      child: InkWell(
        borderRadius: BorderRadius.circular(16),
        onTap: () => _usePrompt(prompt),
        child: Padding(
          padding: const EdgeInsets.all(13),
          child: Row(
            children: [
              Icon(icon, color: theme.colorScheme.secondary),
              const SizedBox(width: 12),
              Expanded(
                child: Text(title,
                    style: const TextStyle(fontSize: 13, fontWeight: FontWeight.w700)),
              ),
              const Icon(Icons.arrow_forward_ios_rounded, size: 12),
            ],
          ),
        ),
      ),
    );
  }
}

class _NovaMessage {
  const _NovaMessage(this.text, this.isUser);
  final String text;
  final bool isUser;
}
