import 'package:flutter/material.dart';

/// Style "Papan pos ronda": meniru papan jadwal di pos kamling.
/// - Terang: papan kayu dengan kertas tempel.
/// - Gelap: papan tulis kapur hijau tua dengan bingkai kayu.
/// Judul dan nama memakai font tulisan tangan (PatrickHand), teks biasa
/// tetap font standar supaya mudah dibaca.
class TemaPapan {
  TemaPapan._();

  static const fontTangan = 'PatrickHand';

  /// Merah papan nama "POS RONDA", sama di kedua tema.
  static const merahPapan = Color(0xFFB71C1C);

  static ThemeData terang() => _buat(
    brightness: Brightness.light,
    latar: const Color(0xFFE9DCC2), // kayu muda
    kertas: const Color(0xFFFBF6EA), // kertas tempel
    tinta: const Color(0xFF3B2410), // tinta cokelat tua
    kayu: const Color(0xFF6D4C2F), // bingkai kayu
    warna: const WarnaPapan(
      kayu: Color(0xFF6D4C2F),
      hadir: Color(0xFF2E7D32),
      digantikan: Color(0xFF1565C0),
      tidakHadir: Color(0xFFC62828),
      belum: Color(0xFF7A6A58),
      menunggu: Color(0xFFB35900),
    ),
    utama: merahPapan,
    diAtasUtama: Colors.white,
    aksen: const Color(0xFFE9A23B), // emas kentongan
  );

  static ThemeData gelap() => _buat(
    brightness: Brightness.dark,
    latar: const Color(0xFF1F2A24), // papan tulis hijau tua
    kertas: const Color(0xFF2A3830), // bidang papan
    tinta: const Color(0xFFEDEBE3), // kapur putih
    kayu: const Color(0xFF8D6E4C),
    warna: const WarnaPapan(
      kayu: Color(0xFF8D6E4C),
      hadir: Color(0xFF9CD69F),
      digantikan: Color(0xFF9FC9F5),
      tidakHadir: Color(0xFFFF9C94),
      belum: Color(0xFFB9B4A7),
      menunggu: Color(0xFFFFC27A),
    ),
    utama: const Color(0xFFFF8A80), // kapur merah
    diAtasUtama: const Color(0xFF3A0A06),
    aksen: const Color(0xFFF2B84B),
  );

