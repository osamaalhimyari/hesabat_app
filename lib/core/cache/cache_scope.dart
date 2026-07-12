import '/features/auth/presentation/bloc/auth/auth_cubit.dart';
import '/injections/injection.dart';

/// Scopes hydrated data caches to the authenticated user so one account never
/// restores another's cached data (HydratedCubit keys are per-type, shared
/// across sessions). Each cached payload is stamped with the owner's user id;
/// on restore we only accept it when the stamp matches the current user. A new
/// user's first successful load overwrites the shared key, so nothing lingers.
class CacheScope {
  CacheScope._();

  static const _ownerKey = '__uid';

  static int? get currentUserId => sl<AuthCubit>().state.user?.id;

  /// Add the owner stamp to a payload before persisting.
  static Map<String, dynamic> stamp(Map<String, dynamic> data) =>
      {...data, _ownerKey: currentUserId};

  /// True when [json] belongs to the currently authenticated user.
  static bool ownedByCurrentUser(Map<String, dynamic> json) {
    final uid = currentUserId;
    return uid != null && (json[_ownerKey] as num?)?.toInt() == uid;
  }
}
