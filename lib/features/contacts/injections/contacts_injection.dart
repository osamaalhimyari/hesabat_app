import 'package:get_it/get_it.dart';

import '/core/network/api_client.dart';
import '../data/datasources/contacts_remote_datasource.dart';
import '../data/datasources/device_contacts_datasource.dart';
import '../data/repositories/contacts_repository_impl.dart';
import '../domain/repositories/contacts_repository.dart';
import '../domain/usecases/create_contact_usecase.dart';
import '../domain/usecases/delete_contact_usecase.dart';
import '../domain/usecases/get_contact_usecase.dart';
import '../domain/usecases/update_contact_usecase.dart';
import '../domain/usecases/get_contacts_usecase.dart';
import '../domain/usecases/import_contacts_usecase.dart';
import '../presentation/bloc/contact_form/contact_form_cubit.dart';
import '../presentation/bloc/contacts_list/contacts_list_cubit.dart';
import '../presentation/bloc/import_contacts/import_contacts_cubit.dart';

Future<void> injectContactsSingletons(GetIt sl) async {
  // Data layer
  sl.registerLazySingleton<ContactsRemoteDataSource>(
    () => ContactsRemoteDataSourceImpl(sl<ApiClient>()),
  );
  sl.registerLazySingleton<ContactsRepository>(
    () => ContactsRepositoryImpl(sl<ContactsRemoteDataSource>()),
  );
  sl.registerLazySingleton<DeviceContactsDataSource>(() => DeviceContactsDataSourceImpl());

  // Use cases
  sl.registerLazySingleton<GetContactsUseCase>(() => GetContactsUseCase(sl<ContactsRepository>()));
  sl.registerLazySingleton<CreateContactUseCase>(() => CreateContactUseCase(sl<ContactsRepository>()));
  sl.registerLazySingleton<GetContactUseCase>(() => GetContactUseCase(sl<ContactsRepository>()));
  sl.registerLazySingleton<UpdateContactUseCase>(() => UpdateContactUseCase(sl<ContactsRepository>()));
  sl.registerLazySingleton<DeleteContactUseCase>(() => DeleteContactUseCase(sl<ContactsRepository>()));
  sl.registerLazySingleton<ImportContactsUseCase>(() => ImportContactsUseCase(sl<ContactsRepository>()));
}

/// Page-scoped cubits — a fresh instance each time the page opens.
Future<void> injectContactsFactories(GetIt sl) async {
  sl.registerFactory<ContactsListCubit>(() => ContactsListCubit(sl<GetContactsUseCase>()));
  sl.registerFactory<ContactFormCubit>(() => ContactFormCubit(sl<CreateContactUseCase>(), sl<UpdateContactUseCase>()));
  sl.registerFactory<ImportContactsCubit>(
    () => ImportContactsCubit(sl<DeviceContactsDataSource>(), sl<ImportContactsUseCase>()),
  );
}
