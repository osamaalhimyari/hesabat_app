import 'package:dartz/dartz.dart';

import '/core/errors/failures.dart';
import '../entities/contact.dart';

abstract class ContactsRepository {
  Future<Either<Failure, List<Contact>>> getContacts({bool onlyOutstanding, String? search});

  Future<Either<Failure, Contact>> createContact({required String name, String? phone});
}
