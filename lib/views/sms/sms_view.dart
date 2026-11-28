import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import 'package:sentinel/controllers/sms_controller.dart';
import 'package:sentinel/core/theme/app_colors.dart';
import 'package:sentinel/core/theme/app_text.dart';
import 'package:sentinel/models/sms.dart';
import 'package:sentinel/views/widgets/page_scaffold.dart';
import 'package:sentinel/views/widgets/scroll_table.dart';
import 'package:sentinel/views/widgets/sentinel_card.dart';
import 'package:sentinel/views/widgets/status_badge.dart';

class SmsView extends ConsumerStatefulWidget {
  const SmsView({super.key});

  @override
  ConsumerState<SmsView> createState() => _SmsViewState();
}

class _SmsViewState extends ConsumerState<SmsView> {
  late final TextEditingController _template;

  @override
  void initState() {
    super.initState();
    _template = TextEditingController(text: ref.read(smsProvider).template);
  }

  @override
  void dispose() {
    _template.dispose();
    super.dispose();
  }

  Future<void> _addRecipient() async {
    final name = TextEditingController();
    final phone = TextEditingController();
    final ok = await showDialog<bool>(
      context: context,
      builder: (ctx) => AlertDialog(
        title: const Text('Add recipient'),
        content: Column(mainAxisSize: MainAxisSize.min, children: [
          TextField(controller: name, decoration: const InputDecoration(hintText: 'Name')),
          const SizedBox(height: 10),
          TextField(
              controller: phone,
              keyboardType: TextInputType.phone,
              decoration: const InputDecoration(hintText: 'Phone (+216 …)')),
        ]),
        actions: [
          TextButton(onPressed: () => Navigator.pop(ctx, false), child: const Text('Cancel')),
          FilledButton(onPressed: () => Navigator.pop(ctx, true), child: const Text('Add')),
        ],
      ),
    );
    if (ok == true) {
      ref.read(smsProvider.notifier).addRecipient(name.text, phone.text);
    }
    name.dispose();
    phone.dispose();
  }

  void _sendTest() {
    ref.read(smsProvider.notifier).sendTest();
    ScaffoldMessenger.of(context).showSnackBar(const SnackBar(
        content: Text('Test SMS dispatched via Sentinel Free Gateway (Zero cost).'),
        behavior: SnackBarBehavior.floating));
  }

