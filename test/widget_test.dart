import 'package:flutter_test/flutter_test.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import 'package:notiq/app.dart';

void main() {
  testWidgets('Uygulama açılışta giriş ekranına yönlenir', (tester) async {
    await tester.pumpWidget(const ProviderScope(child: NotiqApp()));
    await tester.pump();

    // Demo modda oturum yokken Notıq markası (giriş ekranı) görünmeli.
    expect(find.text('Notıq'), findsWidgets);
  });
}
