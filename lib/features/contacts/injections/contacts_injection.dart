import 'package:get_it/get_it.dart';

import '/core/network/api_client.dart';
import '../data/datasources/contacts_remote_datasource.dart';
import '../data/repositories/contacts_repository_impl.dart';
import '../domain/repositories/contacts_repository.dart';
import '../domain/usecases/create_contact_usecase.dart';
import '../domain/usecases/get_contacts_usecase.dart';
import '../presentation/bloc/contact_form/contact_form_cubit.dart';
import '../presentation/bloc/contacts_list/contacts_list_cubit.dart';

Future<void> injectContactsSingletons(GetIt sl) async {
  // Data layer
  sl.registerLazySingleton<ContactsRemoteDataSource>(
    () => ContactsRemoteDataSourceImpl(sl<ApiClient>()),
  );
  sl.registerLazySingleton<ContactsRepository>(
    () => ContactsRepositoryImpl(sl<ContactsRemoteDataSource>()),
  );

  // Use cases
  sl.registerLazySingleton<GetContactsUseCase>(() => GetContactsUseCase(sl<ContactsRepository>()));
  sl.registerLazySingleton<CreateContactUseCase>(() => CreateContactUseCase(sl<ContactsRepository>()));
}

/// Page-scoped cubits — a fresh instance each time the page opens.
Future<void> injectContactsFactories(GetIt sl) async {
  sl.registerFactory<ContactsListCubit>(() => ContactsListCubit(sl<GetContactsUseCase>()));
  sl.registerFactory<ContactFormCubit>(() => ContactFormCubit(sl<CreateContactUseCase>()));
}
