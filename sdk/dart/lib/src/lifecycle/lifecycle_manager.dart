import '../models/error_object.dart';

enum LifecycleState {
  unloaded,
  registered,
  initialized,
  active,
  suspended,
  failed,
  disposed
}

class LifecycleManager {
  static const Map<LifecycleState, Set<LifecycleState>> _legalTransitions = {
    LifecycleState.unloaded: {LifecycleState.registered, LifecycleState.failed},
    LifecycleState.registered: {
      LifecycleState.initialized,
      LifecycleState.failed,
      LifecycleState.disposed
    },
    LifecycleState.initialized: {
      LifecycleState.active,
      LifecycleState.failed,
      LifecycleState.disposed
    },
    LifecycleState.active: {
      LifecycleState.suspended,
      LifecycleState.failed,
      LifecycleState.disposed
    },
    LifecycleState.suspended: {
      LifecycleState.active,
      LifecycleState.failed,
      LifecycleState.disposed
    },
    LifecycleState.failed: {LifecycleState.disposed},
    LifecycleState.disposed: {},
  };

  final Map<String, LifecycleState> _states = {};

  LifecycleState stateOf(String pluginId) =>
      _states[pluginId] ?? LifecycleState.unloaded;

  bool isLegalTransition(LifecycleState from, LifecycleState to) {
    return _legalTransitions[from]?.contains(to) ?? false;
  }

  SdkResult<LifecycleState> transition(String pluginId, LifecycleState target) {
    final current = stateOf(pluginId);
    if (!isLegalTransition(current, target)) {
      return SdkFailure(SdkError(
        code: SdkErrorCode.validationError,
        message:
            'Illegal lifecycle transition for "$pluginId": ${current.name} -> ${target.name}',
      ));
    }
    _states[pluginId] = target;
    return SdkSuccess(target);
  }
}
