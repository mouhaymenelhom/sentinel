import 'package:flutter_riverpod/flutter_riverpod.dart';

import 'package:sentinel/models/iam_policy.dart';

/// Security policy toggles (mock). Auto-disposed: not persisted.
class IamController extends AutoDisposeNotifier<IamPolicy> {
  @override
  IamPolicy build() => const IamPolicy();

  void setMfaAdmins(bool v) => state = state.copyWith(mfaAdmins: v);
  void setMfaAll(bool v) => state = state.copyWith(mfaAll: v);
  void setLockout(bool v) => state = state.copyWith(lockout: v);
  void setIpAllowList(bool v) => state = state.copyWith(ipAllowList: v);
  void setSessionTimeout(int minutes) =>
      state = state.copyWith(sessionTimeoutMinutes: minutes);
}

final iamProvider =
    NotifierProvider.autoDispose<IamController, IamPolicy>(IamController.new);
