import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../../core/errors/error_mapper.dart';
import '../../../../core/theme/app_colors.dart';
import '../../../../core/theme/app_spacing.dart';
import '../../../../core/widgets/common_widgets.dart';
import '../../../profile/presentation/consent_dialog.dart';
import '../../../resume/domain/resume.dart';
import '../../domain/ai_models.dart';
import '../ai_providers.dart';
import '../resume_selector.dart';

const _suggestions = [
  'How can I make my summary stronger?',
  'What should I do if I have no work experience?',
  'How do I explain a gap in my resume?',
  'How should I prepare for applying to a new field?',
];

/// Career assistant chat. Messages live only in memory and are never saved.
class ChatScreen extends ConsumerStatefulWidget {
  const ChatScreen({super.key, this.resumeId});

  final String? resumeId;

  @override
  ConsumerState<ChatScreen> createState() => _ChatScreenState();
}

class _ChatScreenState extends ConsumerState<ChatScreen> {
  final _input = TextEditingController();
  final _scroll = ScrollController();
  final List<ChatMessage> _messages = [];
  bool _sending = false;
  bool _useResume = false;
  bool _lastWasDemo = false;
  String? _error;
  Resume? _resume;

  @override
  void initState() {
    super.initState();
    _useResume = widget.resumeId != null;
  }

  @override
  void dispose() {
    _input.dispose();
    _scroll.dispose();
    super.dispose();
  }

  void _scrollToEnd() {
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (_scroll.hasClients) {
        _scroll.animateTo(
          _scroll.position.maxScrollExtent,
          duration: const Duration(milliseconds: 250),
          curve: Curves.easeOut,
        );
      }
    });
  }

  Future<void> _send([String? preset]) async {
    final text = (preset ?? _input.text).trim();
    if (text.isEmpty || _sending) return;
    if (!await ensureAiConsent(context, ref)) return;
    if (!mounted) return;

    setState(() {
      _messages.add(ChatMessage(role: 'user', text: text));
      _input.clear();
      _sending = true;
      _error = null;
    });
    _scrollToEnd();

    try {
      final resumeText = (_useResume && _resume != null && !_resume!.content.isBlank)
          ? _resume!.content.toPlainText()
          : '';
      final res = await ref.read(aiRepositoryProvider).chat(
            messages: List.of(_messages),
            resumeText: resumeText,
          );
      if (!mounted) return;
      setState(() {
        _messages.add(ChatMessage(role: 'assistant', text: res.data));
        _lastWasDemo = res.mock;
      });
    } catch (e) {
      if (mounted) setState(() => _error = toFailure(e).message);
    } finally {
      if (mounted) setState(() => _sending = false);
      _scrollToEnd();
    }
  }

  void _clear() => setState(() {
        _messages.clear();
        _error = null;
        _lastWasDemo = false;
      });

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    return Scaffold(
      appBar: AppBar(
        title: const Text('Career Assistant'),
        actions: [
          IconButton(
            tooltip: 'Clear conversation',
            icon: const Icon(Icons.delete_sweep_outlined),
            onPressed: _messages.isEmpty ? null : _clear,
          ),
        ],
      ),
      body: SafeArea(
        child: Column(
          children: [
            Padding(
              padding: const EdgeInsets.fromLTRB(AppSpacing.lg, 0, AppSpacing.lg, AppSpacing.sm),
              child: Column(
                children: [
                  SwitchListTile(
                    contentPadding: EdgeInsets.zero,
                    title: const Text('Use my resume as context'),
                    subtitle: const Text('Sends your resume text with each message.'),
                    value: _useResume,
                    onChanged: (v) => setState(() => _useResume = v),
                  ),
                  if (_useResume)
                    ResumeSelector(initialResumeId: widget.resumeId, onChanged: (r) => _resume = r),
                  if (_lastWasDemo) ...[AppSpacing.gapSm, const DemoBanner()],
                ],
              ),
            ),
            Expanded(
              child: _messages.isEmpty
                  ? ListView(
                      padding: AppSpacing.screen,
                      children: [
                        Text('Ask me anything about your resume or career.',
                            style: theme.textTheme.titleMedium),
                        AppSpacing.gapSm,
                        Text('Messages are not saved. AI answers can be wrong.',
                            style: theme.textTheme.bodySmall),
                        AppSpacing.gapLg,
                        for (final s in _suggestions)
                          Padding(
                            padding: const EdgeInsets.only(bottom: AppSpacing.sm),
                            child: ActionChip(
                              label: Text(s),
                              onPressed: () => _send(s),
                            ),
                          ),
                      ],
                    )
                  : ListView.builder(
                      controller: _scroll,
                      padding: AppSpacing.screen,
                      itemCount: _messages.length + (_sending ? 1 : 0),
                      itemBuilder: (context, i) {
                        if (i == _messages.length) return const _TypingBubble();
                        return _Bubble(message: _messages[i]);
                      },
                    ),
            ),
            if (_error != null)
              Padding(
                padding: const EdgeInsets.symmetric(horizontal: AppSpacing.lg),
                child: NoticeBanner(
                  icon: Icons.error_outline,
                  message: _error!,
                  background: AppColors.dangerSoft,
                  foreground: AppColors.danger,
                ),
              ),
            Padding(
              padding: const EdgeInsets.all(AppSpacing.md),
              child: Row(
                crossAxisAlignment: CrossAxisAlignment.end,
                children: [
                  Expanded(
                    child: TextField(
                      controller: _input,
                      minLines: 1,
                      maxLines: 4,
                      textInputAction: TextInputAction.send,
                      inputFormatters: [LengthLimitingTextInputFormatter(1000)],
                      onSubmitted: (_) => _send(),
                      decoration: const InputDecoration(hintText: 'Type your question…'),
                    ),
                  ),
                  const SizedBox(width: AppSpacing.sm),
                  IconButton.filled(
                    tooltip: 'Send',
                    style: IconButton.styleFrom(backgroundColor: AppColors.navy),
                    onPressed: _sending ? null : _send,
                    icon: const Icon(Icons.send),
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

class _Bubble extends StatelessWidget {
  const _Bubble({required this.message});

  final ChatMessage message;

  @override
  Widget build(BuildContext context) {
    final user = message.isUser;
    return Align(
      alignment: user ? Alignment.centerRight : Alignment.centerLeft,
      child: Container(
        constraints: BoxConstraints(maxWidth: MediaQuery.of(context).size.width * 0.82),
        margin: const EdgeInsets.only(bottom: AppSpacing.md),
        padding: const EdgeInsets.all(AppSpacing.md),
        decoration: BoxDecoration(
          color: user ? AppColors.navy : AppColors.surface,
          borderRadius: BorderRadius.only(
            topLeft: const Radius.circular(20),
            topRight: const Radius.circular(20),
            bottomLeft: Radius.circular(user ? 20 : 6),
            bottomRight: Radius.circular(user ? 6 : 20),
          ),
          border: user ? null : Border.all(color: AppColors.border),
        ),
        child: SelectableText(
          message.text,
          style: TextStyle(color: user ? Colors.white : AppColors.text, height: 1.4),
        ),
      ),
    );
  }
}

class _TypingBubble extends StatelessWidget {
  const _TypingBubble();

  @override
  Widget build(BuildContext context) {
    return const Align(
      alignment: Alignment.centerLeft,
      child: Padding(
        padding: EdgeInsets.only(bottom: AppSpacing.md),
        child: SizedBox(width: 24, height: 24, child: CircularProgressIndicator(strokeWidth: 2.5)),
      ),
    );
  }
}
