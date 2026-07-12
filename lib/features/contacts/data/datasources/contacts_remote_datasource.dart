import '/core/config/endpoints.dart';
import '/core/errors/exceptions.dart';
import '/core/network/api_client.dart';
import '../../domain/entities/contact.dart';
import '../../domain/entities/device_contact.dart';
import '../../domain/entities/import_result.dart';
import '../models/contact_model.dart';

abstract class ContactsRemoteDataSource {
  Future<List<Contact>> fetchContacts({bool onlyOutstanding, String? search});
  Future<Contact> create({required String name, String? phone});

  /// POST a single batch (≤ 500) of device contacts. Chunking of larger
  /// selections is the repository's job.
  Future<ImportResult> bulkImport(List<DeviceContact> contacts);
}

class ContactsRemoteDataSourceImpl implements ContactsRemoteDataSource {
  ContactsRemoteDataSourceImpl(this._client);
  final ApiClient _client;

  @override
  Future<List<Contact>> fetchContacts({bool onlyOutstanding = false, String? search}) async {
    final res = await _client.get(Endpoints.contacts, queryParameters: {
      if (onlyOutstanding) 'onlyOutstanding': 'true',
      if (search != null && search.isNotEmpty) 'search': search,
    });
    if (!res.success) throw ServerException(res.message ?? 'error_request_failed', serverMessage: res.message);
    final data = res.data;
    final list = data is Map<String, dynamic> ? data['contacts'] : data;
    if (list is! List) return const [];
    return list
        .whereType<Map>()
        .map((m) => ContactModel.fromJson(Map<String, dynamic>.from(m)))
        .toList(growable: false);
  }

  @override
  Future<Contact> create({required String name, String? phone}) async {
    final res = await _client.post(Endpoints.contacts, data: {
      'name': name,
      if (phone != null && phone.isNotEmpty) 'phone': phone,
    });
    if (!res.success) throw ServerException(res.message ?? 'error_request_failed', serverMessage: res.message);
    final map = Map<String, dynamic>.from(res.data as Map);
    return ContactModel.fromJson(Map<String, dynamic>.from(map['contact'] as Map));
  }

  @override
  Future<ImportResult> bulkImport(List<DeviceContact> contacts) async {
    final res = await _client.post(Endpoints.importContacts, data: {
      'contacts': contacts
          .map((c) => {
                'name': c.name,
                if (c.phone != null && c.phone!.isNotEmpty) 'phone': c.phone,
                'deviceContactId': c.id,
              })
          .toList(growable: false),
    });
    if (!res.success) throw ServerException(res.message ?? 'error_request_failed', serverMessage: res.message);
    final map = Map<String, dynamic>.from(res.data as Map);
    return ImportResult(
      imported: (map['imported'] as num?)?.toInt() ?? 0,
      skipped: (map['skipped'] as num?)?.toInt() ?? 0,
    );
  }
}
