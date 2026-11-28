/// Security policy toggles on the Identity & Access screen (mock).
class IamPolicy {
  const IamPolicy({
    this.mfaAdmins = true,
    this.mfaAll = false,
    this.lockout = true,
    this.ipAllowList = false,
    this.sessionTimeoutMinutes = 30,
  });

  static const timeoutOptions = [15, 30, 60, 120];

  final bool mfaAdmins, mfaAll, lockout, ipAllowList;
  final int sessionTimeoutMinutes;

  IamPolicy copyWith({
    bool? mfaAdmins,
    bool? mfaAll,
    bool? lockout,
    bool? ipAllowList,
    int? sessionTimeoutMinutes,
  }) =>
      IamPolicy(
        mfaAdmins: mfaAdmins ?? this.mfaAdmins,
        mfaAll: mfaAll ?? this.mfaAll,
        lockout: lockout ?? this.lockout,
        ipAllowList: ipAllowList ?? this.ipAllowList,
        sessionTimeoutMinutes: sessionTimeoutMinutes ?? this.sessionTimeoutMinutes,
      );
}