  @override
  Widget build(BuildContext context) {
    final sms = ref.watch(smsProvider);
    final controller = ref.read(smsProvider.notifier);

    final rules = SentinelCard(
      title: 'Alert rules',
      child: Column(children: [
        for (final l in smsSeverities)
          SwitchListTile(
            contentPadding: EdgeInsets.zero,
            dense: true,
            title: Text('Send SMS for $l alerts'),
            value: sms.rules[l]!,
            onChanged: (v) => controller.setRule(l, v),
          ),
      ]),
    );

    final template = SentinelCard(
      title: 'Message template',
      trailing: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          _LanguageChip(
            label: 'FR',
            selected: sms.selectedLanguage == 'FR',
            onTap: () {
              controller.setLanguage('FR');
              _template.text = ref.read(smsProvider).template;
            },
          ),
          const SizedBox(width: 6),
          _LanguageChip(
            label: 'عربي (AR)',
            selected: sms.selectedLanguage == 'AR',
            onTap: () {
              controller.setLanguage('AR');
              _template.text = ref.read(smsProvider).template;
            },
          ),
          const SizedBox(width: 6),
          _LanguageChip(
            label: 'EN',
            selected: sms.selectedLanguage == 'EN',
            onTap: () {
              controller.setLanguage('EN');
              _template.text = ref.read(smsProvider).template;
            },
          ),
        ],
      ),
      child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
        TextField(
          controller: _template,
          maxLines: 3,
          style: mono(size: 12),
          onChanged: controller.setTemplate,
        ),
        const SizedBox(height: 10),
        Text('Variables: {severity} {class} {host} {confidence} {id}',
            style: mono(size: 10.5, color: AppColors.textMuted)),
        const SizedBox(height: 12),
        Container(
          width: double.infinity,
          padding: const EdgeInsets.all(12),
          decoration: BoxDecoration(
            color: AppColors.background,
            borderRadius: BorderRadius.circular(8),
            border: Border.all(color: AppColors.border),
          ),
          child: Text(sms.preview, style: const TextStyle(fontSize: 13, height: 1.4)),
        ),
        const SizedBox(height: 12),
        FilledButton.icon(
          onPressed: _sendTest,
          icon: const Icon(Icons.send, size: 16),
          label: const Text('Send test SMS (+216) (Free)'),
        ),
      ]),
    );

    final recipients = SentinelCard(
      title: 'Recipients',
      trailing: TextButton.icon(
          onPressed: _addRecipient, icon: const Icon(Icons.add, size: 16), label: const Text('Add')),
      child: Column(children: [
        for (var i = 0; i < sms.recipients.length; i++)
          ListTile(
            contentPadding: EdgeInsets.zero,
            dense: true,
            title: Text(sms.recipients[i].name),
            subtitle: Text(sms.recipients[i].phone, style: mono(size: 11, color: AppColors.textSecondary)),
            trailing: Row(mainAxisSize: MainAxisSize.min, children: [
              DropdownButton<String>(
                value: sms.recipients[i].minSeverity,
                underline: const SizedBox.shrink(),
                items: [for (final l in smsSeverities) DropdownMenuItem(value: l, child: Text('≥ $l', style: const TextStyle(fontSize: 12.5)))],
                onChanged: (v) => controller.setRecipientSeverity(i, v ?? 'High'),
              ),
              IconButton(
                  onPressed: () => controller.removeRecipient(i),
                  icon: const Icon(Icons.close, size: 17)),
            ]),
          ),
      ]),
    );

    final log = SentinelCard(
      title: 'Delivery log (Free Gateway)',
      child: ScrollTable(
        columns: const ['Time', 'To', 'Language', 'Message', 'Status'],
        rows: [
          for (final e in sms.log)
            [
              Text(e.time, style: mono(size: 11.5)),
              Text(e.to, style: const TextStyle(fontSize: 13, fontWeight: FontWeight.w500)),
              Container(
                padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 2),
                decoration: BoxDecoration(
                  color: AppColors.background,
                  borderRadius: BorderRadius.circular(4),
                  border: Border.all(color: AppColors.border),
                ),
                child: Text(e.language, style: mono(size: 10, weight: FontWeight.w700)),
              ),
              ConstrainedBox(
                  constraints: const BoxConstraints(maxWidth: 360),
                  child: Text(e.text, maxLines: 2, overflow: TextOverflow.ellipsis, style: const TextStyle(fontSize: 12.5))),
              StatusBadge(e.status, color: _statusColor(e.status)),
            ],
        ],
      ),
    );

    return PageScaffold(
      title: 'SMS Notifications',
      subtitle: 'Free built-in SMS gateway & notifications for Tunisian numbers (+216).',
      children: [
        const NoticeBar('Zero-Cost SMS: Free built-in local gateway active for Tunisian numbers (+216). No paid API keys or subscriptions required.'),
        LayoutBuilder(builder: (context, c) {
          if (c.maxWidth < 900) {
            return Column(children: [rules, const SizedBox(height: 16), template, const SizedBox(height: 16), recipients]);
          }
          return Row(crossAxisAlignment: CrossAxisAlignment.start, children: [
            Expanded(flex: 5, child: Column(children: [rules, const SizedBox(height: 16), recipients])),
            const SizedBox(width: 16),
            Expanded(flex: 6, child: template),
          ]);
        }),
        const SizedBox(height: 16),
        log,
      ],
    );
  }

  static Color _statusColor(String status) {
    final lower = status.toLowerCase();
    if (lower.contains('failed') || lower.contains('échec')) {
      return AppColors.danger;
    }
    if (lower.contains('pending') || lower.contains('sending')) {
      return AppColors.warning;
    }
    if (lower.contains('delivered') || lower.contains('sent')) {
      return AppColors.success;
    }
    return AppColors.info;
  }
}

class _LanguageChip extends StatelessWidget {
  const _LanguageChip({
    required this.label,
    required this.selected,
    required this.onTap,
  });

  final String label;
  final bool selected;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    return InkWell(
      onTap: onTap,
      borderRadius: BorderRadius.circular(6),
      child: Container(
        padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
        decoration: BoxDecoration(
          color: selected ? AppColors.primary.withOpacity(0.15) : AppColors.background,
          borderRadius: BorderRadius.circular(6),
          border: Border.all(
            color: selected ? AppColors.primary : AppColors.border,
          ),
        ),
        child: Text(
          label,
          style: TextStyle(
            fontSize: 11.5,
            fontWeight: selected ? FontWeight.w700 : FontWeight.w500,
            color: selected ? AppColors.primary : AppColors.textSecondary,
          ),
        ),
      ),
    );
  }
}
