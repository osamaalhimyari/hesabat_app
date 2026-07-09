/// Breaks the dependency cycle between the network layer and the auth cubit.
/// The Dio 401 interceptor calls [notifyUnauthorized]; the AuthCubit registers
/// [onUnauthorized] to force a logout + route back to login.
class SessionSignal {
  void Function()? onUnauthorized;

  void notifyUnauthorized() => onUnauthorized?.call();
}
