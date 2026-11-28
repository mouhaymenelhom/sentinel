import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:lucide_icons_flutter/lucide_icons.dart';

import 'package:sentinel/core/theme/app_colors.dart';
import 'package:sentinel/models/dashboard_data.dart';

/// Source of the Dashboard's data. Currently illustrative mock data; replace
/// the body with a call to the backend (and make this async) when it exists.
final dashboardProvider = Provider<DashboardData>((_) => _mockDashboard);

const _mockDashboard = DashboardData(
  kpis: [
    KpiMetric(
      label: 'New Alerts',
      value: '500',
      sub: '▲ 12% vs 24h',
      icon: LucideIcons.triangleAlert,
      accent: AppColors.primary,
      subColor: AppColors.danger,
      stats: [KpiStat('Network', '190'), KpiStat('Endpoint', '310')],
    ),
    KpiMetric(
      label: 'Protected Assets',
      value: '1,400',
      sub: '99.2% Online',
      icon: LucideIcons.monitor,
      accent: AppColors.info,
      subColor: AppColors.success,
      stats: [
        KpiStat('Active', '1,389', AppColors.success),
        KpiStat('Isolated', '11', AppColors.primary),
      ],
    ),
    KpiMetric(
      label: 'Vulnerabilities',
      value: '1,000',
      sub: '120 Critical',
      icon: LucideIcons.shield,
      accent: AppColors.danger,
      stats: [
        KpiStat('Patched', '84%', AppColors.success),
        KpiStat('Unpatched', '160', AppColors.danger),
      ],
    ),
    KpiMetric(
      label: 'Security Events',
      value: '100,420',
      sub: 'SIEM Live',
      icon: LucideIcons.activity,
      accent: AppColors.cyan,
      stats: [
        KpiStat('SIEM Rules', '3,420'),
        KpiStat('ML Flagged', '84', AppColors.primary),
      ],
    ),
    KpiMetric(
      label: 'System Health',
      value: '99.94%',
      sub: 'Optimal',
      valueColor: AppColors.success,
      icon: LucideIcons.circleCheck,
      accent: AppColors.success,
      stats: [
        KpiStat('Blocked', '486', AppColors.cyan),
        KpiStat('Quarantined', '14', AppColors.primary),
      ],
    ),
  ],
  trends: AlertTrends(
    critical: [90, 110, 150, 220, 190, 150, 130, 160, 150],
    high: [130, 260, 470, 420, 260, 200, 300, 380, 370],
    medium: [120, 150, 200, 300, 340, 270, 260, 300, 330],
    xLabels: {0: '00:00', 2: '06:00', 4: '12:00', 6: '18:00', 8: 'NOW'},
  ),
  triage: TriageMatrixData([
    ('< 1 Hour', [142, 88, 54, 12, 210]),
    ('1 - 6 Hours', [64, 119, 76, 9, 430]),
    ('6 - 24 Hours', [28, 45, 92, 18, 612]),
    ('> 24 Hours', [7, 14, 22, 4, 890]),
  ]),
  posture: PostureData(
    score: 86,
    hardenedPct: 76,
    pendingPatchesPct: 16,
    exposedPortsPct: 8,
    actions: [
      PostureAction(
        prefix: 'Isolate host ',
        highlight: '10.24.8.19',
        suffix: ' (C2 beacon)',
        button: 'ACT',
        color: AppColors.primary,
        filled: true,
      ),
      PostureAction(
        prefix: 'Enforce MFA on 4 legacy VPN accounts',
        button: 'APPLY',
        color: AppColors.info,
      ),
    ],
  ),
  incidents: [
    Incident('#124', 'Multi-Stage Exfiltration & C2', 'WS-FIN-042', 'CRITICAL', 98),
    Incident('#123', 'Anomalous SMB Lateral Movement', 'SRV-DB-09', 'HIGH', 84),
    Incident('#122', 'DNS Tunneling Entropy Spike', 'EDGE-GW-02', 'HIGH', 79),
    Incident('#121', 'Brute Force: SSH Credential Stuffing', 'BASTION-01', 'MEDIUM', 61),
  ],
  modules: [
    DetectionModule('EDR Sentinel', '99%', .99, '1,386 / 1,400 hosts', AppColors.success),
    DetectionModule('NIDS Packet DPI', '94%', .94, '42 Gbps inspected', AppColors.info),
    DetectionModule('ML Anomaly Core', 'ACTIVE', .88, '1.2M events / min', AppColors.primary),
    DetectionModule('DLP Egress Guard', '97%', .97, '8.4k policies enforced', AppColors.cyan),
    DetectionModule('Identity Guard', '96%', .96, '2,140 identities watched', AppColors.purple),
    DetectionModule('Cloud Workload', '92%', .92, '684 workloads covered', AppColors.warning),
  ],
  vectors: [
    AttackVector('DoS / Volumetric Flood', 4820, AppColors.primary),
    AttackVector('Port Scan & Reconnaissance', 3190, AppColors.info),
    AttackVector('Malware / C2 Beaconing', 2260, AppColors.purple),
    AttackVector('Remote-to-Local (R2L)', 1120, AppColors.cyan),
    AttackVector('Privilege Escalation (U2R)', 640, AppColors.danger),
  ],
);
