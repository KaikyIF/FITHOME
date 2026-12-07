import 'package:fithome/dados/exercicios.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  test('cada exercício tem uma ilustração local própria', () async {
    final manifest = await AssetManifest.loadFromAssetBundle(rootBundle);
    final assets = manifest.listAssets().toSet();
    final ilustracoes = <String>{};

    for (final item in fichasExercicios.entries) {
      final caminho = 'assets/exercicios/${item.value.ilustracao}.png';
      expect(ilustracoes.add(caminho), isTrue, reason: item.key);
      expect(assets, contains(caminho), reason: item.key);
    }
  });
}
