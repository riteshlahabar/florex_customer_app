import 'dart:convert';

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../../core/error/failure.dart';
import '../../../../core/presentation/widgets/florex_buttons.dart';
import '../../../../core/presentation/widgets/florex_field.dart';
import '../../../../core/presentation/widgets/florex_form.dart';
import '../../../../core/presentation/widgets/notice_strip.dart';
import '../../../../core/presentation/widgets/panels.dart';
import '../../../../core/theme/app_colors.dart';
import '../../../../core/theme/app_dimens.dart';
import '../../../../core/theme/app_text_styles.dart';
import '../../../app/presentation/app_providers.dart';
import '../../../content/domain/content_models.dart';
import '../../../content/presentation/content_providers.dart';

/// The enquiry form.
///
/// The topics are the admin-editable `contact.topics` setting from bootstrap -
/// the server refuses anything else - so the list is read rather than
/// hard-coded here.
class ContactForm extends ConsumerStatefulWidget {
  const ContactForm({super.key});

  @override
  ConsumerState<ContactForm> createState() => _ContactFormState();
}

class _ContactFormState extends ConsumerState<ContactForm> {
  final _form = GlobalKey<FlorexFormState>();
  final _name = TextEditingController();
  final _contact = TextEditingController();
  final _orderNumber = TextEditingController();
  final _message = TextEditingController();

  String? _topic;
  bool _isSending = false;
  Failure? _failure;

  @override
  void dispose() {
    for (final controller in [_name, _contact, _orderNumber, _message]) {
      controller.dispose();
    }
    super.dispose();
  }

  String? _fieldError(String field) =>
      _failure is ValidationFailure ? (_failure! as ValidationFailure).firstErrorFor(field) : null;

  Future<void> _send(List<String> topics) async {
    setState(() => _failure = null);
    if (!_form.currentState!.validateAndReveal()) return;

    final topic = _topic ?? topics.firstOrNull;
    if (topic == null) {
      setState(() => _failure = const ValidationFailure('Please choose a topic.'));
      return;
    }

    setState(() => _isSending = true);
    final failure = await ref.read(contactViewModelProvider.notifier).send(
          ContactMessage(
            name: _name.text,
            contact: _contact.text,
            topic: topic,
            message: _message.text,
            orderNumber: _orderNumber.text,
          ),
        );
    if (!mounted) return;
    setState(() {
      _isSending = false;
      _failure = failure;
    });

    if (failure == null) {
      _form.currentState!.reset();
      for (final controller in [_name, _contact, _orderNumber, _message]) {
        controller.clear();
      }
    } else if (failure is ValidationFailure) {
      _form.currentState!.validateAndReveal();
    }
  }

  @override
  Widget build(BuildContext context) {
    final thanks = ref.watch(contactViewModelProvider);
    final topics = _topics(ref.watch(bootstrapProvider).value?.settings);

    if (thanks != null) {
      return TintedPanel(
        color: const Color(0xFFEFF7EB),
        padding: const EdgeInsets.all(15),
        child: Row(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            const Icon(Icons.check_circle_outline, size: 17, color: AppColors.green),
            const SizedBox(width: AppDimens.gapSm),
            Expanded(
              child: Text(
                thanks,
                style: AppText.caption.copyWith(color: AppColors.green),
              ),
            ),
          ],
        ),
      );
    }

    return FlorexCard(
      padding: const EdgeInsets.all(15),
      child: FlorexForm(
        key: _form,
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Text('Send an enquiry', style: AppText.h4.copyWith(fontSize: 17)),
            const SizedBox(height: AppDimens.gapMd),
            if (NoticeStrip.forFailure(_failure is ValidationFailure ? null : _failure)
                case final Widget notice)
              notice,
            FlorexField(
              label: 'Your name',
              controller: _name,
              isRequired: true,
              hint: 'Enter your name',
              serverError: _fieldError('name'),
              textInputAction: TextInputAction.next,
            ),
            FlorexField(
              label: 'Email or mobile',
              controller: _contact,
              isRequired: true,
              hint: 'How can we reach you?',
              serverError: _fieldError('contact'),
              textInputAction: TextInputAction.next,
            ),
            _TopicField(
              topics: topics,
              selected: _topic ?? topics.firstOrNull,
              error: _fieldError('topic'),
              onChanged: (topic) => setState(() => _topic = topic),
            ),
            FlorexField(
              label: 'Order reference (optional)',
              controller: _orderNumber,
              hint: 'If your question is about an order',
              serverError: _fieldError('order_number'),
              textInputAction: TextInputAction.next,
            ),
            FlorexField(
              label: 'Message',
              controller: _message,
              isRequired: true,
              hint: 'Write your message',
              maxLines: 4,
              serverError: _fieldError('message'),
              validator: (value) =>
                  value.length < 10 ? 'Please tell us a little more (10 characters or so).' : null,
            ),
            PrimaryButton(
              label: 'Send enquiry',
              height: 45,
              isBusy: _isSending,
              onPressed: () => _send(topics),
            ),
          ],
        ),
      ),
    );
  }

  /// `contact.topics` arrives either as a list or as a JSON-encoded string,
  /// depending on how the setting was saved; both are accepted, and an
  /// unreadable value leaves the list empty rather than throwing.
  static List<String> _topics(Map<String, dynamic>? settings) {
    final raw = settings?['contact.topics'] ?? settings?['contact']?['topics'];
    if (raw is List) return raw.whereType<String>().toList(growable: false);
    if (raw is String) {
      try {
        final decoded = jsonDecode(raw);
        if (decoded is List) return decoded.whereType<String>().toList(growable: false);
      } on FormatException {
        return const [];
      }
    }
    return const [];
  }
}

class _TopicField extends StatelessWidget {
  const _TopicField({
    required this.topics,
    required this.selected,
    required this.error,
    required this.onChanged,
  });

  final List<String> topics;
  final String? selected;
  final String? error;
  final ValueChanged<String> onChanged;

  @override
  Widget build(BuildContext context) {
    if (topics.isEmpty) return const SizedBox.shrink();

    return Padding(
      padding: const EdgeInsets.only(bottom: 17),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text.rich(
            TextSpan(
              text: 'Subject',
              style: AppText.label,
              children: const [
                TextSpan(
                  text: ' *',
                  style: TextStyle(color: AppColors.danger, fontWeight: FontWeight.w700),
                ),
              ],
            ),
          ),
          const SizedBox(height: AppDimens.gapSm),
          DropdownButtonFormField<String>(
            initialValue: selected,
            onChanged: (topic) => topic == null ? null : onChanged(topic),
            isExpanded: true,
            style: AppText.input,
            decoration: InputDecoration(errorText: error),
            items: [
              for (final topic in topics)
                DropdownMenuItem(value: topic, child: Text(topic)),
            ],
          ),
        ],
      ),
    );
  }
}
