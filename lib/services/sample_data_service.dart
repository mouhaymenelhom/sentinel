import 'dart:math';

/// Deterministic synthetic NSL-KDD-shaped rows (with a few "hard" cases so
/// the demo shows realistic false positives / negatives).
List<List<String>> sampleRows({int count = 500, int seed = 42}) {
  final rnd = Random(seed);
  String pick(List<String> l) => l[rnd.nextInt(l.length)];
  String f(double v) => v.toStringAsFixed(2);
  final rows = <List<String>>[];

  for (var i = 0; i < count; i++) {
    final p = rnd.nextDouble();
    final kind = p < .55 ? 0 : p < .80 ? 1 : p < .92 ? 2 : p < .97 ? 3 : 4;
    final label = switch (kind) {
      0 => 'normal',
      1 => 'neptune',
      2 => pick(['satan', 'ipsweep', 'portsweep', 'nmap']),
      3 => pick(['guess_passwd', 'warezclient', 'ftp_write']),
      _ => pick(['buffer_overflow', 'rootkit', 'loadmodule']),
    };
    final subtle = kind != 0 && rnd.nextDouble() < .06;
    final noisy = kind == 0 && rnd.nextDouble() < .03;

    final r = List<String>.filled(43, '0');
    r[1] = pick(['tcp', 'tcp', 'udp', 'icmp']);
    r[2] = pick(['http', 'http', 'smtp', 'ftp_data', 'domain_u', 'private']);
    r[3] = 'SF';
    r[0] = '${rnd.nextInt(30)}';
    r[4] = '${rnd.nextInt(5000)}';
    r[5] = '${rnd.nextInt(20000)}';
    r[11] = '1';
    r[22] = '${1 + rnd.nextInt(30)}';
    r[23] = r[22];
    r[28] = '1.00';
    r[41] = label;
    r[42] = '${rnd.nextInt(21)}';

    if (noisy) {
      r[26] = '0.90';
      r[22] = '25';
    } else if (!subtle) {
      switch (kind) {
        case 1:
          r[0] = '0';
          r[1] = 'tcp';
          r[2] = 'private';
          r[3] = 'S0';
          r[4] = '0';
          r[5] = '0';
          r[11] = '0';
          r[22] = '${150 + rnd.nextInt(360)}';
          r[24] = '1.00';
          r[25] = '1.00';
          r[28] = '0.10';
        case 2:
          r[2] = pick(['private', 'eco_i', 'other']);
          r[3] = pick(['REJ', 'SF']);
          r[4] = '${rnd.nextInt(20)}';
          r[5] = '0';
          r[11] = '0';
          r[22] = '${5 + rnd.nextInt(200)}';
          r[26] = f(rnd.nextDouble() < .5 ? 0.9 : 0.1);
          r[29] = f(0.5 + rnd.nextDouble() * 0.5);
          r[28] = '0.20';
        case 3:
          r[1] = 'tcp';
          r[2] = pick(['telnet', 'ftp', 'imap4']);
          r[10] = '${1 + rnd.nextInt(5)}';
          r[11] = '0';
          r[21] = '1';
        case 4:
          r[1] = 'tcp';
          r[2] = 'telnet';
          r[13] = '1';
          r[17] = '1';
          r[12] = '${1 + rnd.nextInt(3)}';
      }
    }
    rows.add(r);
  }
  return rows;
}
