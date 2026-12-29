import 'package:flutter/material.dart';
import 'package:flutter_localizations/flutter_localizations.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:hayya_nsaffer/domain/models/core_models.dart';
import 'package:hayya_nsaffer/domain/models/visual_layout_models.dart';
import 'package:hayya_nsaffer/presentation/widgets/visual_layout_section.dart';

/// اختبارات Widget حقيقية لمحرك عرض مصمم التطبيق المرئي.
///
/// تتحقق من مطابقة سلوك المرجع الأصلي `DynamicVisualLayoutSection.kt`
/// (الأنواع، أشكال الأزرار، الفاصل، الربط الحي «بدون بيانات وهمية»، RTL/LTR، الإجراءات).
void main() {
  Widget wrap(Widget child, {bool isArabic = true}) {
    return MaterialApp(
      locale: Locale(isArabic ? 'ar' : 'en'),
      supportedLocales: const [Locale('ar'), Locale('en')],
      localizationsDelegates: const [
        GlobalMaterialLocalizations.delegate,
        GlobalWidgetsLocalizations.delegate,
        GlobalCupertinoLocalizations.delegate,
      ],
      home: Scaffold(body: SingleChildScrollView(child: child)),
    );
  }

  VisualLayoutElement element(
    String id,
    String type, {
    int sortOrder = 0,
    bool isVisible = true,
    VisualLayoutProps props = const VisualLayoutProps(),
  }) => VisualLayoutElement(
    id: id,
    type: type,
    sortOrder: sortOrder,
    isVisible: isVisible,
    props: props,
  );

  VisualLayoutScreen screen(List<VisualLayoutElement> elements) =>
      VisualLayoutScreen(screenKey: 'home', elements: elements);

  const trips = <TripSummary>[
    TripSummary(
      id: '77',
      carrierName: 'شركة النخبة',
      originCityName: 'صنعاء',
      destinationCityName: 'عدن',
      departureTime: '2026-12-27 08:00:00',
      arrivalTime: '2026-12-27 14:30:00',
      priceAmount: 180,
      currencyCode: 'SAR',
      availableSeats: 9,
      totalSeats: 40,
    ),
  ];

  const cities = <CityOption>[
    CityOption(id: '1', name: 'صنعاء', nameEn: 'Sanaa'),
  ];

  testWidgets('لا يرسم شيئًا عند غياب التصميم أو عند تصميم فارغ', (
    tester,
  ) async {
    await tester.pumpWidget(
      wrap(
        VisualLayoutSection(layout: null, isArabic: true, onAction: (_, __) {}),
      ),
    );
    expect(find.byType(VisualLayoutSection), findsOneWidget);

    await tester.pumpWidget(
      wrap(
        VisualLayoutSection(
          layout: screen(const []),
          isArabic: true,
          onAction: (_, __) {},
        ),
      ),
    );
    expect(find.byType(Card), findsNothing);
  });

  testWidgets('يعرض بطاقة إعلان بعنوان ونص حسب اللغة (مرجع: announcement)', (
    tester,
  ) async {
    await tester.pumpWidget(
      wrap(
        VisualLayoutSection(
          layout: screen([
            element(
              'a1',
              'announcement',
              props: const VisualLayoutProps(
                titleAr: 'مرحبًا بك',
                titleEn: 'Welcome',
                bodyAr: 'احجز الآن',
                bodyEn: 'Book now',
              ),
            ),
          ]),
          isArabic: true,
          onAction: (_, __) {},
        ),
      ),
    );
    expect(find.text('مرحبًا بك'), findsOneWidget);
    expect(find.text('احجز الآن'), findsOneWidget);
    expect(find.text('Welcome'), findsNothing);
  });

  testWidgets('يحترم اللغة الإنجليزية عند isArabic=false', (tester) async {
    await tester.pumpWidget(
      wrap(
        VisualLayoutSection(
          layout: screen([
            element(
              'a1',
              'text',
              props: const VisualLayoutProps(
                titleAr: 'عربي',
                titleEn: 'English',
              ),
            ),
          ]),
          isArabic: false,
          onAction: (_, __) {},
        ),
        isArabic: false,
      ),
    );
    expect(find.text('English'), findsOneWidget);
    expect(find.text('عربي'), findsNothing);
  });

  testWidgets(
    'يعرض العنصر المخفي ولا يعرضه حسب is_visible، ويرتّب حسب sort_order',
    (tester) async {
      await tester.pumpWidget(
        wrap(
          VisualLayoutSection(
            layout: screen([
              element(
                'hidden',
                'text',
                isVisible: false,
                props: const VisualLayoutProps(titleAr: 'مخفي'),
              ),
              element(
                'second',
                'text',
                sortOrder: 2,
                props: const VisualLayoutProps(titleAr: 'الثاني'),
              ),
              element(
                'first',
                'text',
                sortOrder: 1,
                props: const VisualLayoutProps(titleAr: 'الأول'),
              ),
            ]),
            isArabic: true,
            onAction: (_, __) {},
          ),
        ),
      );
      expect(find.text('مخفي'), findsNothing);
      final firstY = tester.getTopLeft(find.text('الأول')).dy;
      final secondY = tester.getTopLeft(find.text('الثاني')).dy;
      expect(firstY, lessThan(secondY));
    },
  );

  testWidgets('يعرض الفاصل كعنصر Divider (مرجع: divider)', (tester) async {
    await tester.pumpWidget(
      wrap(
        VisualLayoutSection(
          layout: screen([element('d1', 'divider')]),
          isArabic: true,
          onAction: (_, __) {},
        ),
      ),
    );
    expect(find.byType(Divider), findsOneWidget);
  });

  testWidgets(
    'الأزرار: rounded/square/pill تُعرض ElevatedButton و outline تُعرض OutlinedButton',
    (tester) async {
      await tester.pumpWidget(
        wrap(
          VisualLayoutSection(
            layout: screen([
              element(
                'b1',
                'button',
                props: const VisualLayoutProps(
                  titleAr: 'متابعة',
                  buttonShape: 'rounded',
                ),
              ),
            ]),
            isArabic: true,
            onAction: (_, __) {},
          ),
        ),
      );
      expect(find.byType(ElevatedButton), findsOneWidget);
      expect(find.byType(OutlinedButton), findsNothing);

      await tester.pumpWidget(
        wrap(
          VisualLayoutSection(
            layout: screen([
              element(
                'b2',
                'button',
                props: const VisualLayoutProps(
                  titleAr: 'خارجي',
                  buttonShape: 'outline',
                ),
              ),
            ]),
            isArabic: true,
            onAction: (_, __) {},
          ),
        ),
      );
      expect(find.byType(OutlinedButton), findsOneWidget);
      expect(find.byType(ElevatedButton), findsNothing);
    },
  );

  testWidgets('الزر بلا عنوان يعرض تسمية افتراضية صادقة (متابعة/Continue)', (
    tester,
  ) async {
    await tester.pumpWidget(
      wrap(
        VisualLayoutSection(
          layout: screen([element('b3', 'button')]),
          isArabic: true,
          onAction: (_, __) {},
        ),
      ),
    );
    expect(find.text('متابعة'), findsOneWidget);
  });

  testWidgets('ينفّذ الإجراء الآمن مع الرابط عند النقر على الزر', (
    tester,
  ) async {
    String? capturedAction;
    String? capturedUrl;
    await tester.pumpWidget(
      wrap(
        VisualLayoutSection(
          layout: screen([
            element(
              'b9',
              'button',
              props: const VisualLayoutProps(
                titleAr: 'افتح',
                action: VisualActions.externalUrl,
                actionUrl: 'https://example.com',
              ),
            ),
          ]),
          isArabic: true,
          onAction: (a, u) {
            capturedAction = a;
            capturedUrl = u;
          },
        ),
      ),
    );
    await tester.tap(find.byType(ElevatedButton));
    await tester.pump();
    expect(capturedAction, VisualActions.externalUrl);
    expect(capturedUrl, 'https://example.com');
  });

  group('الربط الحي بمصادر البيانات الحقيقية', () {
    testWidgets('upcoming_trips: يعرض رحلات حقيقية قادمة من الـ API', (
      tester,
    ) async {
      await tester.pumpWidget(
        wrap(
          VisualLayoutSection(
            layout: screen([
              element(
                't1',
                'trip_card',
                props: const VisualLayoutProps(
                  dataSource: VisualDataSources.upcomingTrips,
                ),
              ),
            ]),
            isArabic: true,
            onAction: (_, __) {},
            liveTrips: trips,
          ),
        ),
      );
      expect(find.text('صنعاء ← عدن'), findsOneWidget);
      expect(find.textContaining('شركة النخبة'), findsOneWidget);
    });

    testWidgets(
      'upcoming_trips: حالات التحميل والخطأ والفراغ دون بيانات وهمية',
      (tester) async {
        await tester.pumpWidget(
          wrap(
            VisualLayoutSection(
              layout: screen([
                element(
                  't2',
                  'trip_card',
                  props: const VisualLayoutProps(
                    dataSource: VisualDataSources.upcomingTrips,
                  ),
                ),
              ]),
              isArabic: true,
              onAction: (_, __) {},
              isLoadingTrips: true,
            ),
          ),
        );
        expect(find.text('جارٍ تحميل الرحلات...'), findsOneWidget);
        expect(find.byType(CircularProgressIndicator), findsOneWidget);

        await tester.pumpWidget(
          wrap(
            VisualLayoutSection(
              layout: screen([
                element(
                  't3',
                  'trip_card',
                  props: const VisualLayoutProps(
                    dataSource: VisualDataSources.upcomingTrips,
                  ),
                ),
              ]),
              isArabic: true,
              onAction: (_, __) {},
              tripsError: 'تعذّر الاتصال بالخادم',
            ),
          ),
        );
        expect(find.text('تعذّر الاتصال بالخادم'), findsOneWidget);

        await tester.pumpWidget(
          wrap(
            VisualLayoutSection(
              layout: screen([
                element(
                  't4',
                  'trip_card',
                  props: const VisualLayoutProps(
                    dataSource: VisualDataSources.upcomingTrips,
                  ),
                ),
              ]),
              isArabic: true,
              onAction: (_, __) {},
            ),
          ),
        );
        expect(find.text('لا توجد رحلات قادمة حاليًا.'), findsOneWidget);
      },
    );

    testWidgets('destinations: يعرض المدن وينفّذ الاختيار', (tester) async {
      CityOption? selected;
      await tester.pumpWidget(
        wrap(
          VisualLayoutSection(
            layout: screen([
              element(
                'd1',
                'destination_card',
                props: const VisualLayoutProps(
                  dataSource: VisualDataSources.destinations,
                ),
              ),
            ]),
            isArabic: true,
            onAction: (_, __) {},
            liveDestinations: cities,
            onSelectDestination: (c) => selected = c,
          ),
        ),
      );
      expect(find.text('صنعاء'), findsOneWidget);
      await tester.tap(find.text('صنعاء'));
      await tester.pump();
      expect(selected?.id, '1');
    });

    testWidgets('companies: تُشتقّ من رحلات حقيقية فقط', (tester) async {
      await tester.pumpWidget(
        wrap(
          VisualLayoutSection(
            layout: screen([
              element(
                'c1',
                'company_card',
                props: const VisualLayoutProps(
                  dataSource: VisualDataSources.companies,
                ),
              ),
            ]),
            isArabic: true,
            onAction: (_, __) {},
            liveTrips: trips,
          ),
        ),
      );
      expect(find.text('شركة النخبة'), findsOneWidget);
    });

    testWidgets('offers: يعرض ملاحظة فراغ صادقة (لا نقطة نهاية مخصّصة بعد)', (
      tester,
    ) async {
      await tester.pumpWidget(
        wrap(
          VisualLayoutSection(
            layout: screen([
              element(
                'o1',
                'offer_card',
                props: const VisualLayoutProps(
                  dataSource: VisualDataSources.offers,
                ),
              ),
            ]),
            isArabic: true,
            onAction: (_, __) {},
          ),
        ),
      );
      expect(find.text('لا توجد عروض متاحة حاليًا.'), findsOneWidget);
    });
  });

  group('parseSafeHexColor (مطابق للمرجع parseSafeHexColor)', () {
    test('يحوّل الألوان الصحيحة ويعيد fallback عند غير الصالحة', () {
      const fallback = Colors.black;
      expect(parseSafeHexColor('#FFFFFF', fallback), const Color(0xFFFFFFFF));
      expect(parseSafeHexColor('007BFF', fallback), const Color(0xFF007BFF));
      expect(parseSafeHexColor('red', fallback), fallback);
      expect(parseSafeHexColor('#12', fallback), fallback);
      expect(parseSafeHexColor('', fallback), fallback);
    });
  });
}