  static ThemeData _buat({
    required Brightness brightness,
    required Color latar,
    required Color kertas,
    required Color tinta,
    required Color kayu,
    required WarnaPapan warna,
    required Color utama,
    required Color diAtasUtama,
    required Color aksen,
  }) {
    final gelap = brightness == Brightness.dark;
    final skema =
        ColorScheme.fromSeed(
          seedColor: merahPapan,
          brightness: brightness,
        ).copyWith(
          primary: utama,
          onPrimary: diAtasUtama,
          tertiary: aksen,
          surface: kertas,
          onSurface: tinta,
          onSurfaceVariant: tinta.withValues(alpha: 0.72),
          surfaceContainerLowest: kertas,
          surfaceContainerLow: kertas,
          surfaceContainer: kertas,
          surfaceContainerHigh: kertas,
          surfaceContainerHighest: kertas,
          outline: kayu,
          outlineVariant: kayu.withValues(alpha: 0.4),
          primaryContainer: gelap
              ? const Color(0xFF3B4A41)
              : const Color(0xFFF3E6C9),
          onPrimaryContainer: tinta,
          secondaryContainer: gelap
              ? const Color(0xFF34443A)
              : const Color(0xFFEFE4CC),
          onSecondaryContainer: tinta,
          tertiaryContainer: gelap
              ? const Color(0xFF4A3A1A)
              : const Color(0xFFFFE7B8),
          onTertiaryContainer: tinta,
          errorContainer: gelap
              ? const Color(0xFF5C1F1B)
              : const Color(0xFFFFDAD4),
          onErrorContainer: gelap
              ? const Color(0xFFFFDAD4)
              : const Color(0xFF5C0D0D),
        );

    // Bingkai kayu tebal dan sudut kecil, seperti papan.
    final bingkai = RoundedRectangleBorder(
      borderRadius: BorderRadius.circular(6),
      side: BorderSide(color: kayu, width: 2),
    );

    final dasar = ThemeData(
      useMaterial3: true,
      brightness: brightness,
      colorScheme: skema,
    );
    final judul = TextStyle(fontFamily: fontTangan, color: tinta);
    final teks = dasar.textTheme.apply(bodyColor: tinta, displayColor: tinta);

    return dasar.copyWith(
      scaffoldBackgroundColor: latar,
      extensions: [warna],
      textTheme: teks.copyWith(
        headlineMedium: teks.headlineMedium
            ?.merge(judul)
            .copyWith(fontSize: 32),
        headlineSmall: teks.headlineSmall?.merge(judul).copyWith(fontSize: 28),
        titleLarge: teks.titleLarge?.merge(judul).copyWith(fontSize: 26),
        titleMedium: teks.titleMedium?.merge(judul).copyWith(fontSize: 21),
      ),
      appBarTheme: AppBarTheme(
        backgroundColor: latar,
        foregroundColor: tinta,
        surfaceTintColor: Colors.transparent,
        centerTitle: false,
        titleTextStyle: judul.copyWith(fontSize: 28),
      ),
      cardTheme: CardThemeData(
        margin: EdgeInsets.zero,
        color: kertas,
        surfaceTintColor: Colors.transparent,
        elevation: 0,
        shape: bingkai,
      ),
      chipTheme: ChipThemeData(
        backgroundColor: kertas,
        side: BorderSide(color: kayu, width: 1.5),
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(4)),
        labelStyle: judul.copyWith(fontSize: 17),
      ),
      listTileTheme: ListTileThemeData(
        titleTextStyle: judul.copyWith(fontSize: 20),
        iconColor: tinta,
      ),
      filledButtonTheme: FilledButtonThemeData(
        style: FilledButton.styleFrom(
          shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(6)),
          textStyle: judul.copyWith(fontSize: 19),
        ),
      ),
      outlinedButtonTheme: OutlinedButtonThemeData(
        style: OutlinedButton.styleFrom(
          foregroundColor: tinta,
          side: BorderSide(color: kayu, width: 1.5),
          shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(6)),
          textStyle: judul.copyWith(fontSize: 19),
        ),
      ),
      textButtonTheme: TextButtonThemeData(
        style: TextButton.styleFrom(
          foregroundColor: gelap ? utama : tinta,
          textStyle: judul.copyWith(fontSize: 19),
        ),
      ),
      floatingActionButtonTheme: FloatingActionButtonThemeData(
        backgroundColor: utama,
        foregroundColor: diAtasUtama,
        // Datar dengan bingkai kayu, tanpa bayangan.
        elevation: 0,
        focusElevation: 0,
        hoverElevation: 0,
        highlightElevation: 0,
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(6),
          side: BorderSide(color: kayu, width: 2),
        ),
        extendedTextStyle: judul.copyWith(fontSize: 19),
      ),
      inputDecorationTheme: InputDecorationTheme(
        filled: true,
        fillColor: kertas,
        border: OutlineInputBorder(
          borderRadius: BorderRadius.circular(6),
          borderSide: BorderSide(color: kayu, width: 1.5),
        ),
        enabledBorder: OutlineInputBorder(
          borderRadius: BorderRadius.circular(6),
          borderSide: BorderSide(color: kayu, width: 1.5),
        ),
      ),
      dialogTheme: DialogThemeData(
        backgroundColor: kertas,
        surfaceTintColor: Colors.transparent,
        shape: bingkai,
        titleTextStyle: judul.copyWith(fontSize: 26),
      ),
      bottomSheetTheme: BottomSheetThemeData(
        backgroundColor: kertas,
        surfaceTintColor: Colors.transparent,
      ),
      popupMenuTheme: PopupMenuThemeData(
        color: kertas,
        surfaceTintColor: Colors.transparent,
        shape: bingkai,
      ),
      dividerTheme: DividerThemeData(color: kayu.withValues(alpha: 0.35)),
      snackBarTheme: SnackBarThemeData(
        behavior: SnackBarBehavior.floating,
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(6)),
      ),
    );
  }
}

/// Warna tambahan yang tidak ada di ColorScheme: bingkai kayu dan warna
/// status. Nilainya beda untuk tema terang dan gelap supaya tetap kontras.
/// Dipanggil lewat `WarnaPapan.of(context)`.
@immutable
class WarnaPapan extends ThemeExtension<WarnaPapan> {
  const WarnaPapan({
    required this.kayu,
    required this.hadir,
    required this.digantikan,
    required this.tidakHadir,
    required this.belum,
    required this.menunggu,
  });

  final Color kayu;
  final Color hadir;
  final Color digantikan;
  final Color tidakHadir;
  final Color belum;
  final Color menunggu;

  /// Kalau tema tidak punya WarnaPapan (misalnya di test), pakai versi terang.
  static WarnaPapan of(BuildContext context) =>
      Theme.of(context).extension<WarnaPapan>() ??
      TemaPapan.terang().extension<WarnaPapan>()!;

  @override
  WarnaPapan copyWith({
    Color? kayu,
    Color? hadir,
    Color? digantikan,
    Color? tidakHadir,
    Color? belum,
    Color? menunggu,
  }) => WarnaPapan(
    kayu: kayu ?? this.kayu,
    hadir: hadir ?? this.hadir,
    digantikan: digantikan ?? this.digantikan,
    tidakHadir: tidakHadir ?? this.tidakHadir,
    belum: belum ?? this.belum,
    menunggu: menunggu ?? this.menunggu,
  );

  @override
  WarnaPapan lerp(WarnaPapan? other, double t) {
    if (other == null) return this;
    return WarnaPapan(
      kayu: Color.lerp(kayu, other.kayu, t)!,
      hadir: Color.lerp(hadir, other.hadir, t)!,
      digantikan: Color.lerp(digantikan, other.digantikan, t)!,
      tidakHadir: Color.lerp(tidakHadir, other.tidakHadir, t)!,
      belum: Color.lerp(belum, other.belum, t)!,
      menunggu: Color.lerp(menunggu, other.menunggu, t)!,
    );
  }
}
