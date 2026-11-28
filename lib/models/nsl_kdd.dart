/// NSL-KDD dataset schema and label taxonomy (pure data, no Flutter).

/// Minimum number of cells a row needs to be a valid NSL-KDD record.
const minNslKddColumns = 41;

/// NSL-KDD schema: 41 features, then label and difficulty level.
const nslKddColumns = [
  'duration', 'protocol_type', 'service', 'flag', 'src_bytes', 'dst_bytes',
  'land', 'wrong_fragment', 'urgent', 'hot', 'num_failed_logins', 'logged_in',
  'num_compromised', 'root_shell', 'su_attempted', 'num_root',
  'num_file_creations', 'num_shells', 'num_access_files', 'num_outbound_cmds',
  'is_host_login', 'is_guest_login', 'count', 'srv_count', 'serror_rate',
  'srv_serror_rate', 'rerror_rate', 'srv_rerror_rate', 'same_srv_rate',
  'diff_srv_rate', 'srv_diff_host_rate', 'dst_host_count',
  'dst_host_srv_count', 'dst_host_same_srv_rate', 'dst_host_diff_srv_rate',
  'dst_host_same_src_port_rate', 'dst_host_srv_diff_host_rate',
  'dst_host_serror_rate', 'dst_host_srv_serror_rate', 'dst_host_rerror_rate',
  'dst_host_srv_rerror_rate',
];

final nslKddIndex = {
  for (var i = 0; i < nslKddColumns.length; i++) nslKddColumns[i]: i
};

/// Maps raw NSL-KDD attack labels to the four attack families + Normal.
const nslKddLabelToClass = <String, String>{
  'normal': 'Normal',
  // DoS
  'neptune': 'DoS', 'smurf': 'DoS', 'back': 'DoS', 'teardrop': 'DoS',
  'pod': 'DoS', 'land': 'DoS', 'apache2': 'DoS', 'udpstorm': 'DoS',
  'processtable': 'DoS', 'mailbomb': 'DoS',
  // Probe
  'satan': 'Probe', 'ipsweep': 'Probe', 'nmap': 'Probe', 'portsweep': 'Probe',
  'mscan': 'Probe', 'saint': 'Probe',
  // R2L
  'guess_passwd': 'R2L', 'ftp_write': 'R2L', 'imap': 'R2L', 'phf': 'R2L',
  'multihop': 'R2L', 'warezmaster': 'R2L', 'warezclient': 'R2L', 'spy': 'R2L',
  'xlock': 'R2L', 'xsnoop': 'R2L', 'snmpguess': 'R2L', 'snmpgetattack': 'R2L',
  'httptunnel': 'R2L', 'sendmail': 'R2L', 'named': 'R2L', 'worm': 'R2L',
  // U2R
  'buffer_overflow': 'U2R', 'loadmodule': 'U2R', 'rootkit': 'U2R',
  'perl': 'U2R', 'sqlattack': 'U2R', 'xterm': 'U2R', 'ps': 'U2R',
};
