import 'package:sentinel/models/network_flow.dart';

/// Deterministic, explainable rule-based network security detection engine.
/// Evaluates behavioral heuristics and connection signatures supported by network telemetry.
class RuleBasedDetectionEngine {
  const RuleBasedDetectionEngine();

  List<RuleMatch> evaluate({
    required String protocol,
    required String service,
    required String flag,
    required int srcBytes,
    required int dstBytes,
    required double duration,
    required double serrorRate,
    required double rerrorRate,
    required double diffSrvRate,
    required double sameSrvRate,
    required int count,
    required int numFailedLogins,
    required int rootShell,
    required int suAttempted,
    required int isGuestLogin,
    required int hot,
    required int wrongFragment,
  }) {
    final matches = <RuleMatch>[];

    // Rule 1: SYN Flood Detection
    if (serrorRate >= 0.75 && count >= 60) {
      matches.add(RuleMatch(
        ruleId: 'SEC-R01-DOS-SYN',
        name: 'Denial-of-Service SYN-Flood Pattern',
        severity: ThreatSeverity.critical,
        rationale: 'Abnormally elevated SYN error rate (${(serrorRate * 100).toStringAsFixed(0)}%) across $count recent connections to target port.',
      ));
    }

    // Rule 2: Network Reconnaissance & Port Scanning
    if (diffSrvRate >= 0.50 || (rerrorRate >= 0.70 && count >= 10)) {
      matches.add(RuleMatch(
        ruleId: 'SEC-R02-SCAN-PORT',
        name: 'Horizontal/Vertical Port Scanning',
        severity: ThreatSeverity.medium,
        rationale: 'Rapid sequential connection attempts across diverse service ports (diff_srv_rate: ${(diffSrvRate * 100).toStringAsFixed(0)}%, rerror_rate: ${(rerrorRate * 100).toStringAsFixed(0)}%).',
      ));
    }

    // Rule 3: Authentication Brute Force
    if (numFailedLogins >= 2) {
      matches.add(RuleMatch(
        ruleId: 'SEC-R03-AUTH-BRUTE',
        name: 'Repeated Authentication Failures',
        severity: ThreatSeverity.high,
        rationale: 'Multiple failed login attempts ($numFailedLogins) detected in short timeframe on service $service.',
      ));
    }

    // Rule 4: Privilege Escalation
    if (rootShell >= 1 || suAttempted >= 1) {
      matches.add(RuleMatch(
        ruleId: 'SEC-R04-U2R-ROOT',
        name: 'Unauthorized Root Shell Execution',
        severity: ThreatSeverity.critical,
        rationale: 'Unauthorized user-to-root privilege escalation observed (root_shell=$rootShell, su_attempted=$suAttempted).',
      ));
    }

    // Rule 5: ICMP Broadcast Flood (Smurf / Ping of Death)
    if (protocol.toLowerCase() == 'icmp' && (service == 'ecr_i' || service == 'eco_i' || wrongFragment > 0)) {
      matches.add(RuleMatch(
        ruleId: 'SEC-R05-DOS-ICMP',
        name: 'ICMP Amplification / Malformed Packet',
        severity: ThreatSeverity.high,
        rationale: 'Anomalous ICMP flood or fragmented packet structure observed (service: $service, wrong_fragments: $wrongFragment).',
      ));
    }

    // Rule 6: Anomalous Data Exfiltration
    if (srcBytes >= 250000 && duration < 5.0) {
      matches.add(RuleMatch(
        ruleId: 'SEC-R06-EXFIL-VOL',
        name: 'High-Volume Outbound Exfiltration',
        severity: ThreatSeverity.high,
        rationale: 'Abnormally high payload volume ($srcBytes bytes) transmitted within a brief connection window (${duration.toStringAsFixed(1)}s).',
      ));
    }

    // Rule 7: Guest Login Abuse
    if (isGuestLogin >= 1 && hot >= 1) {
      matches.add(RuleMatch(
        ruleId: 'SEC-R07-GUEST-HOT',
        name: 'Guest Account System Probing',
        severity: ThreatSeverity.medium,
        rationale: 'Unprivileged guest login executing sensitive system directory lookups (hot indicators=$hot).',
      ));
    }

    return matches;
  }
}
