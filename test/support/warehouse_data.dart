Map<String, Object?> page(List<Object?> items) => {'items': items, 'page': 1, 'pageSize': 20, 'totalCount': items.length};

Map<String, Object?> dealerJson(String id, String number, String name) => {'id': id, 'number': number, 'name': name, 'city': 'بغداد'};

Map<String, Object?> carJson(String id, String tail, {String status = 'InWarehouse'}) => {
      'id': id,
      'chassisNumber': 'KMHJB81BP0$tail',
      'model': 'توسان',
      'modelYear': 2026,
      'type': 'Smart',
      'color': 'أبيض',
      'status': status,
      'warehouseName': 'مخزن تجريبي',
      'location': 'مخزن تجريبي',
      'statusSinceUtc': '2026-12-20T10:00:00Z',
      'prices': [
        {'code': 'wholesale', 'name': 'سعر التاجر', 'amount': 45000000},
      ],
    };

Map<String, Object?> shipmentJson({List<String> lines = const ['InTransit'], String status = 'InTransit', String? deliveredAt}) => {
      'id': 's1',
      'number': 'SH-0007',
      'status': status,
      'dealerNumber': '1042',
      'dealerName': 'معرض الرافدين',
      'warehouseName': 'مخزن تجريبي',
      'keeperName': 'أمين',
      'invoiceNumber': 'INV-9',
      'invoiceKind': 'Sales',
      'terms': 'Credit',
      'driverName': 'حسن علي',
      'dispatchedAtUtc': '2026-12-20T10:00:00Z',
      'deliveredAtUtc': deliveredAt,
      'documentId': 'doc1',
      'documentNumber': 'TR-0007',
      'cars': [
        for (final (index, line) in lines.indexed)
          {
            'carId': 'c${index + 1}',
            'chassisNumber': 'KMHJB81BP048291${index + 3}',
            'model': 'توسان',
            'modelYear': 2026,
            'type': 'Smart',
            'color': 'أبيض',
            'price': 45000000,
            'status': line,
            'problem': line == 'Failed' ? 'DealerAbsent' : null,
          },
      ],
    };
