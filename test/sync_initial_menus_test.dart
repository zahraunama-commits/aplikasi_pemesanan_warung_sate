import 'package:flutter_test/flutter_test.dart';

import '../tool/sync_initial_menus.dart';

void main() {
  group('planMenuSync', () {
    test('detects missing menus and flags Populer/Rekomendasi safely', () {
      final existing = [
        const ExistingMenuDoc(
          id: 'doc-1',
          data: {
            'namaMenu': 'Sate Ayam',
            'kategori': 'Utama',
            'harga': 19000,
            'deskripsi': 'Deskripsi custom admin',
            'isTersedia': false,
          },
        ),
        const ExistingMenuDoc(
          id: 'doc-2',
          data: {
            'name': 'Gule Kambing',
            'description': 'Menu tambahan',
            'price': 35000,
            'category': 'Utama',
            'isPopular': true,
            'isRecommended': false,
            'rating': 4.8,
            'reviewCount': 100,
            'isAvailable': true,
            'imageUrl': '',
          },
        ),
      ];

      final plan = planMenuSync(existing);

      expect(plan.totalExistingDocs, 2);
      expect(plan.createCount, 7);
      expect(plan.updateCount, 1);
      expect(plan.completeCount, 0);
      expect(plan.unmanagedMenuNames, ['Gule Kambing']);
      expect(
        plan.missingMenuNames,
        [
          'Sate Kambing',
          'Ayam Bakar',
          'Keripik',
          'Es Teh',
          'Es Jeruk',
          'Jeruk Hangat',
          'Es Kosong',
        ],
      );

      final sateAyamAction =
          plan.actions.firstWhere((a) => a.menuName == 'Sate Ayam');
      expect(sateAyamAction.type, SyncActionType.update);
      expect(sateAyamAction.docId, 'doc-1');
      // Custom values preserved, never wiped.
      expect(sateAyamAction.payload['price'], 19000);
      expect(sateAyamAction.payload['description'], 'Deskripsi custom admin');
      expect(sateAyamAction.payload['isAvailable'], isFalse);
      // Featured flags applied.
      expect(sateAyamAction.payload['isPopular'], isTrue);
      expect(sateAyamAction.payload['isRecommended'], isTrue);
    });

    test('reports documents failing MenuModel validation', () {
      final existing = [
        const ExistingMenuDoc(
          id: 'bad-1',
          data: {
            'namaMenu': 'Es Teh',
            'kategori': 'Minuman',
            'harga': '5000', // salah tipe (string)
            'deskripsi': 'Segar',
            'isTersedia': true,
            'updatedAt': '2026-12-19T07:45:00Z', // salah tipe (string)
          },
        ),
      ];

      final plan = planMenuSync(existing);

      expect(plan.invalidDocs.length, 1);
      expect(plan.invalidDocs.first, contains('bad-1'));

      final esTehAction =
          plan.actions.firstWhere((a) => a.menuName == 'Es Teh');
      expect(esTehAction.type, SyncActionType.update);
      expect(esTehAction.payload['price'], 5000);
      expect(esTehAction.payload['isPopular'], isTrue);
    });

    test('skips menu already complete in v2 schema', () {
      final fullDocs = [
        for (var i = 0; i < baselineEightMenus.length; i++)
          ExistingMenuDoc(
            id: 'v2-$i',
            data: Map<String, dynamic>.from(baselineEightMenus[i]),
          ),
      ];

      final plan = planMenuSync(fullDocs);

      expect(plan.createCount, 0);
      expect(plan.updateCount, 0);
      expect(plan.completeCount, 8);
      expect(plan.invalidDocs, isEmpty);
    });
  });
}
