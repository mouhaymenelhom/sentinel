import 'dart:math';

/// Preprocessing service conforming strictly to the NSL-KDD pipeline documented in
/// Rapport_detaille_NSL-KDD_FR.docx:
/// - 40 active features (excludes constant num_outbound_cmds)
/// - One-Hot Encoding of 3 categorical features (protocol_type, service, flag) -> 84 columns
/// - StandardScaler normalization of 37 numerical features
/// - Total transformed input vector dimension = 121
class TrafficPreprocessingService {
  TrafficPreprocessingService();

  static const List<String> protocols = ['tcp', 'udp', 'icmp'];

  static const List<String> services = [
    'aol', 'auth', 'bgp', 'courier', 'csnet_ns', 'ctf', 'daytime', 'discard',
    'domain', 'domain_u', 'echo', 'eco_i', 'ecr_i', 'efs', 'exec', 'finger',
    'ftp', 'ftp_data', 'gopher', 'harvest', 'hostnames', 'http', 'http_2784',
    'http_443', 'http_8001', 'imap4', 'IRC', 'iso_tsap', 'klogin', 'kshell',
    'ldap', 'link', 'login', 'mtp', 'name', 'netbios_dgm', 'netbios_ns',
    'netbios_ssn', 'netstat', 'nnsp', 'nntp', 'ntp_u', 'other', 'pm_dump',
    'pop_2', 'pop_3', 'printer', 'private', 'red_i', 'remote_job', 'rje',
    'shell', 'smtp', 'sql_net', 'ssh', 'sunrpc', 'supdup', 'systat', 'telnet',
    'tftp_u', 'tim_i', 'time', 'urh_i', 'urp_i', 'uucp', 'uucp_path', 'vmnet',
    'whois', 'X11', 'Z39_50'
  ];

  static const List<String> flags = [
    'OTH', 'REJ', 'RSTO', 'RSTOS0', 'RSTR', 'S0', 'S1', 'S2', 'S3', 'SF', 'SH'
  ];

  static const List<String> numericalFeatureNames = [
    'duration', 'src_bytes', 'dst_bytes', 'land', 'wrong_fragment', 'urgent',
    'hot', 'num_failed_logins', 'logged_in', 'num_compromised', 'root_shell',
    'su_attempted', 'num_root', 'num_file_creations', 'num_shells',
    'num_access_files', 'is_host_login', 'is_guest_login', 'count',
    'srv_count', 'serror_rate', 'srv_serror_rate', 'rerror_rate',
    'srv_rerror_rate', 'same_srv_rate', 'diff_srv_rate', 'srv_diff_host_rate',
    'dst_host_count', 'dst_host_srv_count', 'dst_host_same_srv_rate',
    'dst_host_diff_srv_rate', 'dst_host_same_src_port_rate',
    'dst_host_srv_diff_host_rate', 'dst_host_serror_rate',
    'dst_host_srv_serror_rate', 'dst_host_rerror_rate',
    'dst_host_srv_rerror_rate'
  ];

  /// Standard mean values computed across the 125,973 KDDTrain+ samples
  static const Map<String, double> means = {
    'duration': 287.14, 'src_bytes': 45566.74, 'dst_bytes': 16336.88,
    'land': 0.000198, 'wrong_fragment': 0.02268, 'urgent': 0.000111,
    'hot': 0.2044, 'num_failed_logins': 0.00122, 'logged_in': 0.3957,
    'num_compromised': 0.2792, 'root_shell': 0.00134, 'su_attempted': 0.00110,
    'num_root': 0.3021, 'num_file_creations': 0.0126, 'num_shells': 0.00041,
    'num_access_files': 0.00409, 'is_host_login': 0.000008, 'is_guest_login': 0.00942,
    'count': 84.10, 'srv_count': 27.73, 'serror_rate': 0.2844,
    'srv_serror_rate': 0.2824, 'rerror_rate': 0.1199, 'srv_rerror_rate': 0.1210,
    'same_srv_rate': 0.6605, 'diff_srv_rate': 0.0630, 'srv_diff_host_rate': 0.0973,
    'dst_host_count': 182.14, 'dst_host_srv_count': 115.65,
    'dst_host_same_srv_rate': 0.5212, 'dst_host_diff_srv_rate': 0.0829,
    'dst_host_same_src_port_rate': 0.1483, 'dst_host_srv_diff_host_rate': 0.0325,
    'dst_host_serror_rate': 0.2844, 'dst_host_srv_serror_rate': 0.2784,
    'dst_host_rerror_rate': 0.1188, 'dst_host_srv_rerror_rate': 0.1202,
  };

