import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import 'package:sentinel/controllers/dashboard_controller.dart';
import 'package:sentinel/core/theme/app_colors.dart';
import 'package:sentinel/core/theme/app_text.dart';
import 'package:sentinel/models/dashboard_data.dart';
import 'package:sentinel/views/widgets/panel.dart';

Color severityColor(String s) => switch (s.toUpperCase()) {
      'CRITICAL' => AppColors.danger,
      'HIGH' => const Color(0xFFF97316),
      'MEDIUM' => AppColors.warning,
      _ => AppColors.info,
    };

class IncidentsCard extends ConsumerWidget {
  const IncidentsCard({super.key});

  void _open(BuildContext context, Incident i) {
    context.go('/threat-explorer');
  }

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final incidents = ref.watch(dashboardProvider.select((d) => d.incidents));
    return Panel(
      title: 'Recent Security Incidents',
      subtitle: 'Tap any incident to inspect forensics and AI predictions',
      trailing: OutlinedButton(
        onPressed: () => context.go('/threat-explorer'),
        style: OutlinedButton.styleFrom(
          padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 8),
          side: BorderSide(color: AppColors.primary.withOpacity(0.5)),
          foregroundColor: AppColors.primary,
          minimumSize: Size.zero,
          tapTargetSize: MaterialTapTargetSize.shrinkWrap,
        ),
        child: Text('Open Threat Explorer →',
            style: mono(size: 11, color: AppColors.primary)),
      ),
      child: LayoutBuilder(
        builder: (context, c) =>
            c.maxWidth < 560 ? _cards(context, incidents) : _table(context, incidents),
      ),
    );
  }

  Widget _sev(String s) {
    final col = severityColor(s);
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 3),
      decoration: BoxDecoration(
        color: col.withOpacity(0.15),
        borderRadius: BorderRadius.circular(4),
        border: Border.all(color: col.withOpacity(0.35)),
      ),
      child: Text(s, style: mono(size: 10, weight: FontWeight.w700, color: col)),
    );
  }

  Widget _table(BuildContext context, List<Incident> incidents) {
    final h = mono(size: 11, weight: FontWeight.w700);
    return Column(children: [
      Row(children: [
        SizedBox(width: 58, child: Text('ID', style: h)),
        Expanded(flex: 5, child: Text('Incident Vector', style: h)),
        Expanded(flex: 3, child: Text('Target Host', style: h)),
        SizedBox(width: 96, child: Text('Severity', style: h)),
        SizedBox(width: 44, child: Text('Score', textAlign: TextAlign.right, style: h)),
      ]),
      const SizedBox(height: 6),
      for (final i in incidents)
        InkWell(
          onTap: () => _open(context, i),
          child: Container(
            padding: const EdgeInsets.symmetric(vertical: 10),
            decoration: const BoxDecoration(
                border: Border(top: BorderSide(color: AppColors.border))),
            child: Row(children: [
              SizedBox(
                  width: 58,
                  child: Text(i.id,
                      style: mono(size: 11.5, weight: FontWeight.w700, color: AppColors.info))),
              Expanded(
                  flex: 5,
                  child: Text(i.title,
                      overflow: TextOverflow.ellipsis,
                      style: const TextStyle(fontSize: 12.5, fontWeight: FontWeight.w600))),
              Expanded(
                  flex: 3,
                  child: Text(i.host,
                      style: mono(size: 11, color: AppColors.textSecondary))),
              SizedBox(width: 96, child: Align(alignment: Alignment.centerLeft, child: _sev(i.severity))),
              SizedBox(
                  width: 44,
                  child: Text('${i.score}%',
                      textAlign: TextAlign.right,
                      style: mono(size: 11.5, weight: FontWeight.w700, color: severityColor(i.severity)))),
            ]),
          ),
        ),
    ]);
  }

  Widget _cards(BuildContext context, List<Incident> incidents) {
    return Column(children: [
      for (final i in incidents)
        InkWell(
          onTap: () => _open(context, i),
          child: Container(
            margin: const EdgeInsets.only(bottom: 8),
            padding: const EdgeInsets.all(10),
            decoration: BoxDecoration(
              color: AppColors.background,
              borderRadius: BorderRadius.circular(6),
              border: Border.all(color: AppColors.border),
            ),
            child: Row(children: [
              Text(i.id, style: mono(size: 12, weight: FontWeight.w700, color: AppColors.info)),
              const SizedBox(width: 10),
              Expanded(
                child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                  Text(i.title, style: const TextStyle(fontWeight: FontWeight.w600, fontSize: 12)),
                  Text(i.host, style: mono(size: 10.5, color: AppColors.textSecondary)),
                ]),
              ),
              _sev(i.severity),
            ]),
          ),
        ),
    ]);
  }
}
