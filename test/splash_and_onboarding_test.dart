import 'package:flutter/material.dart';
import 'package:flutter_kelompok_keren/screens/onboarding/onboarding_screen.dart';
import 'package:flutter_kelompok_keren/screens/onboarding/splash_screen.dart';
import 'package:flutter_kelompok_keren/widgets/custom_animation.dart';
import 'package:flutter_kelompok_keren/widgets/satay_mascot.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  testWidgets(
      'SplashScreen menampilkan SateKu, tagline, maskot, dan transisi setelah 3 detik',
      (tester) async {
    tester.view.physicalSize = const Size(430, 900);
    tester.view.devicePixelRatio = 1.0;
    addTearDown(tester.view.resetPhysicalSize);
    addTearDown(tester.view.resetDevicePixelRatio);

    var finished = false;
    await tester.pumpWidget(
      MaterialApp(
        home: SplashScreen(
          onFinished: () => finished = true,
        ),
      ),
    );
    await tester.pump(const Duration(milliseconds: 600));

    expect(find.text('SateKu'), findsOneWidget);
    expect(find.text('Sate Lezat, Mood Meningkat!'), findsOneWidget);
    expect(find.byType(SatayMascot), findsOneWidget);
    expect(find.byType(SateKuLoadingBar), findsOneWidget);
    expect(finished, isFalse);

    await tester.pump(const Duration(milliseconds: 2500));
    expect(finished, isTrue);
  });

  testWidgets(
      'OnboardingScreen berjalan 3 halaman dengan swipe, Lewati, dan Mulai Sekarang',
      (tester) async {
    tester.view.physicalSize = const Size(430, 900);
    tester.view.devicePixelRatio = 1.0;
    addTearDown(tester.view.resetPhysicalSize);
    addTearDown(tester.view.resetDevicePixelRatio);

    var finishCount = 0;
    await tester.pumpWidget(
      MaterialApp(
        home: OnboardingScreen(
          onFinished: () => finishCount++,
        ),
      ),
    );
    await tester.pump(const Duration(milliseconds: 800));

    // Halaman 1.
    expect(find.text('Sate Enak, Bikin Bahagia!'), findsOneWidget);
    expect(find.text('Selanjutnya'), findsOneWidget);
    expect(find.text('Lewati'), findsOneWidget);

    // Geser ke halaman 2.
    await tester.drag(find.byType(PageView), const Offset(-400, 0));
    await tester.pump(const Duration(milliseconds: 500));
    await tester.pump(const Duration(milliseconds: 500));
    expect(find.text('Banyak Rasa, Banyak Pilihan!'), findsOneWidget);
    expect(find.text('Selanjutnya'), findsOneWidget);

    // Lanjut ke halaman 3 lewat tombol Selanjutnya.
    await tester.tap(find.text('Selanjutnya'));
    await tester.pump(const Duration(milliseconds: 500));
    await tester.pump(const Duration(milliseconds: 500));
    expect(find.text('Pesan Mudah, Makan Nikmat!'), findsOneWidget);
    expect(find.text('Mulai Sekarang'), findsOneWidget);

    // Ketuk Mulai Sekarang.
    await tester.tap(find.text('Mulai Sekarang'));
    await tester.pump();
    expect(finishCount, 1);

    // Ketuk Lewati juga memanggil onFinished.
    await tester.tap(find.text('Lewati'));
    await tester.pump();
    expect(finishCount, 2);
  });
}