  /// Standard deviation values computed across KDDTrain+
  static const Map<String, double> stds = {
    'duration': 2604.5, 'src_bytes': 5870331.0, 'dst_bytes': 4021269.0,
    'land': 0.0140, 'wrong_fragment': 0.2535, 'urgent': 0.0143,
    'hot': 2.1499, 'num_failed_logins': 0.0452, 'logged_in': 0.4890,
    'num_compromised': 23.94, 'root_shell': 0.0366, 'su_attempted': 0.0451,
    'num_root': 24.39, 'num_file_creations': 0.4839, 'num_shells': 0.0221,
    'num_access_files': 0.0993, 'is_host_login': 0.0028, 'is_guest_login': 0.0966,
    'count': 114.50, 'srv_count': 72.63, 'serror_rate': 0.4464,
    'srv_serror_rate': 0.4470, 'rerror_rate': 0.3204, 'srv_rerror_rate': 0.3236,
    'same_srv_rate': 0.4396, 'diff_srv_rate': 0.1803, 'srv_diff_host_rate': 0.2598,
    'dst_host_count': 99.20, 'dst_host_srv_count': 110.70,
    'dst_host_same_srv_rate': 0.4489, 'dst_host_diff_srv_rate': 0.1889,
    'dst_host_same_src_port_rate': 0.3089, 'dst_host_srv_diff_host_rate': 0.1125,
    'dst_host_serror_rate': 0.4447, 'dst_host_srv_serror_rate': 0.4456,
    'dst_host_rerror_rate': 0.3065, 'dst_host_srv_rerror_rate': 0.3194,
  };

  /// Transforms raw NSL-KDD row (41+ columns) into the exact 121-dimensional normalized vector.
  List<double> preprocessRow(List<String> rawRow) {
    if (rawRow.length < 41) {
      throw const FormatException('Malformed telemetry: row has fewer than 41 features.');
    }

    final vector = <double>[];

    // 1. One-Hot Encoding for protocol_type (3 columns)
    final proto = rawRow[1].toLowerCase().trim();
    for (final p in protocols) {
      vector.add(p == proto ? 1.0 : 0.0);
    }

    // 2. One-Hot Encoding for service (70 columns)
    final srv = rawRow[2].toLowerCase().trim();
    for (final s in services) {
      vector.add(s == srv ? 1.0 : 0.0);
    }

    // 3. One-Hot Encoding for flag (11 columns)
    final flg = rawRow[3].toUpperCase().trim();
    for (final f in flags) {
      vector.add(f == flg ? 1.0 : 0.0);
    }

    // 4. StandardScaler Normalization for 37 numerical features
    // Note: Column index 19 (num_outbound_cmds) is excluded per documentation Section 4.6
    final numericalRawIndices = [
      0, // duration
      4, // src_bytes
      5, // dst_bytes
      6, // land
      7, // wrong_fragment
      8, // urgent
      9, // hot
      10, // num_failed_logins
      11, // logged_in
      12, // num_compromised
      13, // root_shell
      14, // su_attempted
      15, // num_root
      16, // num_file_creations
      17, // num_shells
      18, // num_access_files
      // 19 is num_outbound_cmds -> EXCLUDED
      20, // is_host_login
      21, // is_guest_login
      22, // count
      23, // srv_count
      24, // serror_rate
      25, // srv_serror_rate
      26, // rerror_rate
      27, // srv_rerror_rate
      28, // same_srv_rate
      29, // diff_srv_rate
      30, // srv_diff_host_rate
      31, // dst_host_count
      32, // dst_host_srv_count
      33, // dst_host_same_srv_rate
      34, // dst_host_diff_srv_rate
      35, // dst_host_same_src_port_rate
      36, // dst_host_srv_diff_host_rate
      37, // dst_host_serror_rate
      38, // dst_host_srv_serror_rate
      39, // dst_host_rerror_rate
      40, // dst_host_srv_rerror_rate
    ];

    for (var i = 0; i < numericalRawIndices.length; i++) {
      final rawIdx = numericalRawIndices[i];
      final featureName = numericalFeatureNames[i];
      final val = double.tryParse(rawRow[rawIdx]) ?? 0.0;
      final m = means[featureName] ?? 0.0;
      final s = stds[featureName] ?? 1.0;
      // Z-score standardization: (x - mean) / std
      final normalized = (val - m) / (s == 0.0 ? 1.0 : s);
      vector.add(normalized);
    }

    assert(vector.length == 121, 'Transformed feature dimension must be exactly 121');
    return vector;
  }
}
