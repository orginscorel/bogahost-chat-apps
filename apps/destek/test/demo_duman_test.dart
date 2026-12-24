// Demo kipi duman testi: her bölüm örnek verili VitrinApi ile açılır; istisna, ErrorWidget ya da görünür hata metni olmamalı.
import 'package:boga_ortak/boga_ortak.dart';
import 'package:destek/ekranlar/gorusme.dart';
import 'package:destek/ekranlar/kabuk.dart';
import 'package:destek/ekranlar/sohbet_ziyaretci.dart';
import 'package:destek/ekranlar/ziyaretci_detay.dart';
import 'package:destek/oturum.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';

const _hataIzleri = ['hata oluştu', 'alınamadı', 'yüklenemedi', 'ulaşılamıyor', 'başarısız', 'Beklenmeyen', 'Gönderilemedi', 'Bir hata', 'Hata:'];

Future<void> bekle(WidgetTester t, [int n = 10]) async {
  for (var i = 0; i < n; i++) {
    await t.pump(const Duration(milliseconds: 80));
    await t.runAsync(() => Future<void>.delayed(const Duration(milliseconds: 10)));
  }
}

Widget sar(Widget w) => MaterialApp(navigatorKey: kokGezgin, scaffoldMessengerKey: kokMesaj, theme: temaKur(Brightness.light), home: w);

/// Taşma (RenderFlex overflow) test yazı tipinde (Ahem, kare glifler) gerçek cihazdan çok daha geniş ölçüldüğünden
/// hata sayılmaz; yalnız uyarı olarak basılır. Diğer tüm istisnalar hatadır.
final tasmalar = <String>[];

void tasmaSuzgeci() {
  final eski = FlutterError.onError;
  FlutterError.onError = (d) {
    if (d.exceptionAsString().contains('overflowed')) {
      tasmalar.add(d.exceptionAsString());
      return;
    }
    eski?.call(d);
  };
  addTearDown(() => FlutterError.onError = eski);
}

void kontrol(WidgetTester t, String ad) {
  final e = t.takeException();
  expect(e, isNull, reason: '$ad: istisna: $e');
  expect(find.byType(ErrorWidget), findsNothing, reason: '$ad: ErrorWidget');
  for (final iz in _hataIzleri) {
    expect(find.textContaining(iz, findRichText: true), findsNothing, reason: '$ad: "$iz" görünüyor');
  }
}

Future<void> ac(WidgetTester t, Widget w, {Size boyut = const Size(1600, 1000)}) async {
  t.view.physicalSize = boyut;
  t.view.devicePixelRatio = 1;
  addTearDown(t.view.reset);
  tasmaSuzgeci();
  await t.pumpWidget(sar(w));
  await bekle(t);
}

void main() {
  setUpAll(() async {
    SharedPreferences.setMockInitialValues({});
    await Uyg.demoBaslat();
    expect(await Uyg.yukle(), isTrue);
  });

  for (final b in Bolum.values) {
    for (final genis in [true, false]) {
      testWidgets('demo bölüm ${b.name} ${genis ? 'geniş' : 'telefon'}', (t) async {
        await ac(t, Scaffold(body: bolumEkrani(b)), boyut: genis ? const Size(1600, 1000) : const Size(390, 844));
        kontrol(t, b.name);
        await t.pumpWidget(const SizedBox());
      });
    }
  }

  tearDownAll(() {
    for (final x in tasmalar.toSet()) {
      // ignore: avoid_print
      print('TAŞMA (test yazı tipi): $x');
    }
  });

  testWidgets('demo görüşme: yanıt gönderilir ve görünür', (t) async {
    await ac(t, const GorusmeEkrani(sohbetId: 1));
    kontrol(t, 'görüşme');
    expect(find.textContaining('DNS kayıtlarınızı'), findsWidgets);
    final kutu = find.byType(TextField).last;
    await t.enterText(kutu, 'Deneme yanıtı 123');
    await t.pump();
    final gonder = find.byTooltip('Gönder');
    expect(gonder, findsWidgets);
    await t.tap(gonder.first);
    await bekle(t);
    kontrol(t, 'yanıt');
    expect(find.textContaining('Deneme yanıtı 123'), findsWidgets);
    await t.pumpWidget(const SizedBox());
  });

  testWidgets('demo sohbet sağ paneli ve ziyaretçi detayı', (t) async {
    await ac(t, const Scaffold(body: SohbetZiyaretciPaneli(sohbetId: 1)));
    kontrol(t, 'sağ panel');
    expect(find.textContaining('Ayşe Demir'), findsWidgets);
    await t.pumpWidget(const SizedBox());
    await ac(t, const ZiyaretciDetayEkrani(oturumId: 1));
    kontrol(t, 'ziyaretçi detayı');
    expect(find.textContaining('Ayşe Demir'), findsWidgets);
    await t.pumpWidget(const SizedBox());
  });

  for (final (ad, boyut) in [('telefon', Size(390, 844)), ('tablet dikey', Size(700, 1000))]) {
    testWidgets('görüşme bilgi ekranı açılır ($ad)', (t) async {
      await ac(t, const GorusmeEkrani(sohbetId: 1), boyut: boyut);
      kontrol(t, 'görüşme $ad');
      await t.tap(find.byTooltip('Ziyaretçi bilgisi').first);
      await bekle(t);
      kontrol(t, 'bilgi $ad');
      expect(find.byType(SohbetZiyaretciPaneli), findsOneWidget, reason: 'bilgi paneli açılmadı');
      expect(find.textContaining('Ayşe Demir'), findsWidgets);
      await t.pumpWidget(const SizedBox());
    });
  }

  testWidgets('görüşme bildirimden açılınca başlıkta ziyaretçi adı ve eylem menüsü', (t) async {
    await ac(t, const GorusmeEkrani(sohbetId: 1), boyut: const Size(390, 844));
    expect(find.text('Sohbet #1'), findsNothing, reason: 'başlıkta ad yerine numara');
    expect(find.text('Ayşe Demir'), findsWidgets);
    await t.tap(find.byTooltip('Eylemler'));
    await bekle(t);
    kontrol(t, 'eylemler');
    expect(find.textContaining('kapat'), findsWidgets, reason: 'eylem menüsü açılmadı');
    await t.pumpWidget(const SizedBox());
  });
}
