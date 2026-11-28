import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:lucide_icons_flutter/lucide_icons.dart';

import 'package:sentinel/core/theme/app_colors.dart';
import 'package:sentinel/core/theme/app_text.dart';
import 'package:sentinel/core/theme/class_colors.dart';
import 'package:sentinel/models/network_flow.dart';
import 'package:sentinel/models/nsl_kdd.dart';
import 'package:sentinel/services/native_sms_service.dart';
import 'package:sentinel/services/native_voice_service.dart';
import 'package:sentinel/views/widgets/status_badge.dart';

/// Modal bottom sheet providing deep investigation into a specific network flow,
/// showing dual AI model inferences, matched behavioral rules, explainability,
/// containment playbook, and raw NSL-KDD telemetry.
void showFlowDetailsSheet(BuildContext context, NetworkFlow flow) {
  showModalBottomSheet<void>(
    context: context,
    isScrollControlled: true,
    showDragHandle: true,
    backgroundColor: AppColors.surface,
    builder: (ctx) => FlowDetailsSheet(flow: flow),
  );
}

class FlowDetailsSheet extends StatelessWidget {
  const FlowDetailsSheet({super.key, required this.flow});

  final NetworkFlow flow;

  @override
  Widget build(BuildContext context) {
    final m1 = flow.model1Prediction;
    final m2 = flow.model2Prediction;

    return SafeArea(
      child: DraggableScrollableSheet(
        initialChildSize: 0.85,
        minChildSize: 0.5,
        maxChildSize: 0.95,
        expand: false,
        builder: (context, scrollController) => SingleChildScrollView(
          controller: scrollController,
          padding: const EdgeInsets.fromLTRB(24, 8, 24, 32),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              // Header
              Row(
                crossAxisAlignment: CrossAxisAlignment.center,
                children: [
                  Container(
                    padding: const EdgeInsets.all(10),
                    decoration: BoxDecoration(
                      color: flow.category.color.withOpacity(0.12),
                      borderRadius: BorderRadius.circular(10),
                      border: Border.all(color: flow.category.color.withOpacity(0.3)),
                    ),
                    child: Icon(
                      flow.category == TrafficCategory.malicious
                          ? LucideIcons.shieldAlert
                          : flow.category == TrafficCategory.suspicious
                              ? LucideIcons.triangleAlert
                              : LucideIcons.shieldCheck,
                      color: flow.category.color,
                      size: 24,
                    ),
                  ),
                  const SizedBox(width: 14),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Row(
                          children: [
                            Text(
                              'Flow #${flow.id}',
                              style: const TextStyle(fontSize: 18, fontWeight: FontWeight.w700),
                            ),
                            const SizedBox(width: 10),
                            StatusBadge(flow.category.label, color: flow.category.color),
                            const SizedBox(width: 8),
                            StatusBadge(flow.severity.label, color: flow.severity.color),
                          ],
                        ),
                        const SizedBox(height: 4),
                        Text(
                          '${flow.timestamp.toIso8601String().replaceAll('T', ' ').substring(0, 19)} · Source: ${flow.detectionSource}',
                          style: mono(size: 11, color: AppColors.textMuted),
                        ),
                      ],
                    ),
                  ),
                  IconButton(
                    tooltip: 'Copy Flow Summary',
                    icon: const Icon(LucideIcons.copy, size: 18),
                    onPressed: () {
                      final summary = 'Sentinel IDS Incident #${flow.id}\n'
                          'Category: ${flow.category.label} (${flow.severity.label})\n'
                          'Source: ${flow.sourceIp}:${flow.sourcePort} -> ${flow.destinationIp}:${flow.destinationPort}\n'
                          'Protocol: ${flow.protocol}/${flow.service} (${flow.flag})\n'
                          'Confidence: ${(flow.confidence * 100).toStringAsFixed(1)}%\n'
                          'Explanation: ${flow.explanation}\n';
                      Clipboard.setData(ClipboardData(text: summary));
                      ScaffoldMessenger.of(context).showSnackBar(
                        const SnackBar(
                          content: Text('Flow summary copied to clipboard'),
                          behavior: SnackBarBehavior.floating,
                        ),
                      );
                    },
                  ),
                ],
              ),
              const SizedBox(height: 20),

              // Telemetry Summary Card
              _buildSectionTitle('Network Telemetry Coordinates'),
              const SizedBox(height: 8),
              Container(
                padding: const EdgeInsets.all(14),
                decoration: BoxDecoration(
                  color: AppColors.background,
                  borderRadius: BorderRadius.circular(10),
                  border: Border.all(color: AppColors.border),
                ),
                child: Column(
                  children: [
                    Row(
                      children: [
                        Expanded(
                          child: _telemetryField(
                            'Source Endpoint',
                            '${flow.sourceIp}:${flow.sourcePort}',
                            LucideIcons.arrowUpRight,
                            AppColors.cyan,
                          ),
                        ),
                        const Icon(LucideIcons.arrowRight, size: 16, color: AppColors.textMuted),
                        Expanded(
                          child: _telemetryField(
                            'Destination Endpoint',
                            '${flow.destinationIp}:${flow.destinationPort}',
                            LucideIcons.arrowDownLeft,
                            AppColors.purple,
                          ),
                        ),
                      ],
                    ),
                    const Divider(height: 20, color: AppColors.border),
                    Row(
                      children: [
                        Expanded(child: _miniStat('Protocol', flow.protocol)),
                        Expanded(child: _miniStat('Service', flow.service)),
                        Expanded(child: _miniStat('Flag State', flow.flag)),
                        Expanded(child: _miniStat('Volume', '${flow.totalBytes} B')),
                        Expanded(child: _miniStat('Duration', '${flow.duration.toStringAsFixed(2)}s')),
                      ],
                    ),
                    if (flow.geoLocation != null) ...[
                      const Divider(height: 20, color: AppColors.border),
                      Row(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          const Icon(LucideIcons.globe, size: 16, color: AppColors.info),
                          const SizedBox(width: 8),
                          Expanded(
                            child: Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                Row(
                                  children: [
                                    Text(
                                      'Geographical Origin: ${flow.geoLocation!.locationDescription}',
                                      style: const TextStyle(fontSize: 12, fontWeight: FontWeight.w600),
                                    ),
                                    const Spacer(),
                                    Text(
                                      flow.geoLocation!.ipType.label,
                                      style: mono(size: 10.5, color: AppColors.cyan),
                                    ),
                                  ],
                                ),
                                if (flow.geoLocation!.hasCoordinates) ...[
                                  const SizedBox(height: 2),
                                  Text(
                                    'Lat/Lon: ${flow.geoLocation!.latitude?.toStringAsFixed(4)}, ${flow.geoLocation!.longitude?.toStringAsFixed(4)} · ASN: ${flow.geoLocation!.asn ?? "N/A"} (${flow.geoLocation!.isp ?? "Commercial/Transit"})',
                                    style: mono(size: 10, color: AppColors.textMuted),
                                  ),
                                ],
                              ],
                            ),
                          ),
                        ],
                      ),
                    ],
                  ],
                ),
              ),
              const SizedBox(height: 20),

              // Explainable Detection Reason
              _buildSectionTitle('Explainable Threat Assessment'),
              const SizedBox(height: 8),
              Container(
                width: double.infinity,
                padding: const EdgeInsets.all(14),
                decoration: BoxDecoration(
                  color: flow.category.color.withOpacity(0.08),
                  borderRadius: BorderRadius.circular(10),
                  border: Border.all(color: flow.category.color.withOpacity(0.25)),
                ),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Row(
                      children: [
                        Icon(LucideIcons.info, size: 16, color: flow.category.color),
                        const SizedBox(width: 8),
                        Text(
                          'Detection Rationale',
                          style: TextStyle(
                            fontSize: 13,
                            fontWeight: FontWeight.w600,
                            color: flow.category.color,
                          ),
                        ),
                        const Spacer(),
                        Text(
                          'Confidence: ${(flow.confidence * 100).toStringAsFixed(1)}%',
                          style: mono(size: 12, weight: FontWeight.w700, color: flow.category.color),
                        ),
                      ],
                    ),
                    const SizedBox(height: 8),
                    Text(
                      flow.explanation,
                      style: const TextStyle(fontSize: 13, height: 1.45, color: AppColors.textPrimary),
                    ),
                  ],
                ),
              ),
              const SizedBox(height: 20),

              // AI Inferences (Model 1 & Model 2)
              _buildSectionTitle('Supplied AI Models Inference'),
              const SizedBox(height: 8),
              Row(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  // Model 1: Logistic Regression
                  Expanded(
                    child: Container(
                      padding: const EdgeInsets.all(12),
                      decoration: BoxDecoration(
                        color: AppColors.background,
                        borderRadius: BorderRadius.circular(8),
                        border: Border.all(color: AppColors.border),
                      ),
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Row(
                            children: [
                              const Icon(LucideIcons.binary, size: 15, color: AppColors.cyan),
                              const SizedBox(width: 6),
                              const Text('Model 1: Logistic Reg.', style: TextStyle(fontWeight: FontWeight.w600, fontSize: 12)),
                            ],
                          ),
                          const SizedBox(height: 6),
                          Text('Binary Gatekeeper (C=100 L2)', style: mono(size: 10, color: AppColors.textMuted)),
                          const SizedBox(height: 8),
                          if (m1 != null) ...[
                            Row(
                              children: [
                                StatusBadge(
                                  m1.predictedClass,
                                  color: m1.predictedClass == 'Attack' ? AppColors.danger : AppColors.success,
                                ),
                                const Spacer(),
                                Text('${(m1.confidence * 100).toStringAsFixed(1)}%', style: mono(size: 11, weight: FontWeight.w700)),
                              ],
                            ),
                            const SizedBox(height: 6),
                            Text(m1.details, style: mono(size: 10, color: AppColors.textSecondary)),
                          ] else
                            const Text('No prediction', style: TextStyle(fontSize: 11, color: AppColors.textMuted)),
                        ],
                      ),
                    ),
                  ),
                  const SizedBox(width: 12),
                  // Model 2: Decision Tree Ensemble
                  Expanded(
                    child: Container(
                      padding: const EdgeInsets.all(12),
                      decoration: BoxDecoration(
                        color: AppColors.background,
                        borderRadius: BorderRadius.circular(8),
                        border: Border.all(color: AppColors.border),
                      ),
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Row(
                            children: [
                              const Icon(LucideIcons.gitFork, size: 15, color: AppColors.purple),
                              const SizedBox(width: 6),
                              const Text('Model 2: Tree Ensemble', style: TextStyle(fontWeight: FontWeight.w600, fontSize: 12)),
                            ],
                          ),
                          const SizedBox(height: 6),
                          Text('Multi-Class Classifier', style: mono(size: 10, color: AppColors.textMuted)),
                          const SizedBox(height: 8),
                          if (m2 != null) ...[
                            Row(
                              children: [
                                StatusBadge(
                                  m2.predictedClass,
                                  color: classColor(m2.predictedClass),
                                ),
                                const Spacer(),
                                Text('${(m2.confidence * 100).toStringAsFixed(1)}%', style: mono(size: 11, weight: FontWeight.w700)),
                              ],
                            ),
                            const SizedBox(height: 6),
                            Text(m2.details, style: mono(size: 10, color: AppColors.textSecondary)),
                            if (m2.classProbabilities.isNotEmpty) ...[
                              const SizedBox(height: 8),
                              for (final entry in m2.classProbabilities.entries)
                                Padding(
                                  padding: const EdgeInsets.symmetric(vertical: 2),
                                  child: Row(
                                    children: [
                                      SizedBox(width: 48, child: Text(entry.key, style: mono(size: 10))),
                                      Expanded(
                                        child: ClipRRect(
                                          borderRadius: BorderRadius.circular(2),
                                          child: LinearProgressIndicator(
                                            value: entry.value,
                                            backgroundColor: AppColors.border,
                                            color: classColor(entry.key),
                                            minHeight: 4,
                                          ),
                                        ),
                                      ),
                                      const SizedBox(width: 8),
                                      SizedBox(
                                        width: 38,
                                        child: Text(
                                          '${(entry.value * 100).toStringAsFixed(0)}%',
                                          textAlign: TextAlign.right,
                                          style: mono(size: 10, color: AppColors.textSecondary),
                                        ),
                                      ),
                                    ],
                                  ),
                                ),
                            ],
                          ] else
                            const Text('No prediction', style: TextStyle(fontSize: 11, color: AppColors.textMuted)),
                        ],
                      ),
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 20),

              // Deterministic Rule Matches
              if (flow.ruleMatches.isNotEmpty) ...[
                _buildSectionTitle('Deterministic Rule Engine Matches (${flow.ruleMatches.length})'),
                const SizedBox(height: 8),
                for (final rule in flow.ruleMatches)
                  Container(
                    margin: const EdgeInsets.only(bottom: 8),
                    padding: const EdgeInsets.all(12),
                    decoration: BoxDecoration(
                      color: AppColors.background,
                      borderRadius: BorderRadius.circular(8),
                      border: Border.all(color: rule.severity.color.withOpacity(0.4)),
                    ),
                    child: Row(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Icon(LucideIcons.shieldAlert, size: 16, color: rule.severity.color),
                        const SizedBox(width: 10),
                        Expanded(
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Row(
                                children: [
                                  Text(
                                    rule.name,
                                    style: const TextStyle(fontSize: 13, fontWeight: FontWeight.w600),
                                  ),
                                  const SizedBox(width: 8),
                                  Text('[${rule.ruleId}]', style: mono(size: 11, color: AppColors.textMuted)),
                                  const Spacer(),
                                  StatusBadge(rule.severity.label, color: rule.severity.color),
                                ],
                              ),
                              const SizedBox(height: 4),
                              Text(rule.rationale, style: const TextStyle(fontSize: 12, color: AppColors.textSecondary)),
                            ],
                          ),
                        ),
                      ],
                    ),
                  ),
                const SizedBox(height: 20),
              ],

              // Recommended Containment Actions & Response
              _buildSectionTitle('Incident Containment & Playbook'),
              const SizedBox(height: 8),
              Container(
                padding: const EdgeInsets.all(14),
                decoration: BoxDecoration(
                  color: AppColors.background,
                  borderRadius: BorderRadius.circular(10),
                  border: Border.all(color: AppColors.border),
                ),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    for (var i = 0; i < flow.recommendedActions.length; i++)
                      Padding(
                        padding: const EdgeInsets.symmetric(vertical: 4),
                        child: Row(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Container(
                              margin: const EdgeInsets.only(top: 2),
                              padding: const EdgeInsets.all(4),
                              decoration: BoxDecoration(
                                color: AppColors.primary.withOpacity(0.15),
                                shape: BoxShape.circle,
                              ),
                              child: Text(
                                '${i + 1}',
                                style: mono(size: 10, weight: FontWeight.w700, color: AppColors.primary),
                              ),
                            ),
                            const SizedBox(width: 10),
                            Expanded(
                              child: Text(
                                flow.recommendedActions[i],
                                style: const TextStyle(fontSize: 13, height: 1.4),
                              ),
                            ),
                          ],
                        ),
                      ),
                    const SizedBox(height: 14),
                    // Action Buttons (SMS and Native Phone Call)
                    Wrap(
                      spacing: 10,
                      runSpacing: 8,
                      children: [
                        FilledButton.icon(
                          onPressed: () {
                            final alertMsg = 'SENTINEL IDS ALERT #${flow.id}\n'
                                'Threat: ${flow.category.label.toUpperCase()} (${flow.severity.label})\n'
                                'Type: ${flow.attackType}\n'
                                'Host: ${flow.sourceIp} -> ${flow.destinationIp}\n'
                                'Action required immediately.';
                            NativeSmsService.instance.composeSms(
                              body: alertMsg,
                            );
                          },
                          icon: const Icon(LucideIcons.messageSquare, size: 15),
                          label: const Text('Dispatch SMS Alert'),
                          style: FilledButton.styleFrom(
                            backgroundColor: AppColors.primary,
                            padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 10),
                          ),
                        ),
                        OutlinedButton.icon(
                          onPressed: () {
                            NativeVoiceService.instance.openDialer();
                          },
                          icon: const Icon(LucideIcons.phoneCall, size: 15),
                          label: const Text('Call SOC Desk'),
                          style: OutlinedButton.styleFrom(
                            padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 10),
                          ),
                        ),
                        OutlinedButton.icon(
                          onPressed: () {
                            final voiceAlert = 'Attention SOC analyst. Incident #${flow.id} flagged as ${flow.category.label}. Attack signature ${flow.attackType} from host ${flow.sourceIp}.';
                            NativeVoiceService.instance.speak(voiceAlert);
                          },
                          icon: const Icon(LucideIcons.volume2, size: 15),
                          label: const Text('Announce Alert'),
                          style: OutlinedButton.styleFrom(
                            padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 10),
                          ),
                        ),
                      ],
                    ),
                  ],
                ),
              ),
              const SizedBox(height: 20),

              // Raw NSL-KDD Features
              if (flow.rawNslKdd.isNotEmpty) ...[
                _buildSectionTitle('Extracted NSL-KDD Telemetry Features (40 active dimensions)'),
                const SizedBox(height: 8),
                Wrap(
                  spacing: 8,
                  runSpacing: 8,
                  children: [
                    for (final featureName in nslKddFeatures)
                      if (nslKddIndex.containsKey(featureName) &&
                          nslKddIndex[featureName]! < flow.rawNslKdd.length)
                        _buildFeatureChip(
                          featureName,
                          flow.rawNslKdd[nslKddIndex[featureName]!],
                        ),
                  ],
                ),
              ],
            ],
          ),
        ),
      ),
    );
  }

  Widget _buildSectionTitle(String title) {
    return Text(
      title.toUpperCase(),
      style: mono(size: 11, weight: FontWeight.w700, spacing: 0.8, color: AppColors.textMuted),
    );
  }

  Widget _telemetryField(String label, String value, IconData icon, Color color) {
    return Row(
      children: [
        Icon(icon, size: 18, color: color),
        const SizedBox(width: 8),
        Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(label, style: mono(size: 10, color: AppColors.textMuted)),
            Text(value, style: mono(size: 12, weight: FontWeight.w700, color: AppColors.textPrimary)),
          ],
        ),
      ],
    );
  }

  Widget _miniStat(String label, String value) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(label, style: mono(size: 10, color: AppColors.textMuted)),
        const SizedBox(height: 2),
        Text(value, style: mono(size: 11, weight: FontWeight.w600)),
      ],
    );
  }

  Widget _buildFeatureChip(String key, String val) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 9, vertical: 5),
      decoration: BoxDecoration(
        color: AppColors.background,
        borderRadius: BorderRadius.circular(6),
        border: Border.all(color: AppColors.border),
      ),
      child: Text.rich(
        TextSpan(
          children: [
            TextSpan(text: '$key: ', style: mono(size: 10.5, color: AppColors.textMuted)),
            TextSpan(text: val, style: mono(size: 10.5, weight: FontWeight.w700, color: AppColors.textPrimary)),
          ],
        ),
      ),
    );
  }
}
