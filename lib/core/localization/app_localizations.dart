import 'package:flutter/widgets.dart';

/// Lightweight localization: Indonesian (default) and English.
///
/// Keys are plain strings grouped by feature. Placeholders use `{name}` and are
/// substituted via [AppLocalizations.text] arguments.
class AppLocalizations {
  AppLocalizations(this.locale);

  final Locale locale;

  static AppLocalizations of(BuildContext context) =>
      Localizations.of<AppLocalizations>(context, AppLocalizations)!;

  static const LocalizationsDelegate<AppLocalizations> delegate =
      _AppLocalizationsDelegate();

  static const supportedLocales = [Locale('id'), Locale('en')];

  String text(String key, [Map<String, String> args = const {}]) {
    var value =
        _values[locale.languageCode]?[key] ?? _values['id']![key] ?? key;
    args.forEach((k, v) => value = value.replaceAll('{$k}', v));
    return value;
  }

  /// Exposed for locale-parity tests.
  static Map<String, Map<String, String>> get values => _values;

  static const Map<String, Map<String, String>> _values = {
    'id': {
      'mpa_average': 'Rata-rata indeks',
      'mpa_highest': 'Indeks tertinggi',
      'mpa_lowest': 'Indeks terendah',
      'mpa_name': 'Nama A-Z',
      'mpa_legend': 'Cara membaca indeks',
      'mpa_risk': 'Rentan',
      'mpa_watch': 'Waspada',
      'mpa_healthy': 'Sehat',
      'mpa_up': 'Naik',
      'mpa_down': 'Turun',
      'mpa_stable': 'Stabil',
      'mpa_survey': 'Survei',
      'mpa_pressure': 'Tekanan',
      'mpa_low': 'Rendah',
      'mpa_medium': 'Sedang',
      'mpa_high': 'Tinggi',
      'mpa_allow': 'Boleh',
      'mpa_ban': 'Tidak boleh',
      'mpa_threat': 'Ancaman utama',
      'mpa_patrol': 'Status pengawasan',
      'mpa_related': 'Proyek terkait',
      'mpa_report': 'Lapor temuan',
      'explore.conservation': 'Konservasi Laut',
      'mpa_title': 'Kawasan Konservasi Laut',
      'restoration_title': 'Restorasi Ekosistem',
      'mpa_search': 'Nama atau wilayah',
      'mpa_zone': 'Jenis zona',
      'mpa_ecosystem': 'Ekosistem',
      'mpa_core': 'Inti',
      'mpa_limited': 'Pemanfaatan Terbatas',
      'mpa_summary': '{count} kawasan · total {area} km²',
      'mpa_empty': 'Kawasan tidak ditemukan',
      'mpa_suggestion': 'Coba nama atau wilayah lain, atau ubah pilihan filter.',
      'mpa_error': 'Daftar kawasan gagal dimuat.',
      // --- Common ---
      'common.retry': 'Coba lagi',
      'common.loading': 'Memuat...',
      'common.continue': 'Lanjut',
      'common.next': 'Berikutnya',
      'common.cancel': 'Batal',
      'common.close': 'Tutup',
      'common.back': 'Kembali',
      'common.comingSoon':
          'Halaman ini akan tersedia pada subproyek berikutnya.',
      'common.error': 'Terjadi kesalahan.',
      'common.errorRetry': 'Gagal memuat. Periksa koneksi Anda.',

      // --- Shell / navigation ---
      // `nav.*.description` is the one-line purpose of a tab, owned by the App
      // Shell tab configuration and reused by placeholder tab pages.
      'nav.jelajahi': 'Jelajahi',
      'nav.aksi': 'Aksi',
      'nav.aksi.description':
          'Lapor, pantau, dan dukung aksi bersama untuk laut.',
      'nav.transparency': 'Transparansi',
      'nav.transparency.description': 'Lihat ke mana donasi mengalir, terbuka untuk semua tanpa perlu login.',
      'nav.grants': 'Hibah',
      'nav.impact': 'Dampakku',
      'nav.impact.description':
          'Lihat dampak dari donasi yang sudah kamu berikan.',
      'nav.profile': 'Profil',
      'nav.profile.description':
          'Kelola akun dan pengaturanmu, serta akses proposal, notifikasi, '
          'dan materi belajar.',
      'shell.offline': 'Mode offline - menampilkan data tersimpan',
      'shell.notifications': 'Notifikasi',

      // --- Detail placeholders (part 3) ---
      // Verification pages for routes registered in Part 3; the parameter
      // label is identical in both locales so tests can lock onto it.
      'detail.action': 'Detail Aksi',
      'detail.learn': 'Belajar',
      'detail.report': 'Lapor Temuan',
      'detail.myReports': 'Laporan Saya',
      'detail.myActions': 'Aksi Saya',
      'detail.communityApply': 'Ajukan Aksi Komunitas',
      'detail.donationTrace': 'Jejak Dukungan',
      'placeholder.paramValue': '{name}: {value}',

      // --- Learn (P16) ---
      // Article titles, summaries and content live in
      // `assets/mock/education.json` (bilingual). Only the page chrome and
      // category names are localized here.
      'learn.title': 'Belajar',
      'learn.tab.articles': 'Artikel',
      'learn.tab.infographics': 'Infografis',
      'learn.tab.quiz': 'Kuis',
      'learn.readingTime': '{n} menit baca',
      'learn.category.all': 'Semua',
      'learn.category.polusi': 'Polusi',
      'learn.category.ekosistem': 'Ekosistem',
      'learn.category.perikanan_berkelanjutan': 'Perikanan Berkelanjutan',
      'learn.category.kawasan_konservasi': 'Kawasan Konservasi',
      'learn.infographics.body': 'Infografis visual sedang disiapkan. Sementara itu, kamu bisa membaca artikel di tab Artikel.',
      'learn.quiz.body':
          'Kuis interaktif akan tersedia setelah materi artikel lengkap.',
      'p16_detail_title': 'Detail Artikel',
      'p16_share': 'Bagikan',
      'p16_share_copied': 'Tautan disalin',
      'p16_published': 'Diterbitkan {date}',
      'p16_reading_time': '{n} menit baca',
      'p16_category.polusi': 'Polusi',
      'p16_category.ekosistem': 'Ekosistem',
      'p16_category.perikanan_berkelanjutan': 'Perikanan Berkelanjutan',
      'p16_category.kawasan_konservasi': 'Kawasan Konservasi',
      'p16_save': 'Simpan artikel',
      'p16_remove_saved': 'Hapus dari tersimpan',
      'p16_saved': 'Tersimpan',
      'p16_empty_saved': 'Belum ada artikel tersimpan.',
      'p16_save_failed': 'Artikel gagal disimpan.',
      'p16_remove_saved_failed': 'Artikel gagal dihapus dari tersimpan.',
      'p16_saved_load_failed': 'Artikel tersimpan gagal dibaca.',
      'p16_article_not_found': 'Artikel tidak ditemukan.',
      'p16_image_unavailable': 'Gambar tidak tersedia',
      'learn.emptyCategory': 'Belum ada artikel dalam kategori ini.',
      'learn.readMore': 'Baca selengkapnya',
      'learn.byAuthor': 'Oleh {author}',

      // --- Login prompt ---
      'login.prompt.title': 'Fitur ini butuh masuk',
      'login.prompt.body':
          'Masuk untuk melanjutkan. Anda akan kembali ke halaman ini.',
      'login.prompt.button': 'Masuk',

      // --- My Impact (P09) ---
      'impact.greeting': 'Hai, {name}',
      'impact.greetingFallback': 'Sahabat Laut',
      'impact.subtitle': 'Terima kasih sudah ikut menjaga laut bersama kami.',
      'impact.stat.reports': 'Laporan Dikirim',
      'impact.stat.reports.description': 'Laporan yang kamu kirim',
      'impact.stat.actions': 'Aksi Diikuti',
      'impact.stat.actions.description': 'Aksi komunitas yang kamu ikuti',
      'impact.stat.waste': 'Sampah Terkumpul',
      'impact.stat.waste.description':
          'Total estimasi dari laporan dan aksi kamu',
      'impact.stat.support': 'Total Dukungan',
      'impact.stat.support.description': 'Total donasi kamu ke semua proyek',
      'impact.unit.kg': 'kg',
      'impact.goal.title': 'Target Bulan Ini',
      'impact.goal.progress': '{current} dari {target} kontribusi',
      'impact.range.sixMonths': '6 bulan',
      'impact.range.oneYear': '1 tahun',
      'impact.range.lastMonths': '{months} bulan terakhir',
      'impact.history.title': 'Riwayat Kontribusi',
      'impact.history.counts': '{reports} laporan · {actions} aksi',
      'impact.history.more': 'Muat lebih banyak',
      'impact.history.detail': 'Rincian bulan',
      'impact.history.reports': 'Lihat Laporan Saya',
      'impact.history.actions': 'Lihat Aksi Saya',
      'impact.chart.title': 'Kontribusi per Bulan',
      'impact.chart.subtitle': 'Jumlah laporan dan aksi yang kamu ikuti dalam {months} bulan terakhir.',
      'impact.chart.tooltip': '{month}: {n} kontribusi',
      'impact.empty.message': 'Kamu belum punya kontribusi. Mulai dengan melaporkan temuan di sekitarmu.',
      'impact.loadError':
          'Gagal memuat kontribusi. Periksa koneksi lalu coba lagi.',
      'impact.summary.period': 'Ringkasan {months} bulan',
      'impact.summary.periodRange': '{months} bulan terakhir · {range}',
      'impact.summary.achievementLabel': 'Cara dampak ini dicapai',
      'impact.summary.contextLabel': 'Konteks tambahan',
      'impact.chart.measure': 'Jumlah laporan dan aksi yang diikuti per bulan',
      'impact.chart.summary.total': 'Total kontribusi',
      'impact.chart.summary.totalValue': '{count} kontribusi',
      'impact.chart.summary.average': 'Rata-rata per bulan',
      'impact.chart.summary.averageValue': '{value} / bulan',
      'impact.chart.summary.peak': 'Bulan tertinggi',
      'impact.chart.summary.peakValue': '{month} ({count})',
      'impact.badges.summary': '{unlocked} dari {total} jenis lencana terbuka',
      'impact.badges.close': 'Tutup',
      'impact_badges_title': 'Lencana Saya',
      'impact_badge_first_report': 'Pelapor Pertama',
      'impact_badge_five_reports': '5 Laporan',
      'impact_badge_action': 'Peserta Aksi',
      'impact_badge_first_requirement': 'Kirim minimal 1 laporan',
      'impact_badge_five_requirement': 'Kirim 5 laporan',
      'impact_badge_action_requirement': 'Ikuti minimal 1 aksi',
      'impact_badge_open': 'Terbuka',
      'impact_badge_locked': 'Terkunci',
      'impact_badge_detail': 'Detail Lencana',
      'impact_badge_progress': '{current} dari {target} · {percent}%',

      // --- Categories / interests ---
      'cat.semua': 'Semua',
      'cat.penyu': 'Penyu',
      'cat.karang': 'Karang',
      'cat.mangrove': 'Mangrove',
      'cat.mamalia_laut': 'Mamalia laut',
      'cat.lamun': 'Lamun',
      'cat.tersimpan': 'Tersimpan',
      // Revised interest set (P01 part 4). The old categories above stay:
      // `assets/mock/projects.json` and filters.json still speak them.
      'cat.sampah_laut': 'Sampah Laut',
      'cat.terumbu_karang': 'Terumbu Karang',
      'cat.perikanan': 'Perikanan Berkelanjutan',
      'cat.satwa_laut': 'Satwa Laut',

      // --- Onboarding (P01) ---
      'p01.intro.title': 'Jaga laut, mulai dari pesisir terdekatmu',
      'p01.intro.body':
          'Laporkan sampah atau kerusakan pesisir, pantau aksi komunitas, dan '
          'dukung proyek konservasi.',
      'p01.signIn.title': 'Masuk agar laporan dan dukunganmu tersimpan',
      'p01.signIn.body':
          'Akun dipakai untuk mengirim laporan, mendaftar aksi, dan berdonasi. '
          'Sebagai tamu, kamu tetap bisa menjelajah proyek dan aksi.',
      'p01.signIn.action': 'Masuk atau daftar',
      'p01.signIn.guest': 'Lanjut sebagai tamu',
      'p01.interests.title': 'Topik yang kamu pedulikan',
      'p01.interests.intro':
          'Opsional. Proyek terkait muncul lebih dulu di Jelajahi. Bisa diubah '
          'di Pengaturan.',
      'p01.interests.editIntro':
          'Proyek dari topik pilihanmu muncul lebih dulu di Jelajahi.',
      'p01.interests.save': 'Simpan minat',
      'p01.interests.saveError': 'Minat belum tersimpan. Coba lagi.',
      // DRAFT(P01-copy): category explanations await team approval. They name
      // only the project categories currently mapped in InterestCategories;
      // `sampah_laut` has no projects and `perikanan` still maps to `lamun`.
      'p01.interests.info.title': 'Tentang Minat',
      'p01.interests.info.button': 'Tentang minat',
      'p01.interests.info.sampah_laut':
          'Belum ada proyek sampah laut di Jelajahi, jadi minat ini belum '
          'mengubah urutan proyek.',
      'p01.interests.info.terumbu_karang':
          'Proyek pemulihan terumbu karang di Pramuka, Bunaken, dan '
          'Karimunjawa akan muncul lebih dulu.',
      'p01.interests.info.mangrove':
          'Proyek konservasi mangrove di Muara Angke, Makassar, dan Delta '
          'Mahakam akan muncul lebih dulu.',
      'p01.interests.info.perikanan':
          'Saat ini minat ini menampilkan proyek restorasi lamun; proyek '
          'khusus perikanan belum tersedia di Jelajahi.',
      'p01.interests.info.satwa_laut':
          'Proyek penyu dan mamalia laut, dari peneluruhan hingga '
          'penyelamatan paus dan lumba-lumba, akan muncul lebih dulu.',

      // --- Auth (P02) ---
      // The title lives in the body heading, not the app bar. Email and phone
      // share one page, so the heading is not tied to either field.
      'auth.title': 'Selamat datang di BlueTrack',
      'auth.subtitle': 'Lanjutkan dengan email atau nomor telepon.',
      'auth.identifier.countryCode': 'Kode negara',
      'auth.identifier.label': 'Email atau nomor telepon',
      'auth.identifier.hint': 'nama@email.com atau 8123456789',
      'auth.email.invalid': 'Format email tidak valid',
      'auth.phone.invalid': 'Nomor telepon tidak valid',
      'auth.identifier.missing': 'Masukkan email atau nomor telepon.',
      'auth.otp.title': 'Masukkan kode verifikasi',
      'auth.otp.subtitle': 'Kode dikirim ke {target}',
      'auth.otp.mismatch': 'Kode tidak cocok',
      'auth.otp.attemptsLeft': 'Sisa percobaan: {n}',
      'auth.otp.locked':
          'Terlalu banyak percobaan. Kirim ulang kode untuk melanjutkan.',
      'auth.otp.resendPrompt': 'Belum menerima kode?',
      'auth.otp.resendIn': 'Kirim ulang dalam {s} detik',
      'auth.otp.resend': 'Kirim ulang kode',
      'auth.otp.sent': 'Kode verifikasi terkirim (mock: 123456)',
      'auth.verify': 'Verifikasi',
      // Keep consent as a distinct, required checkbox before each next step.
      'auth.consent.lead': 'Saya menyetujui',
      'auth.consent.semantic':
          'Setuju dengan Kebijakan Privasi dan Syarat & Ketentuan',
      'auth.consent.required': 'Centang persetujuan untuk melanjutkan.',
      'auth.privacyPolicy': 'Kebijakan Privasi',
      'auth.privacy.and': 'dan',
      'auth.terms': 'Syarat\u00a0&\u00a0Ketentuan',

      // --- Explore (P03) ---
      'explore.title': 'Jelajahi',
      'explore.moreActions': 'Menu lainnya',
      'explore.forYou': 'Untuk minatmu',
      'explore.noInterestMatch':
          'Belum ada proyek untuk minat yang kamu pilih. '
          'Lihat semua proyek di bawah.',
      'explore.updateInterests': 'Ubah minat',
      'explore.mockNotice': 'Jarak dihitung dari lokasi contoh',
      'p03_saveFailed': 'Gagal menyimpan proyek',
      'explore.forYouPosition': 'Proyek {n} dari {total}',
      'explore.allProjects': 'Semua proyek',
      'explore.savedProjects': 'Proyek tersimpan',
      'explore.moreProjects': 'Proyek lainnya',
      'explore.projectCount': '{n} proyek',
      'explore.projectCountOne': '1 proyek',
      'explore.viewList': 'Daftar',
      'explore.viewMap': 'Peta',
      'explore.empty.title': 'Tidak ada proyek',
      'explore.empty.body':
          'Tidak ada proyek yang cocok dengan kata kunci atau filter ini.',
      'explore.emptySaved.title': 'Belum ada proyek tersimpan',
      'explore.emptySaved.body':
          'Ketuk ikon bookmark di Detail Proyek untuk menyimpan proyek '
          'dan membukanya saat offline.',
      'explore.emptySavedFiltered.title':
          'Tidak ada proyek tersimpan yang cocok',
      'explore.emptySavedFiltered.category':
          'Tidak ada proyek tersimpan di kategori {category}',
      'explore.emptySavedFiltered.search':
          'Tidak ada proyek tersimpan yang cocok dengan pencarian. '
          'Hapus kata kunci untuk melihat semuanya.',
      'explore.savedFilter.on': 'Tampilkan proyek tersimpan',
      'explore.savedFilter.off': 'Tampilkan semua proyek',
      'explore.resetFilter': 'Atur ulang filter',
      'explore.viewAll': 'Lihat semua proyek',
      'explore.showAllSaved': 'Tampilkan semua proyek tersimpan',
      'explore.mapUnavailable': 'Mode peta belum tersedia pada subproyek ini.',

      // P03 map, filters and offline collection. New keys use the `p03_`
      // prefix; the `explore.*` keys above stay for the list page.
      'p03_filter_action': 'Filter',
      'p03_filter_category': 'Kategori',
      'p03_filter_distance': 'Jarak',
      'p03_distance_reference': 'Jarak dari {place}',
      'p03_distance_semua': 'Semua',
      'p03_distance_dekat': '<250 km',
      'p03_distance_sedang': '250–1000 km',
      'p03_distance_jauh': '>1000 km',
      'p03_filter_condition': 'Status kondisi',
      'p03_condition_baik': 'Baik',
      'p03_condition_pemantauan': 'Perlu pemantauan',
      'p03_condition_kritis': 'Kritis',
      'p03_filter_reset': 'Atur ulang',
      'p03_filter_apply': 'Terapkan',
      'p03_filter_active': '{n} filter aktif',
      'p03_map_layer_conservation': 'Kawasan konservasi',
      'p03_map_count': '{n} proyek di peta',
      'p03_map_cluster': '{n} proyek berdekatan',
      'p03_map_empty': 'Tidak ada proyek di peta untuk filter ini.',
      'p03_map_open_project': 'Lihat proyek',
      'p03_map_zoom_in': 'Perbesar peta',
      'p03_map_zoom_out': 'Perkecil peta',
      'p03_map_distance': '{n} km dari {place}',
      'p03_save': 'Simpan proyek',
      'p03_saved': 'Hapus dari tersimpan',
      'p03_save_failed': 'Gagal menyimpan proyek. Coba lagi.',
      'p03_map_condition': 'Kondisi',
      'p03_offline_empty_title': 'Belum ada proyek tersimpan',
      'p03_offline_empty_body':
          'Simpan proyek saat online agar bisa dibuka kembali tanpa koneksi.',
      'p03_offline_reload': 'Muat ulang daftar tersimpan',
      'p03_simulate_offline': 'Simulasikan offline',
      'p03_category_label': 'Kategori',
      'p03_category_pick': 'Pilih kategori',
      'p03_clear_all': 'Hapus semua',
      'p03_filter_title': 'Filter',
      'p03_filter_close': 'Tutup filter',
      'p03_filter_all': 'Semua',
      'p03_filter_condition_helper': 'Status pemantauan proyek',
      'p03_filter_result_count': 'Tampilkan {n} proyek',
      'p03_filter_zero_hint':
          'Tidak ada proyek yang cocok dengan kombinasi ini.',
      'p03_percent_funded': '{n}% terkumpul',
      'p03_percent_compact': '{n}%',
      'p03_no_donation': 'Belum ada donasi',
      'p03_reached': 'Tercapai',
      'p03_map_legend': 'Keterangan kondisi',
      'p03_search_hint': 'Cari proyek atau organisasi',
      'p03_search_hint_short': 'Cari proyek',

      // --- Project detail (P04) ---
      'project.tab.about': 'Tentang',
      'p04_tab_funding': 'Pendanaan',
      'project.tab.reports': 'Laporan',
      'project.tab.reviews': 'Ulasan',
      'project.raised': 'Terkumpul',
      'project.percent_reached': '{n} tercapai',
      'project.target': 'Target',
      'project.remaining': 'Masih dibutuhkan',
      'project.remaining_hint': 'Target dikurangi dana terkumpul',
      'project.donate': 'Donasi',
      'project.location': 'Lokasi proyek',
      'project.funding.item': 'Pos pendanaan',
      'project.funding.amount': 'Jumlah',
      'project.funding.percent': 'Porsi',
      'project.funding.total': 'Total',
      'project.reports.empty': 'Belum ada laporan.',
      'project.reviews.empty': 'Belum ada ulasan.',

      // --- P04 reports ---
      'p04_period_label': 'Periode',
      'p04_period_1m': '1 bulan',
      'p04_period_3m': '3 bulan',
      'p04_period_6m': '6 bulan',
      'p04_period_all': 'Semua',
      'p04_metrics_title': 'Ringkasan kondisi',
      'p04_metric_waste_label': 'Total estimasi sampah',
      'p04_metric_area_label': 'Total luas terdampak',
      'p04_metric_verified_label': 'Laporan terverifikasi',
      'p04_metric_waste_value': '{value} kg',
      'p04_metric_area_value': '{value} m²',
      'p04_metric_count_value': '{value}',
      'p04_chart_title': 'Tren kondisi lokasi',
      'p04_chart_subtitle': 'Rata-rata tingkat keparahan laporan terverifikasi',
      'p04_chart_hint': 'Makin rendah makin baik',
      'p04_chart_empty': 'Belum cukup data untuk menampilkan tren.',
      'p04_chart_tooltip': '{month} · skor {value}\n{n} laporan',
      'p04_severity_low': 'Ringan',
      'p04_severity_medium': 'Sedang',
      'p04_severity_high': 'Berat',
      'p04_status_submitted': 'Terkirim',
      'p04_status_verified': 'Diverifikasi',
      'p04_status_followed_up': 'Ditindaklanjuti',
      'p04_status_completed': 'Selesai',
      'p04_category_marine_debris': 'Sampah laut',
      'p04_category_damaged_reef': 'Terumbu rusak',
      'p04_category_deforested_mangrove': 'Mangrove gundul',
      'p04_category_destructive_fishing': 'Tangkapan merusak',
      'p04_category_affected_wildlife': 'Satwa terdampak',
      'p04_reports_title': 'Laporan warga',
      'p04_reports_empty': 'Belum ada laporan terverifikasi pada periode ini.',
      'p04_reports_load_more': 'Muat lebih banyak',
      'p04_reports_error': 'Gagal memuat laporan.',
      'p04_reports_count': '{n} laporan',
      'p04_reports_count_one': '{n} laporan',
      'p04_report_view_detail': 'Lihat detail',
      'p04_detail_title': 'Detail laporan',
      'p04_detail_close': 'Tutup',
      'p04_detail_reporter': 'Pelapor',
      'p04_detail_location': 'Lokasi',
      'p04_detail_time': 'Waktu',
      'p04_detail_category': 'Kategori',
      'p04_detail_severity': 'Tingkat',
      'p04_detail_status': 'Status',
      'p04_detail_metrics': 'Metrik',
      'p04_detail_waste': 'Sampah',
      'p04_detail_area': 'Luas terdampak',
      'p04_detail_description': 'Deskripsi',
      'p04_detail_verifier_note': 'Catatan verifikator',
      'p04_detail_no_note': 'Belum ada catatan verifikator.',
      'p04_detail_no_metrics': 'Tidak ada metrik kuantitatif.',
      'p04_detail_not_found': 'Laporan tidak ditemukan.',
      'my_reports.filter_all': 'Semua',
      'my_reports.loading': 'Memuat laporan...',
      'my_reports.load_error':
          'Gagal memuat laporan. Periksa koneksi lalu coba lagi.',
      'my_reports.refresh_failed':
          'Gagal memperbarui. Data yang tampil mungkin sudah lama.',
      'my_reports.empty_title': 'Belum ada laporan',
      'my_reports.empty':
          'Laporkan temuan di sekitarmu dan bantu menjaga laut tetap lestari.',
      'my_reports.create': 'Buat laporan',
      'my_reports.empty_filter': 'Belum ada laporan dengan status {status}.',
      'my_reports.tracker': 'Progres laporan',
      'my_reports.verification_response': 'Respons verifikasi',
      'my_reports.verified_without_note':
          'Laporan sudah diverifikasi tanpa catatan tambahan.',
      'my_reports.verified_by': 'Diverifikasi oleh {name}',
      'my_reports.progress_step': 'Langkah {step} dari {total} · {status}',
      'my_reports.progress_position': 'Langkah {step} dari {total}',
      'my_reports.stage_submitted': 'Terkirim',
      'my_reports.stage_verified': 'Verifikasi',
      'my_reports.stage_followed_up': 'Tindak lanjut',
      'my_reports.stage_completed': 'Selesai',
      'my_reports.report_date': 'Tanggal laporan',
      'my_reports.waiting_verification': 'Laporan masih menunggu verifikasi. Catatan verifikator akan muncul di sini.',
      'my_reports.no_verifier_note': 'Verifikator tidak menambahkan catatan.',
      'my_reports.severity_chip': 'Keparahan: {level}',
      'my_reports.completed_step_date': 'Selesai pada {date}',
      'my_reports.tracker_step_current':
          'Langkah {step} dari {total}: {status}, status saat ini',
      'my_reports.tracker_step_reached':
          'Langkah {step} dari {total}: {status}, sudah dilalui',
      'my_reports.tracker_step_pending':
          'Langkah {step} dari {total}: {status}, belum dicapai',
      'my_reports.completion_proof': 'Bukti penyelesaian',
      'my_reports.completion_proof_missing':
          'Bukti penyelesaian belum diunggah.',
      'my_reports.completion_photo_missing': 'Foto bukti belum tersedia.',
      'my_reports.completion_proof_note': 'Catatan penyelesaian',
      'my_reports.completion_proof_photo_caption': 'Foto bukti penyelesaian',
      'my_reports.completion_date': 'Selesai pada',
      'my_reports.completion_by': 'Pelaksana',
      'my_reports.completion_proof_available': 'Lihat bukti penyelesaian',
      'my_reports.card_photo_semantics': 'Foto laporan',
      'my_reports.open_detail': 'Buka detail laporan',
      'my_reports.reference': 'Laporan #{id}',
      'my_reports.evidence_photo': 'Foto bukti',
      'my_reports.coordinates': 'Koordinat',
      'my_reports.photo_provenance': 'Diambil oleh {name}',
      'my_reports.photo_evidence_semantics':
          'Foto bukti laporan. Ketuk untuk memperbesar.',
      'my_reports.photo_proof_semantics':
          'Foto bukti penyelesaian. Ketuk untuk memperbesar.',
      'my_reports.location_map_semantics': 'Peta lokasi laporan: {place}',
      'my_reports.last_updated': 'Terakhir diperbarui {date}',
      'my_reports.next_step_submitted': 'Menunggu verifikasi organisasi',
      'my_reports.next_step_verified': 'Menunggu tindak lanjut lapangan',
      'my_reports.next_step_followed_up': 'Tindak lanjut sedang berjalan',
      'my_reports.next_step_completed': 'Selesai dengan bukti penyelesaian',
      'my_reports.next_step_completed_no_proof':
          'Selesai — bukti penyelesaian belum diunggah',
      'my_reports.expected_window':
          'Pembaruan status akan muncul di halaman ini.',
      'my_reports.open_actions': 'Lihat agenda aksi',
      'my_reports.open_actions_hint':
          'Temukan kegiatan konservasi yang bisa kamu ikuti.',
      'my_reports.count': '{n} laporan',
      'my_reports.count_one': '1 laporan',
      'my_reports.filtered_count': '{status} · {n} laporan',
      'my_reports.filtered_count_one': '{status} · 1 laporan',
      'my_reports.show_all': 'Tampilkan semua',
      'my_reports.current_status': 'Status saat ini',
      'p04_photo_error': 'Foto tidak dapat dimuat.',
      'p04_photo_counter': '{current}/{total}',
      'p04_photo_open': 'Perbesar foto',
      'p04_photo_label': 'Foto laporan',
      'p04_photo_close': 'Tutup foto',
      'p04_zoom_hint': 'Cubit atau ketuk dua kali untuk memperbesar',
      'p04_reviews_summary_title': 'Ringkasan ulasan',
      'p04_reviews_average': 'Rata-rata',
      'p04_reviews_count': '{n} ulasan',
      'p04_reviews_count_one': '{n} ulasan',
      'p04_reviews_sort_label': 'Urutkan',
      'p04_reviews_sort_newest': 'Terbaru',
      'p04_reviews_sort_highest': 'Rating tertinggi',
      'p04_reviews_sort_lowest': 'Rating terendah',
      'p04_reviews_load_more': 'Muat lebih banyak',
      'p04_reviews_read_more': 'Selengkapnya',
      'p04_reviews_read_less': 'Sembunyikan',
      'p04_reviews_empty': 'Belum ada ulasan',
      'p04_reviews_error': 'Gagal memuat ulasan.',

      // --- P04 disbursements (Penyaluran Dana) ---
      'p04_disbursement_title': 'Penyaluran Dana',
      'p04_disbursement_empty': 'Belum ada penyaluran dana.',
      'p04_disbursement_error': 'Gagal memuat penyaluran dana.',
      'p04_disbursement_collected': 'Dana terkumpul',
      'p04_disbursement_disbursed': 'Dana disalurkan',
      'p04_disbursement_pending': 'Belum disalurkan',
      'p04_disbursement_status_disbursed': 'Disalurkan',
      'p04_disbursement_status_pending': 'Menunggu',
      'p04_disbursement_detail_title': 'Detail Penyaluran',
      'p04_disbursement_detail_amount': 'Nominal',
      'p04_disbursement_detail_executor': 'Pelaksanaan',
      'p04_disbursement_detail_date': 'Tanggal',
      'p04_field_conditions_title': 'Kondisi Lapangan',

      // --- Organization (P05) ---
      'org.verified': 'Terverifikasi',
      'org.stats.projects': 'Proyek',
      'org.stats.disbursed': 'Dana disalurkan',
      'org.stats.communities': 'Komunitas',
      'org.checklist.title': 'Checklist verifikasi',
      'org.checklist.legal': 'Badan hukum terdaftar',
      'org.checklist.audit': 'Laporan audit tersedia',
      'org.checklist.field': 'Verifikasi lapangan',
      'org.checklist.finance': 'Pelaporan keuangan',
      'org.established': 'Berdiri {year}',
      'org.downloadAudit': 'Unduh laporan audit',
      'org.contact': 'Hubungi',
      'org.contact.email': 'Email',
      'org.contact.phone': 'Telepon',
      'org.projects.title': 'Proyek organisasi',
      'org.projects.empty': 'Belum ada proyek dari organisasi ini.',
      'org.type.organization': 'Organisasi',
      'org.type.community': 'Komunitas',
      'org.pendingVerification': 'Menunggu verifikasi',
      'org.stats.locations': 'Lokasi dipantau',
      'org.stats.reports': 'Laporan terverifikasi',
      'org.stats.waste': 'Sampah terkumpul',
      'org.stats.wasteValue': '{value} kg',
      'org.stats.members': 'Anggota',
      'org.locations.title': 'Lokasi yang dikelola',
      'org.locations.empty': 'Belum ada lokasi yang dikelola.',
      'org.locations.unavailable': 'Lokasi belum tersedia',
      'org.location.condition': 'Kondisi terkini',
      'org.location.noReports': 'Belum ada laporan terverifikasi',
      'org.location.latestReport': 'Laporan terverifikasi terbaru: {date}',
      'common.copy': 'Salin',
      'common.copied': 'Tersalin',
      'org.verified.explanation': 'Status terverifikasi disertai checklist pemeriksaan organisasi berikut.',

      // --- Verification badge sheet ---
      'verify.sheet.title': 'Tentang badge Terverifikasi',
      'verify.sheet.body':
          'Badge Terverifikasi berarti organisasi telah lolos pemeriksaan '
          'dokumentasi dan lapangan BlueTrack, sehingga setiap donasi dapat '
          'dilacak sampai ke laporan kegiatan proyek.',

      // --- Donation (P06, amount step) ---
      'donate.title': 'Donasi',
      'donate.step1': 'Nominal',
      'donate.step2': 'Tujuan',
      'donate.step3': 'Konfirmasi',
      'donate.step4': 'Hasil',
      'donate.quickAmount': 'Nominal cepat',
      'donate.customAmount': 'Nominal lainnya',
      'donate.amountInvalid': 'Masukkan nominal donasi',
      'donate.frequency': 'Frekuensi',
      'donate.once': 'Sekali',
      'donate.monthly': 'Bulanan',
      'donate.stepPending':
          'Langkah berikutnya akan tersedia pada subproyek berikutnya.',

      // --- Donation (P06, confirmation & result) ---
      'p06_confirm_title': 'Konfirmasi Donasi',
      'p06_confirm_donation_label': 'DONASI ANDA',
      'p06_confirm_project_badge': '100% UNTUK PROYEK',
      'p06_confirm_platform_badge': '100% UNTUK OPERASIONAL PLATFORM',
      'p06_confirm_min_hint': 'Minimal donasi {amount}',
      'p06_confirm_summary_title': 'Ringkasan donasi',
      'p06_confirm_amount': 'Nominal',
      'p06_confirm_frequency': 'Frekuensi',
      'p06_confirm_frequency_once': 'Sekali',
      'p06_confirm_frequency_monthly': 'Bulanan',
      'p06_confirm_purpose': 'Tujuan',
      'p06_confirm_purpose_project': 'Proyek · {name}',
      'p06_confirm_purpose_org': 'Organisasi · {name}',
      'p06_confirm_method': 'Metode pembayaran',
      'p06_confirm_method_va': 'Transfer VA',
      'p06_confirm_method_ewallet': 'E-wallet',
      'p06_confirm_method_card': 'Kartu',
      'p06_confirm_method_empty': 'Belum dipilih',
      'p06_confirm_method_required': 'Pilih metode pembayaran',
      'p06_confirm_show_name': 'Tampilkan nama saya di laporan tahunan',
      'p06_confirm_pay_button': 'Bayar Sekarang',
      'p06_confirm_pay_error': 'Pembayaran belum bisa diproses. Coba lagi.',
      'p06_confirm_login_title': 'Masuk untuk melanjutkan',
      'p06_confirm_login_body':
          'Isian donasimu tersimpan. Masuk untuk menyelesaikan pembayaran.',
      'p06_confirm_empty_title': 'Isian donasi tidak ditemukan',
      'p06_confirm_empty_body':
          'Kembali ke langkah nominal untuk memulai donasi.',
      'p06_confirm_back_to_amount': 'Kembali ke nominal',
      'p06_confirm_project_error':
          'Gagal memuat proyek. Periksa koneksi lalu coba lagi.',
      'p06_confirm_processing': 'Memproses pembayaran...',
      'p06_result_title': 'Hasil Pembayaran',
      'p06_result_loading': 'Memuat status donasi...',
      'p06_result_not_found':
          'Donasi tidak ditemukan. Periksa tautan atau coba lagi.',
      'p06_result_load_error':
          'Gagal memuat status donasi. Periksa koneksi lalu coba lagi.',
      'p06_result_success_title': 'Donasi Berhasil',
      'p06_result_success_body':
          'Terima kasih. Donasimu tercatat dan 100% disalurkan ke proyek.',
      'p06_result_failed_title': 'Pembayaran Gagal',
      'p06_result_failed_body':
          'Isian donasimu aman. Coba lagi tanpa mengisi ulang.',
      'p06_result_pending_title': 'Menunggu Pembayaran',
      'p06_result_pending_body':
          'Selesaikan pembayaran sesuai instruksi. Status akan diperbarui '
          'setelah terkonfirmasi.',
      'p06_result_still_pending': 'Status masih menunggu',
      'p06_result_summary_title': 'Ringkasan donasi',
      'p06_result_amount': 'Nominal',
      'p06_result_project': 'Proyek',
      'p06_result_receipt': 'Nomor donasi',
      'p06_result_view_trace': 'Lihat Jejak dan E-Receipt',
      'p06_result_try_again': 'Coba Lagi',
      'p06_result_check_status': 'Cek Status',
      'p06_result_back_explore': 'Kembali ke Jelajahi',
      'p06_result_operational_title': 'Dukung Operasional Platform',
      'p06_result_operational_body':
          'Donasi operasional membantu biaya layanan tanpa mengurangi dana '
          'proyek.',
      'p06_result_operational_cta': 'Dukung',
      'p06_operational_card_dismiss': 'Tutup',
      'p06_result_success_semantics': 'Pembayaran berhasil',
      'p06_result_failed_semantics': 'Pembayaran gagal',
      'p06_result_pending_semantics': 'Menunggu pembayaran',
      'p06_failure_title': 'Kenapa pembayaran gagal?',
      'p06_failure_solution_label': 'Solusi',
      'p06_failure_mock_ending_one':
          'Nominal donasi berakhiran 1. Karena aplikasi masih memakai data '
          'mock, nominal seperti ini sengaja dibuat gagal untuk pengujian.',
      'p06_failure_mock_ending_one_solution':
          'Gunakan nominal lain yang tidak berakhiran 1, misalnya {amount}, '
          'lalu coba lagi.',
      'p06_failure_mock_generic':
          'Pembayaran gagal diproses. Aplikasi masih memakai data mock.',
      'p06_failure_mock_generic_solution':
          'Periksa metode pembayaran, lalu coba lagi.',

      // --- Donation trace (P08) ---
      'p08_title': 'Jejak Dukungan',
      'p08_journey': 'Perjalanan donasi',
      'p08_donation_id': 'Nomor donasi',
      'p08_step_received': 'Diterima',
      'p08_step_forwarded': 'Diteruskan ke penyelenggara',
      'p08_step_proof': 'Bukti',
      'p08_step_field_update': 'Update lapangan',
      'p08_not_found': 'Donasi tidak ditemukan. Periksa tautan atau coba lagi.',
      'p08_load_error':
          'Gagal memuat jejak donasi. Periksa koneksi lalu coba lagi.',
      'p08_loading': 'Memuat jejak donasi...',
      'p08_proof_preview_title': 'Pratinjau bukti',
      'p08_proof_date': 'Tanggal',
      'p08_proof_description': 'Keterangan',
      'p08_proof_no_description': 'Belum ada keterangan.',
      'p08_proof_close': 'Tutup',
      'p08_proof_photo_semantics': 'Foto bukti',
      'p08_proof_photo_error': 'Foto bukti tidak dapat dimuat.',
      'p08_receipt_title': 'E-Receipt',
      'p08_receipt_number': 'Nomor kwitansi',
      'p08_receipt_date': 'Tanggal',
      'p08_receipt_amount': 'Nominal',
      'p08_receipt_project': 'Proyek',
      'p08_receipt_organization': 'Organisasi',
      'p08_receipt_method': 'Metode bayar',
      'p08_receipt_status': 'Status',
      'p08_receipt_status_success': 'Berhasil',
      'p08_receipt_status_pending': 'Menunggu pembayaran',
      'p08_receipt_status_failed': 'Gagal',
      'p08_receipt_unavailable_title': 'E-Receipt belum tersedia',
      'p08_receipt_unavailable_body':
          'E-Receipt baru tersedia setelah dukungan berhasil.',
      'p08_download_receipt': 'Unduh e-receipt',
      'p08_download_receipt_hint': 'Simpan bukti donasi ini sebagai PDF.',
      'p08_download_receipt_soon': 'Unduh e-receipt akan segera tersedia.',

      // --- Legal (Privacy Policy / Terms) ---
      'legal.privacy.title': 'Kebijakan Privasi',
      'legal.privacy.intro':
          'Kebijakan ini menjelaskan bagaimana BlueTrack mengumpulkan, '
          'menggunakan, dan melindungi data Anda selama menggunakan aplikasi.',
      'legal.privacy.s1.title': 'Data yang Kami Kumpulkan',
      'legal.privacy.s1.body':
          'Kami mengumpulkan data yang Anda berikan saat mendaftar (email dan '
          'nomor telepon), minat konservasi yang dipilih saat onboarding, '
          'riwayat donasi, serta proyek yang Anda simpan. Informasi kartu '
          'pembayaran tidak disimpan di dalam aplikasi.',
      'legal.privacy.s2.title': 'Cara Kami Menggunakan Data',
      'legal.privacy.s2.body':
          'Data digunakan untuk memverifikasi akun Anda melalui kode OTP, '
          'menampilkan riwayat donasi dan dampak, mengurutkan proyek sesuai '
          'minat, dan mengirimkan notifikasi terkait donasi. Data Anda tidak '
          'digunakan untuk iklan pihak ketiga.',
      'legal.privacy.s3.title': 'Keamanan Data',
      'legal.privacy.s3.body':
          'Token autentikasi disimpan di penyimpanan aman perangkat, dan data '
          'proyek serta laporan yang tersimpan tetap dapat diakses tanpa koneksi '
          'internet. Kami tidak menyimpan kata sandi dalam bentuk teks biasa.',
      'legal.privacy.s4.title': 'Berbagi dengan Pihak Ketiga',
      'legal.privacy.s4.body':
          'Kami tidak menjual atau menyewakan data pribadi Anda. Informasi '
          'donasi hanya ditampilkan sebagaimana tercantum di halaman '
          'Transparansi demi akuntabilitas publik. Sponsor tidak memiliki akses '
          'ke keputusan konservasi atau prioritas proyek.',
      'legal.privacy.s5.title': 'Hak Anda',
      'legal.privacy.s5.body':
          'Anda dapat menghapus data tersimpan dari perangkat melalui halaman '
          'Pengaturan, dan meminta penutupan akun kapan saja. Untuk pertanyaan '
          'seputar data pribadi, hubungi: privasi@bluetrack.app.',
      'legal.terms.title': 'Syarat & Ketentuan',
      'legal.terms.intro':
          'Dengan menggunakan BlueTrack, Anda menyetujui ketentuan berikut. '
          'Harap membacanya sebelum melanjutkan.',
      'legal.terms.s1.title': 'Penerimaan Ketentuan',
      'legal.terms.s1.body':
          'Ketentuan ini berlaku untuk seluruh pengguna aplikasi BlueTrack. '
          'Jika Anda tidak setuju dengan salah satu ketentuan, mohon tidak '
          'menggunakan aplikasi ini.',
      'legal.terms.s2.title': 'Akun dan Verifikasi',
      'legal.terms.s2.body':
          'Anda bertanggung jawab atas keamanan perangkat dan akun Anda. '
          'Verifikasi dilakukan melalui kode sekali pakai yang dikirim ke nomor '
          'telepon Anda, dengan batas percobaan untuk mencegah penyalahgunaan.',
      'legal.terms.s3.title': 'Donasi dan Penggunaan Dana',
      'legal.terms.s3.body':
          'Donasi program (Dana A) disalurkan 100% ke proyek konservasi, '
          'sedangkan donasi operasional dan sponsor (Dana B) digunakan untuk '
          'biaya operasional platform. Kedua dana tidak pernah dicampur. '
          'Rincian penyaluran ditampilkan di halaman Transparansi.',
      'legal.terms.s4.title': 'Perilaku Pengguna',
      'legal.terms.s4.body':
          'Anda dilarang memberikan informasi yang menyesatkan saat mengajukan '
          'proposal, menyalahgunakan fitur platform, atau melakukan tindakan '
          'yang merugikan proyek konservasi dan pengguna lain.',
      'legal.terms.s5.title': 'Perubahan Ketentuan',
      'legal.terms.s5.body':
          'Ketentuan ini dapat diperbarui sewaktu-waktu, dan perubahan penting '
          'akan diinformasikan melalui aplikasi. Penggunaan lanjutan setelah '
          'perubahan berlaku berarti Anda menerima ketentuan yang baru.',

      // --- Placeholder tab pages ---
      'profile.guest.title': 'Masuk untuk melihat kontribusimu',
      'profile.guest.body': 'Masuk ke akun BlueTrack untuk melihat informasi profil dan aktivitas kontribusimu.',
      'profile.account.fallbackName': 'Pengguna BlueTrack',
      'profile.account.loading': 'Memuat informasi akun',
      'profile.account.loadError':
          'Informasi akun belum dapat dimuat. Silakan coba lagi.',
      'profile.account.avatarLabel': 'Avatar {name}',
      'profile.summary.support': 'Total dukungan',
      'profile.summary.actions': 'Aksi diikuti',
      'profile.summary.reports': 'Laporan terkirim',
      'profile.summary.loading': 'Memuat ringkasan kontribusi',
      'profile.summary.loadError':
          'Ringkasan kontribusi belum dapat dimuat. Silakan coba lagi.',
      'profile.group.support': 'Dukungan dana',
      'profile.group.actions': 'Aksi lingkungan',
      'profile.group.other': 'Lainnya',
      'profile.support.viewImpact': 'Lihat dampak dukungan',
      'profile.shortcut.reports': 'Laporan Saya',
      'profile.shortcut.actions': 'Agenda Aksi',
      'profile.shortcut.notifications': 'Notifikasi',
      'profile.shortcut.learn': 'Belajar',
      'settings.title': 'Pengaturan',
      'settings.menu.description': 'Atur preferensi dan akun Anda',
      'settings.group.preferences': 'Preferensi',
      'settings.group.notifications': 'Notifikasi',
      'settings.group.about': 'Tentang Aplikasi',
      'settings.language': 'Bahasa',
      'settings.language.choose': 'Pilih bahasa',
      'settings.language.indonesian': 'Bahasa Indonesia',
      'settings.language.english': 'English',
      'settings.interests': 'Minat',
      'settings.interests.description':
          'Topik yang muncul lebih dulu di Jelajahi',
      'settings.notification.actionReminders': 'Pengingat Aksi',
      'settings.notification.actionReminders.description':
          'Pengingat untuk aksi yang kamu ikuti.',
      'settings.notification.projectUpdates': 'Pembaruan Proyek',
      'settings.notification.projectUpdates.description':
          'Kabar perubahan dan kemajuan proyek yang kamu dukung.',
      'settings.notification.reportStatus': 'Status Laporan',
      'settings.notification.reportStatus.description':
          'Perubahan status laporan yang kamu kirim.',
      'settings.preferences.saveFailed':
          'Preferensi gagal disimpan. Coba lagi.',
      'settings.about.version': 'Versi Aplikasi',
      'settings.about.version.unavailable': 'Tidak tersedia',
      'settings.about.privacy': 'Kebijakan Privasi',
      'settings.about.terms': 'Ketentuan Penggunaan',
      'settings.logout': 'Keluar',
      'settings.logout.confirmTitle': 'Keluar dari akun?',
      'settings.logout.confirmBody':
          'Kamu akan keluar dari akun ini. Kamu bisa masuk kembali kapan saja.',
      'settings.logout.confirm': 'Keluar',
      'settings.logout.failed': 'Gagal keluar. Coba lagi.',
      'settings.deleteAccount.link': 'Hapus akun',
      'settings.deleteAccount.title': 'Hapus akun?',
      'settings.deleteAccount.body':
          'Akunmu akan dihapus permanen dan tidak bisa dipulihkan. Yang ikut '
          'terhapus:',
      'settings.deleteAccount.itemProfile': 'Profil dan data masuk akunmu',
      'settings.deleteAccount.itemHistory':
          'Riwayat laporan, aksi, dan dukungan yang terhubung ke akun',
      'settings.deleteAccount.itemPreferences':
          'Minat dan preferensi di perangkat ini',
      'settings.deleteAccount.understand':
          'Saya mengerti akun yang dihapus tidak bisa dipulihkan',
      'settings.deleteAccount.action': 'Hapus akun permanen',
      'settings.deleteAccount.done': 'Akunmu sudah dihapus.',
      'settings.deleteAccount.failed': 'Akun gagal dihapus. Coba lagi.',
      'notifications.title': 'Notifikasi',
      'notifications.donationNews':
          'Kabar tentang donasimu akan muncul di sini.',

      // --- Report wizard (Lapor Temuan) ---
      'report_title': 'Lapor Temuan',
      'report_step_progress': 'Langkah {n} dari 4',
      'report_type_body':
          'Pilih jenis dan tingkat keparahan yang paling mendekati.',
      'report_detail_section': 'Detail temuan',
      'report_step_photos': 'Foto',
      'report_step_location': 'Lokasi',
      'report_step_type': 'Jenis',
      'report_step_review': 'Tinjau',
      'report_photos_title': 'Foto temuan',
      'report_photos_body': 'Tambahkan 1–3 foto temuanmu.',
      'report_title_field': 'Judul laporan',
      'report_title_hint': 'Contoh: Penyu terlilit jaring di Pantai Sukamade',
      'report_title_error': 'Judul laporan wajib diisi.',
      'report_description_title': 'Deskripsi temuan',
      'report_description_hint':
          'Ceritakan kondisi yang terlihat dan konteks foto.',
      'report_description_error': 'Deskripsi temuan wajib diisi.',
      'report_photo_counter': '{n}/{max} foto',
      'report_add_photo': 'Tambah Foto',
      'report_remove_photo': 'Hapus foto',
      'report_photo_load_error': 'Foto tidak dapat dimuat.',
      'report_source_title': 'Pilih sumber foto',
      'report_source_camera': 'Kamera',
      'report_source_gallery': 'Galeri',
      'report_max_photos': 'Maksimal {max} foto.',
      'report_photos_truncated':
          'Hanya {n} foto ditambahkan karena batas maksimal {max}.',
      'report_draft_banner': 'Draf tersimpan otomatis.',
      'report_resume_title': 'Lanjutkan draf?',
      'report_resume_body':
          'Kami menemukan draf Lapor Temuan yang belum dikirim.',
      'report_resume_continue': 'Lanjutkan draf',
      'report_resume_new': 'Mulai baru',
      'report_exit_title': 'Simpan draf dan keluar?',
      'report_exit_body': 'Draf akan tersimpan dan bisa dilanjutkan nanti.',
      'report_exit_confirm': 'Keluar',
      'report_back': 'Kembali',
      'report_coming_soon': 'Segera hadir.',
      'report_permission_title': 'Izin diperlukan',
      'report_permission_camera':
          'Akses kamera ditolak. Izinkan akses kamera di Pengaturan perangkat, '
          'lalu coba lagi.',
      'report_permission_gallery':
          'Akses galeri ditolak. Izinkan akses foto di Pengaturan perangkat, '
          'lalu coba lagi.',
      'report_permission_settings_hint':
          'Buka Pengaturan > Aplikasi > BlueTrack > Izin.',
      'report_photo_error_title': 'Gagal mengambil foto',
      'report_photo_unavailable':
          'Sumber foto tidak tersedia di perangkat ini.',
      'report_photo_failed': 'Foto tidak dapat diambil. Coba lagi.',
      'report_permission_dismiss': 'Mengerti',
      'report_location_title': 'Tandai lokasi temuan',
      'report_location_body':
          'Gunakan lokasi saat ini atau ketuk peta untuk menempatkan pin di '
          'titik temuan.',
      'report_location_hint': 'Geser pin ke lokasi temuan',
      'report_location_gps': 'Gunakan lokasi saya',
      'report_location_gps_short': 'Lokasi saya',
      'report_location_gps_loading': 'Mengambil lokasi...',
      'report_location_gps_loading_short': 'Mengambil...',
      'report_location_card_title': 'Koordinat temuan',
      'report_location_latitude': 'Lintang',
      'report_location_longitude': 'Bujur',
      'report_location_detail_title': 'Patokan atau area sekitar (opsional)',
      'report_location_detail_hint':
          'Contoh: dekat dermaga utara atau terumbu karang.',
      'report_area_hint': 'Tekan tombol untuk menampilkan nama area dari pin.',
      'report_area_empty_hint': 'Tandai pin dulu untuk melihat nama area.',
      'report_area_offline': 'Nama area butuh koneksi internet.',
      'report_area_empty':
          'Nama area tidak ditemukan. Geser pin lalu coba lagi.',
      'report_area_error':
          'Nama area tidak dapat diambil. Periksa koneksi lalu coba lagi.',
      'report_address_title': 'Cari alamat',
      'report_address_hint': 'Contoh: Pantai Sukamade',
      'report_address_action': 'Cari',
      'report_address_empty': 'Alamat tidak ditemukan. Coba kata kunci lain.',
      'report_address_error':
          'Pencarian gagal. Periksa koneksi lalu coba lagi.',
      'report_geocoding_rate_limited':
          'Terlalu banyak permintaan. Tunggu sebentar lalu coba lagi.',
      'report_geocoding_offline': 'Pencarian lokasi butuh koneksi internet.',
      'report_osm_attribution': 'Data © OpenStreetMap contributors',
      'report_location_empty_hint':
          'Ketuk peta atau gunakan lokasi saya untuk mengisi koordinat.',
      'report_location_error_title': 'Lokasi tidak tersedia',
      'report_location_permission_denied':
          'Izin lokasi ditolak. Kamu tetap bisa menandai lokasi manual dengan '
          'mengetuk peta.',
      'report_location_permission_denied_forever':
          'Izin lokasi diblokir. Buka pengaturan untuk mengizinkannya, atau '
          'tandai lokasi manual di peta.',
      'report_location_service_disabled': 'Layanan lokasi mati. Aktifkan GPS, atau tandai lokasi manual di peta.',
      'report_location_timeout':
          'GPS tidak merespons. Geser pin secara manual di peta.',
      'report_location_unavailable':
          'Lokasi tidak dapat diambil. Tandai lokasi manual di peta.',
      'report_location_manual': 'Tandai manual',
      'report_location_open_settings': 'Buka pengaturan',
      'report_location_open_location_settings': 'Buka pengaturan lokasi',
      'report_location_settings_failed':
          'Pengaturan tidak dapat dibuka. Tandai lokasi manual di peta.',
      'report_type_title': 'Jenis temuan',
      'report_type_category_marine_debris': 'Sampah',
      'report_type_category_marine_debris_desc':
          'Sampah plastik atau limbah di sekitar lokasi.',
      'report_type_category_damaged_reef': 'Terumbu rusak',
      'report_type_category_damaged_reef_desc':
          'Karang patah, memutih, atau rusak.',
      'report_type_category_deforested_mangrove': 'Mangrove',
      'report_type_category_deforested_mangrove_desc':
          'Mangrove gundul atau area yang dibuka.',
      'report_type_category_destructive_fishing': 'Tangkapan merusak',
      'report_type_category_destructive_fishing_desc':
          'Alat atau cara tangkap yang merusak.',
      'report_type_category_affected_wildlife': 'Satwa terdampak',
      'report_type_category_affected_wildlife_desc':
          'Satwa laut terluka atau terjerat.',
      'report_type_severity_title': 'Tingkat',
      'report_type_severity_low': 'Ringan',
      'report_type_severity_low_desc':
          'Kerusakan kecil dan masih bisa pulih sendiri.',
      'report_type_severity_medium': 'Sedang',
      'report_type_severity_medium_desc':
          'Kerusakan cukup luas dan perlu tindakan.',
      'report_type_severity_high': 'Berat',
      'report_type_severity_high_desc':
          'Kerusakan parah dan mendesak ditangani.',
      'report_type_category_error': 'Pilih jenis temuan terlebih dahulu.',
      'report_type_severity_error': 'Pilih tingkat temuan terlebih dahulu.',
      'report_review_title': 'Tinjau laporan',
      'report_review_subtitle': 'Periksa kembali isianmu sebelum mengirim.',
      'report_review_content_group': 'Foto dan keterangan',
      'report_review_classification': 'Jenis dan tingkat',
      'report_review_edit_report_hint': 'Ubah laporan',
      'report_review_edit_location_hint': 'Ubah lokasi',
      'report_review_edit_classification_hint': 'Ubah jenis dan tingkat',
      'report_review_photos': 'Foto',
      'report_review_description': 'Deskripsi temuan',
      'report_review_area': 'Nama area',
      'report_review_details': 'Lihat rincian',
      'report_review_more': 'Selengkapnya',
      'report_review_less': 'Sembunyikan',
      'report_review_hide_details': 'Sembunyikan rincian',
      'report_review_landmark_label': 'Patokan atau area sekitar',
      'report_review_location': 'Lokasi',
      'report_review_type': 'Jenis temuan',
      'report_review_severity': 'Tingkat kerusakan',
      'report_review_time': 'Waktu',
      'report_review_edit': 'Ubah',
      'report_review_empty_value': 'Belum diisi',
      'report_review_photo_label': 'Perbesar foto {n}',
      'report_review_verification_note':
          'Laporan akan diverifikasi sebelum tayang ke publik.',
      'report_review_login_title': 'Masuk untuk mengirim laporan',
      'report_review_login_body':
          'Laporanmu tetap tersimpan. Masuk dulu, lalu kembali ke langkah ini.',
      'report_submit': 'Kirim Laporan',
      'report_submit_retry': 'Coba lagi',
      'report_submit_error_title': 'Gagal mengirim laporan',
      'report_submit_error_body':
          'Laporanmu masih tersimpan. Periksa koneksi lalu coba lagi.',
      'report_submit_offline_title': 'Butuh koneksi internet',
      'report_submit_offline_body':
          'Sambungkan perangkat ke internet untuk mengirim laporan.',
      'report_submit_missing_photos': 'Lengkapi foto temuan terlebih dahulu.',
      'report_submit_missing_title': 'Lengkapi judul laporan terlebih dahulu.',
      'report_submit_missing_description':
          'Lengkapi deskripsi temuan terlebih dahulu.',
      'report_submit_missing_location': 'Tandai lokasi temuan terlebih dahulu.',
      'report_submit_missing_type':
          'Pilih jenis dan tingkat temuan terlebih dahulu.',
      'report_submit.generated_title': 'Laporan {category} · {date} · {id}',
      'report_success_title': 'Laporan terkirim',
      'report_success_status_note': 'Menunggu verifikasi',
      'report_success_coordinates': 'Koordinat',
      'report_success_number': 'Nomor laporan',
      'report_success_status': 'Status',
      'report_success_view_reports': 'Lihat Laporan Saya',
      'report_success_new_report': 'Buat Laporan Lain',
      'report_success_not_found': 'Laporan tidak ditemukan di sesi ini.',
      'report_photo_viewer_counter': '{current}/{total}',
      'report_photo_viewer_close': 'Tutup',

      // --- Action Agenda (Aksi) ---
      'action.type.beach_cleanup': 'Bersih Pantai',
      'action.type.coral_restoration': 'Restorasi Karang',
      'action.type.mangrove_planting': 'Tanam Mangrove',
      'action.type.wildlife_monitoring': 'Pemantauan Satwa',
      'action.type.education': 'Edukasi Bahari',
      'action.quota': '{joined}/{total} peserta',
      'action.quota.full': '{joined}/{total} peserta · Kuota penuh',
      'action.status.open': 'Terbuka',
      'action.status.full': 'Penuh',
      'action.status.ongoing': 'Berlangsung',
      'action.status.ended': 'Selesai',
      'action.status.registered': 'Terdaftar',
      'action.card.quota': '{joined} dari {total} · sisa {remaining}',
      'action.card.quotaFull': '{joined} dari {total} · kuota penuh',
      'action.card.viewDetail': 'Lihat detail',
      'action.card.viewAndRegister': 'Lihat & daftar',
      'action.empty': 'Belum ada aksi yang tersedia saat ini.',
      'action.unavailable': 'Aksi tidak dapat dimuat.',
      'action.tab.agenda': 'Agenda',
      'action.tab.joined': 'Aksi yang Diikuti',
      'action.view.list': 'Daftar',
      'action.view.calendar': 'Kalender',
      'action.calendar.previousMonth': 'Bulan sebelumnya',
      'action.calendar.nextMonth': 'Bulan berikutnya',
      'action.calendar.today': 'Hari ini',
      'action.calendar.countOne': '1 aksi',
      'action.calendar.count': '{n} aksi',
      'action.calendar.empty': 'Tidak ada aksi pada tanggal ini.',
      'action.calendar.emptyMonth': 'Belum ada aksi pada bulan ini.',
      'action.calendar.filterAll': 'Semua',
      'action.calendar.selectDate': 'Pilih tanggal',
      'action.calendar.agenda': 'Agenda aksi',
      'action.calendar.monthSummaryOne': '1 aksi bulan ini',
      'action.calendar.monthSummary': '{n} aksi bulan ini',
      'action.calendar.clearTypeFilter': 'Tampilkan semua jenis',
      'action.calendar.typeFilter': 'Jenis aksi',
      'action.calendar.pickMonth': 'Pilih bulan',
      'action.calendar.weekdays': 'Hari dalam minggu',
      'action.calendar.emptyHint':
          'Tidak ada aksi. Tekan lagi untuk membuka detail.',
      'action.calendar.registered': 'Terdaftar',
      'action.calendar.legendMore': 'Aksi lainnya',
      'action.calendar.legendTheme': 'Satu garis per aksi, warna sesuai tema',
      'action.calendar.legendJoined': 'Ada yang diikuti',
      'action.calendar.joinedCount': '{n} diikuti',
      'action.calendar.upcoming': 'Aksi terdekat',
      'action.calendar.upcomingCount': '{shown} dari {total} aksi',
      'action.calendar.upcomingEmpty': 'Tidak ada aksi mendatang.',
      'action.joined.empty':
          'Belum ada aksi yang kamu ikuti. Aksi dari tab Agenda akan muncul '
          'di sini.',
      'action.joined.viewAgenda': 'Lihat Agenda',
      'action.detail.register': 'Daftar',
      'action.detail.registered': 'Terdaftar',
      'action.detail.registrationClosed': 'Pendaftaran ditutup',
      'action.detail.description': 'Deskripsi',
      'action.detail.date': 'Tanggal',
      'action.detail.time': 'Waktu',
      'action.detail.location': 'Lokasi',
      'action.detail.meetingPoint': 'Titik kumpul',
      'action.detail.map': 'Peta Lokasi',
      'action.detail.equipment': 'Perlengkapan yang perlu dibawa',
      'action.detail.equipmentIntro':
          'Bawa semua perlengkapan ini saat kegiatan berlangsung.',
      'action.detail.equipmentNone': 'Tidak ada perlengkapan khusus.',
      'action.detail.quotaRemaining':
          '{joined} dari {total} · sisa {remaining}',
      'action.detail.quotaFull': '{joined} dari {total} · kuota penuh',
      'action.detail.organizer': 'Penyelenggara',
      'action.detail.viewOrganizer': 'Lihat profil penyelenggara',
      'action.detail.reminder': 'Pengingat',
      'action.detail.reminderBody':
          'Ingatkan saya sebelum kegiatan dimulai (simulasi).',
      'action.detail.reminderEnabled': 'Pengingat diaktifkan (simulasi).',
      'action.detail.reminderDisabled': 'Pengingat dimatikan.',
      'action.detail.confirmTitle': 'Konfirmasi Pendaftaran',
      'action.detail.confirmBody':
          'Pastikan data kegiatan sudah sesuai sebelum mendaftar.',
      'action.detail.confirm': 'Konfirmasi',
      'action.detail.registerSuccess':
          'Pendaftaran berhasil. Sampai jumpa di lokasi!',
      'action.detail.registerFailed': 'Pendaftaran gagal. Silakan coba lagi.',
      'action.detail.cancel': 'Batalkan pendaftaran',
      'action.detail.cancelTitle': 'Batalkan pendaftaran?',
      'action.detail.cancelBody':
          'Kursimu akan dilepas dan bisa diambil peserta lain.',
      'action.detail.cancelConfirm': 'Ya, batalkan',
      'action.detail.cancelKeep': 'Tetap terdaftar',
      'action.detail.cancelSuccess': 'Pendaftaran dibatalkan.',
      'action.detail.cancelFailed': 'Pembatalan gagal. Silakan coba lagi.',

      // --- Registration wizard (Aksi) ---
      'action.register.title': 'Daftar Aksi',
      'action.register.step.equipment': 'Perlengkapan',
      'action.register.step.participant': 'Peserta',
      'action.register.step.review': 'Tinjau',
      'action.register.step.success': 'Berhasil',
      'action.register.summary': 'Ringkasan kegiatan',
      'action.register.equipmentIntro':
          'Pastikan kamu bisa membawa perlengkapan berikut.',
      'action.register.equipmentReady': 'Saya siap membawanya',
      'action.register.equipmentRequired':
          'Centang pernyataan perlengkapan untuk melanjutkan.',
      'action.register.participantTitle': 'Data peserta',
      'action.register.participantName': 'Nama',
      'action.register.participantNote':
          'Pendaftaran dikirim dengan akun yang sedang masuk.',
      'action.register.reviewTitle': 'Tinjau pendaftaran',
      'action.register.change': 'Ubah',
      'action.register.confirm': 'Konfirmasi pendaftaran',
      'action.register.next': 'Lanjut',
      'action.register.back': 'Kembali',
      'action.register.equipmentAcked': 'Perlengkapan disanggupi',
      'action.register.equipmentNotAcked': 'Perlengkapan belum disanggupi',
      'action.register.successTitle': 'Pendaftaran berhasil',
      'action.register.successBody':
          'Kamu terdaftar di kegiatan ini. Detail kegiatan dan pengingat ada di '
          'Aksi Saya.',
      'action.register.goToMyActions': 'Ke Aksi Saya',
      'action.register.backToDetail': 'Kembali ke detail',
      'action.register.blockedFullTitle': 'Kuota sudah penuh',
      'action.register.blockedFullBody':
          'Pendaftaran tidak dikirim karena kuota kegiatan ini sudah penuh.',
      'action.register.blockedClosedTitle': 'Pendaftaran ditutup',
      'action.register.blockedClosedBody':
          'Kegiatan ini sudah dimulai atau selesai, jadi pendaftaran tidak '
          'dibuka.',
      'action.register.failedTitle': 'Pendaftaran gagal',
      'action.register.failedBody':
          'Pendaftaran belum tersimpan. Periksa kuota lalu coba lagi.',
      'action.register.loadFailed': 'Pendaftaran tidak dapat dimuat.',
      'action.detail.loadFailed': 'Detail aksi gagal dimuat.',
      'action.detail.notFound': 'Aksi tidak ditemukan.',

      // --- Notifications (P13) ---
      // TODO(P13, minggu 12-13): the list, mark-read and delete flows are fed
      // by mock data only; copy may change once real triggers exist.
      'p13.title': 'Notifikasi',
      'p13.markAllRead': 'Tandai semua dibaca',
      'p13.group.today': 'Hari ini',
      'p13.group.thisWeek': 'Minggu ini',
      'p13.group.older': 'Lebih lama',
      'p13.empty': 'Belum ada notifikasi.',
      'p13.errorBody': 'Notifikasi gagal dimuat.',
      'p13.retry': 'Coba lagi',
      'p13.type.reportStatus': 'Status laporan',
      'p13.type.actionReminder': 'Pengingat aksi',
      'p13.type.locationUpdate': 'Update lokasi',
      'p13.semanticUnread': 'Belum dibaca',
      'p13.delete': 'Hapus',
      'p13.targetUnavailable': 'Halaman tujuan notifikasi ini belum tersedia.',
      'p13.loginPrompt.title': 'Lacak notifikasi personal',
      'p13.loginPrompt.body': 'Masuk untuk melihat laporan dan aksi yang terkait akunmu. Notifikasi tetap tampil tanpa masuk.',

      // --- Pemantauan Laut (P01) ---
      // TODO(monitoring): copy may change once the real monitoring API exists.
      'monitoring_title': 'Pemantauan Laut',
      'monitoring_loading': 'Memuat pemantauan laut...',
      'monitoring_empty': 'Belum ada data indikator untuk wilayah ini.',
      'monitoring_error': 'Data pemantauan tidak dapat dimuat.',
      'monitoring_retry': 'Coba lagi',
      'monitoring_filterTitle': 'Filter',
      'monitoring_filterRegion': 'Wilayah',
      'monitoring_filterPeriod': 'Periode',
      'monitoring_freshness': 'Data diperbarui {date}',
      'monitoring_sampleData': 'Data contoh',
      'monitoring_range_3m': '3 bln',
      'monitoring_range_6m': '6 bln',
      'monitoring_range_12m': '12 bln',
      'monitoring_indicatorsTitle': 'Indikator',
      'monitoring_indicatorsSubtitle': 'Pilih untuk melihat tren',
      'monitoring_openInfo': 'Buka informasi pemantauan',
      'monitoring_selected': 'Terpilih',
      'monitoring_selectedSemantic': '{name} terpilih',
      'monitoring_status_baik': 'Baik',
      'monitoring_status_waspada': 'Waspada',
      'monitoring_status_kritis': 'Kritis',
      'monitoring_statusSemantic': 'Status {status}',
      'monitoring_trend_up': 'naik {value} dalam {months} bulan terakhir',
      'monitoring_trend_down': 'turun {value} dalam {months} bulan terakhir',
      'monitoring_trend_flat': 'datar dalam {months} bulan terakhir',
      'monitoring_trendShortUp': 'Naik {value} sejak {month}',
      'monitoring_trendShortDown': 'Turun {value} sejak {month}',
      'monitoring_trendShortFlat': 'Stabil sejak {month}',
      'monitoring_chart_title': 'Tren {indicator}',
      'monitoring_chart_subtitle': '{months} bulan terakhir · {region}',
      'monitoring_chart_unit': 'Satuan: {unit}',
      'monitoring_chart_axisNote': 'Skala sumbu mengikuti rentang data.',
      'monitoring_chart_empty': 'Belum ada cukup data untuk grafik.',
      'monitoring_chart_semantics': 'Grafik tren {indicator} di {region}, {months} bulan terakhir. Data contoh.',
      'monitoring_chart_tooltip': '{month}: {value}',
      'monitoring_summary_up':
          '{indicator} naik {value} dalam {months} bulan terakhir di {region}.',
      'monitoring_summary_down': '{indicator} turun {value} dalam {months} bulan terakhir di {region}.',
      'monitoring_summary_flat': '{indicator} relatif datar dalam {months} bulan terakhir di {region}.',
      'monitoring_summary_unavailable':
          '{indicator} belum punya cukup data untuk dibandingkan di {region}.',
      'monitoring_offlineLastUpdated': 'Data terakhir diperbarui {date}.',
      'monitoring_sheet_title': 'Informasi pemantauan',
      'monitoring_sheet_close': 'Tutup',
      'monitoring_sheet_stations': 'Stasiun pemantauan',
      'monitoring_sheet_stationMeta': 'Diperbarui {date}',
      'monitoring_sheet_method': 'Cara data dikumpulkan',
      'monitoring_sheet_methodBody': 'Tim lapangan mencatat lima indikator dari delapan stasiun setiap bulan. Suhu diukur dengan sensor permukaan dan pH dengan sampel air, sedangkan tutupan karang serta pemutihan diperiksa lewat transek bawah laut. Kepadatan sampah dihitung dari berat sampah di plot pantai tetap. Angka tiap wilayah adalah rata-rata stasiun di wilayah itu.',
      'monitoring_sheet_terms': 'Istilah',
      'monitoring_term_ph': 'pH air laut mengukur tingkat keasaman air; angka turun berarti laut makin asam.',
      'monitoring_term_bleaching': 'Pemutihan karang terjadi saat karang kehilangan alga simbiotik karena suhu laut naik.',
      'monitoring_term_coralCover': 'Tutupan karang adalah persentase dasar laut yang tertutup karang hidup.',
      'monitoring_term_wasteDensity': 'Kepadatan sampah adalah berat sampah laut per satuan luas area pantai.',
      'monitoring_indicator_sst': 'Suhu permukaan laut',
      'monitoring_indicator_bleaching': 'Risiko pemutihan karang',
      'monitoring_indicator_ph': 'pH air laut',
      'monitoring_indicator_waste': 'Kepadatan sampah',
      'monitoring_indicator_coral': 'Tutupan karang',
      'monitoring_valueUnknown': 'Belum tersedia',

      // --- Public Transparency (P07) & Fund B (/donate/platform) ---
      'profile.shortcut.transparency': 'Transparansi Publik',
      'transparency.title': 'Transparansi Publik',
      'transparency.subtitle': 'Terbuka untuk semua tanpa perlu masuk.',
      'transparency.tab.disbursements': 'Penyaluran',
      'transparency.tab.fundA': 'Kantong A',
      'transparency.tab.fundB': 'Kantong B',
      'transparency.error': 'Data transparansi gagal dimuat.',
      'transparency.empty': 'Belum ada data penyaluran.',
      'transparency.summaryCount': 'Total dari {count} penyaluran',
      'transparency.filter.all': 'Semua',
      'transparency.status.disbursed': 'Disalurkan',
      'transparency.status.pending': 'Menunggu',
      'transparency.dueDate': 'Jadwal: {date}',
      'transparency.viewProject': 'Lihat Proyek',
      'transparency.detail': 'Detail Penyaluran',
      'transparency.notFound': 'Penyaluran tidak ditemukan.',
      'transparency.executor': 'Pelaksana',
      'transparency.infoTitle': 'Informasi Penyaluran',
      'transparency.activityTitle': 'Foto Kegiatan',
      'transparency.zoomActivity': 'Perbesar foto kegiatan',
      'transparency.activityError': 'Foto kegiatan tidak dapat dimuat.',
      'transparency.scheduleLabel': 'Rencana Penyaluran',
      'transparency.scheduled':
          'Dana dijadwalkan untuk disalurkan kepada pelaksana.',
      'transparency.zoom': 'Perbesar foto bukti',
      'transparency.proofTitle': 'Bukti Penyaluran',
      'transparency.pendingTitle': 'Jadwal Penyaluran',
      'transparency.illustration': 'Foto ilustrasi, bukan bukti penyaluran.',
      'transparency.proofError': 'Foto bukti tidak dapat dimuat.',
      'transparency.noMatches': 'Tidak ada penyaluran dengan status ini.',
      'transparency.proofEmpty': 'Foto bukti belum diunggah.',
      'transparency.fundA.badge': '100% langsung ke proyek',
      'transparency.fundA.title': 'Kantong A · Dana Program',
      'transparency.fundA.body': 'Seluruh donasi program masuk ke Kantong A dan disalurkan penuh ke pelaksana konservasi tanpa potongan biaya platform.',
      'transparency.fundA.summaryTitle': 'Ringkasan penggunaan dana',
      'transparency.fundA.flowTitle': 'Bagaimana dana mengalir',
      'transparency.fundA.flowDonate': 'Donasi masuk',
      'transparency.fundA.flowDonateBody':
          'Donatur memberikan dana untuk proyek konservasi.',
      'transparency.fundA.flowHold': 'Masuk penuh ke Kantong A',
      'transparency.fundA.flowHoldBody': 'Seluruh dana program dicatat di Kantong A tanpa potongan biaya platform.',
      'transparency.fundA.flowDisburse': 'Disalurkan ke pelaksana',
      'transparency.fundA.flowDisburseBody':
          'Dana disalurkan kepada organisasi pelaksana kegiatan konservasi.',
      'transparency.fundA.flowProof': 'Bukti dapat diperiksa',
      'transparency.fundA.flowProofBody':
          'Lihat status, jadwal, dan bukti penyaluran di tab Penyaluran.',
      'transparency.fundA.checkTitle': 'Yang dapat Anda periksa',
      'transparency.fundA.checkDisbursements': 'Daftar dan status penyaluran',
      'transparency.fundA.checkProof': 'Bukti penyaluran yang tersedia',
      'transparency.fundA.checkSchedule': 'Jadwal penyaluran berikutnya',
      'transparency.fundA.disbursed': 'Sudah disalurkan',
      'transparency.fundA.pending': 'Menunggu pencairan',
      'transparency.fundA.total': 'Total Kantong A',
      'transparency.fundA.cta': 'Jelajahi proyek konservasi',
      'transparency.fundB.badge': 'Terpisah dari Kantong A',
      'transparency.fundB.title': 'Kantong B · Operasional Platform',
      'transparency.fundB.body': 'Dukungan operasional dan sponsor menjaga server, verifikasi lapangan, dan audit tetap berjalan tanpa menyentuh dana program.',
      'transparency.fundB.summaryTitle': 'Ringkasan dana operasional',
      'transparency.fundB.flowTitle': 'Bagaimana Kantong B dikelola',
      'transparency.fundB.flowSupport': 'Dukungan operasional masuk',
      'transparency.fundB.flowSupportBody':
          'Dukungan operasional dan sponsor dicatat di Kantong B.',
      'transparency.fundB.flowUse': 'Digunakan untuk operasional',
      'transparency.fundB.flowUseBody':
          'Dana dipakai untuk kebutuhan operasional dan pengembangan platform.',
      'transparency.fundB.flowSeparate': 'Terpisah dari dana proyek',
      'transparency.fundB.flowSeparateBody':
          'Kantong B tidak mencampur dana program pada Kantong A.',
      'transparency.fundB.flowReserve': 'Sisa dana menjadi cadangan',
      'transparency.fundB.flowReserveBody':
          'Dana yang belum digunakan ditampilkan sebagai saldo cadangan.',
      'transparency.fundB.checkTitle': 'Yang dapat Anda periksa',
      'transparency.fundB.checkCollected': 'Dana operasional yang terkumpul',
      'transparency.fundB.checkAllocated':
          'Dana yang digunakan dan persentasenya',
      'transparency.fundB.checkRemaining': 'Saldo cadangan yang tersisa',
      'transparency.fundB.collected': 'Dana operasional terkumpul',
      'transparency.fundB.allocated': 'Terpakai untuk operasional',
      'transparency.fundB.remaining': 'Saldo cadangan',
      'transparency.fundB.cta': 'Dukung operasional platform',
      'donatePlatform.title': 'Dukung Platform (Kantong B)',
      'donatePlatform.bannerTitle': '100% untuk operasional BlueTrack',
      'donatePlatform.bannerBody': 'Kontribusi ini masuk ke Kantong B (biaya sistem, verifikasi, dan audit), terpisah dari Kantong A donasi proyek.',
      'donatePlatform.amountLabel': 'Pilih nominal dukungan',
      'donatePlatform.customHint': 'Nominal lain',
      'donatePlatform.minimum': 'Minimum {min}',
      'donatePlatform.amountError':
          'Masukkan nominal yang valid. Minimal dukungan {min}.',
      'donatePlatform.frequency.once': 'Sekali',
      'donatePlatform.frequency.monthly': 'Bulanan',
      'donatePlatform.cta': 'Kirim Dukungan Kantong B',
      'donatePlatform.successTitle': 'Terima kasih!',
      'donatePlatform.successBody': 'Simulasi dukungan {amount} ({frequency}) ditambahkan sekali ke Kantong B untuk sesi ini.',
      'donatePlatform.backToTransparency': 'Kembali ke Transparansi',

      // --- Komunitas Pesisir ---
      'community_title': 'Komunitas Pesisir',
      'community_entry': 'Komunitas',
      'community_entry_tooltip': 'Buka Komunitas Pesisir',
      'community_intro':
          'Kenali komunitas yang menjaga laut dan menghidupi pesisir Indonesia.',
      'community_sample_badge': 'Data contoh',
      'community_sample_semantics':
          'Data contoh. Daftar komunitas ini belum berasal dari data resmi.',
      'community_search_hint': 'Cari nama atau wilayah',
      'community_search_clear': 'Hapus pencarian',
      'community_filter_label': 'Fokus kegiatan',
      'community_filter_all': 'Semua',
      'community_focus_nelayan_kecil': 'Nelayan kecil',
      'community_focus_pengelola_mangrove': 'Pengelola mangrove',
      'community_focus_budidaya_rumput_laut': 'Budidaya rumput laut',
      'community_focus_ekowisata': 'Ekowisata',
      'community_results_loading': 'Memuat komunitas…',
      'community_results_all': '{count} komunitas',
      'community_results_filtered': '{count} dari {total} komunitas',
      'community_reset': 'Atur ulang',
      'community_reset_all': 'Atur ulang pencarian & filter',
      'community_clear_focus': 'Hapus filter fokus saja',
      'community_member_unit': 'anggota',
      'community_member_unit_one': 'anggota',
      'community_card_semantics':
          '{name}. Wilayah {region}. Fokus {focus}. {members} anggota.',
      'community_list_end': 'Semua komunitas sudah ditampilkan',
      'community_list_end_filtered':
          'Semua komunitas yang cocok sudah ditampilkan',
      'community_empty_title': 'Komunitas tidak ditemukan',
      'community_empty_query': 'Tidak ada komunitas yang cocok dengan “{query}”. Coba nama kabupaten, provinsi, atau kata yang lebih pendek.',
      'community_empty_focus': 'Belum ada komunitas dengan fokus {focus}.',
      'community_empty_both':
          'Tidak ada komunitas {focus} yang cocok dengan “{query}”.',
      'community_empty_data_title': 'Belum ada komunitas',
      'community_empty_data_body':
          'Komunitas pesisir akan muncul di sini setelah tersedia.',
      'community_error_body':
          'Daftar komunitas gagal dimuat. Periksa lagi sebentar.',
      'community_offline_title': 'Kamu sedang offline',
      'community_offline_body': 'Daftar komunitas belum tersimpan di perangkat. Sambungkan internet, lalu coba lagi.',
      'community_offline_detail':
          'Komunitas yang tersimpan di perangkat tetap bisa dijelajahi.',
      'community_card_open_hint': 'buka detail komunitas',
      'community_detail_eyebrow': 'Profil komunitas',
      'community_detail_close': 'Tutup detail komunitas',
      'community_detail_semantics': 'Detail komunitas {name}',
      'community_detail_fact_founded': 'tahun berdiri',
      'community_detail_fact_programs': 'program berjalan',
      'community_detail_about_title': 'Siapa mereka',
      'community_detail_activities_title': 'Yang mereka kerjakan',
      'community_detail_why_title': 'Mengapa ini penting',
      'community_detail_programs_title': 'Program yang sedang berjalan',
      'community_detail_benefit_label': 'Manfaat',
      'community_detail_program_semantics':
          'Program {index} dari {count}: {name}. Manfaat: {benefit}',
      'community_detail_needs_title': 'Dukungan yang dibutuhkan',
      'community_detail_needs_body':
          'Gambaran kebutuhan komunitas saat ini, sebagai informasi.',
      'community_detail_story_title': 'Suara dari pesisir',
      'community_detail_story_disclaimer':
          'Contoh narasi, bukan testimoni nyata',
      'community_detail_offline':
          'Kamu sedang offline. Profil ini tetap bisa dibaca dari data di perangkat.',
      'community_detail_missing':
          'Profil lengkap komunitas ini belum tersedia.',
      'community_detail_end': 'Itu seluruh profil {name}.',
      'community_detail_back': 'Kembali ke daftar komunitas',
      'community_need_relawan': 'Relawan',
      'community_need_peralatan': 'Peralatan',
      'community_need_pelatihan': 'Pelatihan',
      'community_need_bibit': 'Bibit tanaman',
      'community_need_akses_pasar': 'Akses pasar',
      'community_need_pendanaan': 'Pendanaan',
      'community_need_promosi': 'Promosi',
      'community_need_kajian': 'Kajian ilmiah',
      'community_detail_jump': 'Lihat pendamping & proyek terkait',
      'community_detail_org_title': 'Didampingi oleh',
      'community_detail_org_open': 'Lihat profil organisasi',
      'community_detail_org_semantics': 'Didampingi oleh {name}. {meta}.',
      'community_detail_projects_title': 'Proyek terkait',
      'community_detail_projects_body':
          'Proyek BlueTrack yang sejalan dengan kegiatan komunitas ini. Ketuk proyek untuk melihat detailnya.',
      'community_detail_support_title': 'Ikut mendukung',
      'community_detail_support_target':
          'Tombol di bawah membuka donasi untuk proyek pertama di atas:',
      'community_support_fund_a': '100% donasi disalurkan ke program (Fund A)',
      'community_support_cta': 'Dukung proyek terkait',
      'community_support_cta_semantics':
          'Dukung proyek terkait: {project}. Membuka langkah memilih nominal donasi.',
      'community_support_reassure':
          'Kamu memilih nominal di langkah berikutnya. Tidak ada pembayaran sebelum kamu mengonfirmasi.',
      'community_links_loading': 'Memuat pendamping dan proyek terkait',
      'community_links_error':
          'Pendamping dan proyek terkait belum bisa dimuat.',
    },
    'en': {
      'mpa_average': 'Average index',
      'mpa_highest': 'Highest index',
      'mpa_lowest': 'Lowest index',
      'mpa_name': 'Name A-Z',
      'mpa_legend': 'How to read the index',
      'mpa_risk': 'Vulnerable',
      'mpa_watch': 'Caution',
      'mpa_healthy': 'Healthy',
      'mpa_up': 'Rising',
      'mpa_down': 'Falling',
      'mpa_stable': 'Stable',
      'mpa_survey': 'Survey',
      'mpa_pressure': 'Pressure',
      'mpa_low': 'Low',
      'mpa_medium': 'Moderate',
      'mpa_high': 'High',
      'mpa_allow': 'Allowed',
      'mpa_ban': 'Prohibited',
      'mpa_threat': 'Main threats',
      'mpa_patrol': 'Patrol status',
      'mpa_related': 'Related projects',
      'mpa_report': 'Report a finding',
      'explore.conservation': 'Marine Conservation',
      'mpa_title': 'Marine Protected Areas',
      'restoration_title': 'Ecosystem Restoration',
      'mpa_search': 'Name or region',
      'mpa_zone': 'Zone type',
      'mpa_ecosystem': 'Ecosystem',
      'mpa_core': 'Core',
      'mpa_limited': 'Limited use',
      'mpa_summary': 'Areas: {count} · total {area} km²',
      'mpa_empty': 'No areas found',
      'mpa_suggestion': 'Try another name or region, or change your filters.',
      'mpa_error': 'Could not load protected areas.',
      // --- Common ---
      'common.retry': 'Retry',
      'common.loading': 'Loading...',
      'common.continue': 'Continue',
      'common.next': 'Next',
      'common.cancel': 'Cancel',
      'common.close': 'Close',
      'common.back': 'Back',
      'common.comingSoon':
          'This page will be available in the next subproject.',
      'common.error': 'Something went wrong.',
      'common.errorRetry': 'Failed to load. Check your connection.',

      // --- Shell / navigation ---
      'nav.jelajahi': 'Explore',
      'nav.aksi': 'Action',
      'nav.aksi.description':
          'Report, monitor, and support community action for the ocean.',
      'nav.transparency': 'Transparency',
      'nav.transparency.description': 'See where donations are disbursed, open to everyone without signing in.',
      'nav.grants': 'Grants',
      'nav.impact': 'My Impact',
      'nav.impact.description':
          'See the impact of the donations you have made.',
      'nav.profile': 'Profile',
      'nav.profile.description':
          'Manage your account and settings, and access proposals, '
          'notifications, and learning materials.',
      'shell.offline': 'Offline mode - showing saved data',
      'shell.notifications': 'Notifications',

      // --- Detail placeholders (part 3) ---
      'detail.action': 'Action Detail',
      'detail.learn': 'Learn',
      'detail.report': 'Report a Finding',
      'detail.myReports': 'My Reports',
      'detail.myActions': 'My Actions',
      'detail.communityApply': 'Propose Community Action',
      'detail.donationTrace': 'Donation Trace',
      'placeholder.paramValue': '{name}: {value}',

      // --- Learn (P16) ---
      // Article titles, summaries and content live in
      // `assets/mock/education.json` (bilingual). Only the page chrome and
      // category names are localized here.
      'learn.title': 'Learn',
      'learn.tab.articles': 'Articles',
      'learn.tab.infographics': 'Infographics',
      'learn.tab.quiz': 'Quiz',
      'learn.readingTime': '{n} min read',
      'learn.category.all': 'All',
      'learn.category.polusi': 'Pollution',
      'learn.category.ekosistem': 'Ecosystem',
      'learn.category.perikanan_berkelanjutan': 'Sustainable Fisheries',
      'learn.category.kawasan_konservasi': 'Conservation Areas',
      'learn.infographics.body': 'Visual infographics are being prepared. In the meantime, read the articles in the Articles tab.',
      'learn.quiz.body': 'Interactive quizzes will be available once the article material is complete.',
      'p16_detail_title': 'Article Detail',
      'p16_share': 'Share',
      'p16_share_copied': 'Link copied',
      'p16_published': 'Published {date}',
      'p16_reading_time': '{n} min read',
      'p16_category.polusi': 'Pollution',
      'p16_category.ekosistem': 'Ecosystem',
      'p16_category.perikanan_berkelanjutan': 'Sustainable Fisheries',
      'p16_category.kawasan_konservasi': 'Conservation Areas',
      'p16_save': 'Save article',
      'p16_remove_saved': 'Remove from saved',
      'p16_saved': 'Saved',
      'p16_empty_saved': 'No saved articles yet.',
      'p16_save_failed': 'Article could not be saved.',
      'p16_remove_saved_failed': 'Article could not be removed from saved.',
      'p16_saved_load_failed': 'Saved articles could not be loaded.',
      'p16_article_not_found': 'Article not found.',
      'p16_image_unavailable': 'Image unavailable',
      'learn.emptyCategory': 'No articles in this category yet.',
      'learn.readMore': 'Read more',
      'learn.byAuthor': 'By {author}',

      // --- Login prompt ---
      'login.prompt.title': 'Sign in required',
      'login.prompt.body': 'Sign in to continue. You will return to this page.',
      'login.prompt.button': 'Sign in',

      // --- My Impact (P09) ---
      'impact.greeting': 'Hi, {name}',
      'impact.greetingFallback': 'Ocean Friend',
      'impact.subtitle': 'Thank you for helping protect the ocean with us.',
      'impact.stat.reports': 'Reports Submitted',
      'impact.stat.reports.description': 'Reports you submitted',
      'impact.stat.actions': 'Actions Joined',
      'impact.stat.actions.description': 'Community actions you joined',
      'impact.stat.waste': 'Waste Collected',
      'impact.stat.waste.description':
          'Estimated total from your reports and actions',
      'impact.stat.support': 'Total Support',
      'impact.stat.support.description': 'Your donations to all projects',
      'impact.unit.kg': 'kg',
      'impact.goal.title': 'Target This Month',
      'impact.goal.progress': '{current} of {target} contributions',
      'impact.range.sixMonths': '6 months',
      'impact.range.oneYear': '1 year',
      'impact.range.lastMonths': 'Last {months} months',
      'impact.history.title': 'Contribution History',
      'impact.history.counts': '{reports} reports · {actions} actions',
      'impact.history.more': 'Load more',
      'impact.history.detail': 'Monthly details',
      'impact.history.reports': 'View My Reports',
      'impact.history.actions': 'View My Actions',
      'impact.chart.title': 'Monthly Contribution',
      'impact.chart.subtitle':
          'Reports and actions you joined over the last {months} months.',
      'impact.chart.tooltip': '{month}: {n} contributions',
      'impact.empty.message': 'You have no contributions yet. Start by reporting what you find around you.',
      'impact.loadError': 'Could not load your contributions. Check your connection and try again.',
      'impact.summary.period': '{months}-month summary',
      'impact.summary.periodRange': 'Last {months} months · {range}',
      'impact.summary.achievementLabel': 'How this impact was achieved',
      'impact.summary.contextLabel': 'Additional context',
      'impact.chart.measure': 'Reports and joined actions per month',
      'impact.chart.summary.total': 'Total contributions',
      'impact.chart.summary.totalValue': '{count} contributions',
      'impact.chart.summary.average': 'Monthly average',
      'impact.chart.summary.averageValue': '{value} / month',
      'impact.chart.summary.peak': 'Peak month',
      'impact.chart.summary.peakValue': '{month} ({count})',
      'impact.badges.summary': '{unlocked} of {total} badge types unlocked',
      'impact.badges.close': 'Close',
      'impact_badges_title': 'My Badges',
      'impact_badge_first_report': 'First Report',
      'impact_badge_five_reports': '5 Reports',
      'impact_badge_action': 'Action Participant',
      'impact_badge_first_requirement': 'Submit at least 1 report',
      'impact_badge_five_requirement': 'Submit 5 reports',
      'impact_badge_action_requirement': 'Join at least 1 action',
      'impact_badge_open': 'Unlocked',
      'impact_badge_locked': 'Locked',
      'impact_badge_detail': 'Badge Details',
      'impact_badge_progress': '{current} of {target} · {percent}%',

      // --- Categories / interests ---
      'cat.semua': 'All',
      'cat.penyu': 'Turtle',
      'cat.karang': 'Coral',
      'cat.mangrove': 'Mangrove',
      'cat.mamalia_laut': 'Marine mammals',
      'cat.lamun': 'Seagrass',
      'cat.tersimpan': 'Saved',
      // Revised interest set (P01 part 4). The old categories above stay:
      // `assets/mock/projects.json` and filters.json still speak them.
      'cat.sampah_laut': 'Marine Waste',
      'cat.terumbu_karang': 'Coral Reefs',
      'cat.perikanan': 'Sustainable Fisheries',
      'cat.satwa_laut': 'Marine Wildlife',

      // --- Onboarding (P01) ---
      'p01.intro.title': 'Look after the sea, starting from your coast',
      'p01.intro.body':
          'Report coastal waste or damage, follow community action and '
          'support conservation projects.',
      'p01.signIn.title': 'Sign in so your reports and support are saved',
      'p01.signIn.body':
          'An account lets you send reports, join actions and donate. As a '
          'guest you can still browse projects and actions.',
      'p01.signIn.action': 'Sign in or sign up',
      'p01.signIn.guest': 'Continue as guest',
      'p01.interests.title': 'Topics you care about',
      'p01.interests.intro':
          'Optional. Related projects show first in Explore. Change them in '
          'Settings.',
      'p01.interests.editIntro':
          'Projects on your topics show first in Explore.',
      'p01.interests.save': 'Save interests',
      'p01.interests.saveError': 'Could not save your interests. Try again.',
      // DRAFT(P01-copy): category explanations await team approval. They name
      // only the project categories currently mapped in InterestCategories;
      // `sampah_laut` has no projects and `perikanan` still maps to `lamun`.
      'p01.interests.info.title': 'About Interests',
      'p01.interests.info.button': 'About interests',
      'p01.interests.info.sampah_laut':
          'No marine debris projects are in Explore yet, so this interest '
          'does not change the project order for now.',
      'p01.interests.info.terumbu_karang':
          'Coral reef restoration projects in Pramuka, Bunaken, and '
          'Karimunjawa will appear first.',
      'p01.interests.info.mangrove':
          'Mangrove conservation projects in Muara Angke, Makassar, and '
          'Delta Mahakam will appear first.',
      'p01.interests.info.perikanan':
          'This interest currently shows seagrass restoration projects; '
          'fishery-specific projects are not in Explore yet.',
      'p01.interests.info.satwa_laut':
          'Sea turtle and marine mammal projects, from nesting beaches to '
          'whale and dolphin rescue, will appear first.',

      // --- Auth (P02) ---
      // The title lives in the body heading, not the app bar. Email and phone
      // share one page, so the heading is not tied to either field.
      'auth.title': 'Welcome to BlueTrack',
      'auth.subtitle': 'Continue with your email or phone number.',
      'auth.identifier.countryCode': 'Country code',
      'auth.identifier.label': 'Email or phone number',
      'auth.identifier.hint': 'name@email.com or 8123456789',
      'auth.email.invalid': 'Invalid email format',
      'auth.phone.invalid': 'Invalid phone number',
      'auth.identifier.missing': 'Enter your email or phone number.',
      'auth.otp.title': 'Enter verification code',
      'auth.otp.subtitle': 'Code sent to {target}',
      'auth.otp.mismatch': "Code doesn't match",
      'auth.otp.attemptsLeft': 'Attempts left: {n}',
      'auth.otp.locked': 'Too many attempts. Resend the code to continue.',
      'auth.otp.resendPrompt': "Didn't receive the code?",
      'auth.otp.resendIn': 'Resend in {s}s',
      'auth.otp.resend': 'Resend code',
      'auth.otp.sent': 'Verification code sent (mock: 123456)',
      'auth.verify': 'Verify',
      // Keep consent as a distinct, required checkbox before each next step.
      'auth.consent.lead': 'I agree to the',
      'auth.consent.semantic':
          'Agree to the Privacy Policy and Terms & Conditions',
      'auth.consent.required': 'Check the box to continue.',
      'auth.privacyPolicy': 'Privacy Policy',
      'auth.privacy.and': 'and',
      'auth.terms': 'Terms\u00a0&\u00a0Conditions',

      // --- Explore (P03) ---
      'explore.title': 'Explore',
      'explore.moreActions': 'More options',
      'explore.forYou': 'For you',
      'explore.noInterestMatch':
          'No projects match the interests you picked. '
          'See all projects below.',
      'explore.updateInterests': 'Edit interests',
      'explore.mockNotice': 'Distances use a sample location',
      'p03_saveFailed': 'Could not save project',
      'explore.forYouPosition': 'Project {n} of {total}',
      'explore.allProjects': 'All projects',
      'explore.savedProjects': 'Saved projects',
      'explore.moreProjects': 'More projects',
      'explore.projectCount': '{n} projects',
      'explore.projectCountOne': '1 project',
      'explore.viewList': 'List',
      'explore.viewMap': 'Map',
      'explore.empty.title': 'No projects',
      'explore.empty.body': 'No projects match this search or these filters.',
      'explore.emptySaved.title': 'No saved projects yet',
      'explore.emptySaved.body':
          'Tap the bookmark on a project to save it and open it offline.',
      'explore.emptySavedFiltered.title': 'No saved projects match',
      'explore.emptySavedFiltered.category': 'No saved projects in {category}',
      'explore.emptySavedFiltered.search':
          'No saved projects match your search. Clear the search to see them '
          'all.',
      'explore.savedFilter.on': 'Show saved projects',
      'explore.savedFilter.off': 'Show all projects',
      'explore.resetFilter': 'Reset filters',
      'explore.viewAll': 'View all projects',
      'explore.showAllSaved': 'Show all saved projects',
      'explore.mapUnavailable': 'Map mode is not available in this subproject.',

      // --- Explore map (P03) ---
      'p03_filter_action': 'Filter',
      'p03_filter_category': 'Category',
      'p03_filter_distance': 'Distance',
      'p03_distance_reference': 'Distance from {place}',
      'p03_distance_semua': 'All',
      'p03_distance_dekat': '<250 km',
      'p03_distance_sedang': '250–1000 km',
      'p03_distance_jauh': '>1000 km',
      'p03_filter_condition': 'Condition',
      'p03_condition_baik': 'Good',
      'p03_condition_pemantauan': 'Needs monitoring',
      'p03_condition_kritis': 'Critical',
      'p03_filter_reset': 'Reset',
      'p03_filter_apply': 'Apply',
      'p03_filter_active': '{n} filters active',
      'p03_map_layer_conservation': 'Conservation areas',
      'p03_map_count': '{n} projects on the map',
      'p03_map_cluster': '{n} nearby projects',
      'p03_map_empty': 'No projects on the map for these filters.',
      'p03_map_open_project': 'View project',
      'p03_map_zoom_in': 'Zoom in',
      'p03_map_zoom_out': 'Zoom out',
      'p03_map_distance': '{n} km from {place}',
      'p03_save': 'Save project',
      'p03_saved': 'Remove from saved',
      'p03_save_failed': 'Could not save the project. Try again.',
      'p03_map_condition': 'Condition',
      'p03_offline_empty_title': 'No saved projects yet',
      'p03_offline_empty_body':
          'Save projects while online so you can open them without a '
          'connection.',
      'p03_offline_reload': 'Reload saved projects',
      'p03_simulate_offline': 'Simulate offline',
      'p03_category_label': 'Category',
      'p03_category_pick': 'Choose category',
      'p03_clear_all': 'Clear all',
      'p03_filter_title': 'Filter',
      'p03_filter_close': 'Close filter',
      'p03_filter_all': 'All',
      'p03_filter_condition_helper': 'Project monitoring status',
      'p03_filter_result_count': 'Show {n} projects',
      'p03_filter_zero_hint': 'No projects match this combination.',
      'p03_percent_funded': '{n}% funded',
      'p03_percent_compact': '{n}%',
      'p03_no_donation': 'No donations yet',
      'p03_reached': 'Reached',
      'p03_map_legend': 'Condition legend',
      'p03_search_hint': 'Search projects or organizations',
      'p03_search_hint_short': 'Search projects',

      // --- Project detail (P04) ---
      'project.tab.about': 'About',
      'p04_tab_funding': 'Funding',
      'project.tab.reports': 'Reports',
      'project.tab.reviews': 'Reviews',
      'project.raised': 'Raised',
      'project.percent_reached': '{n} reached',
      'project.target': 'Target',
      'project.remaining': 'Still needed',
      'project.remaining_hint': 'Target minus funds raised',
      'project.donate': 'Donate',
      'project.location': 'Project location',
      'project.funding.item': 'Funding item',
      'project.funding.amount': 'Amount',
      'project.funding.percent': 'Share',
      'project.funding.total': 'Total',
      'project.reports.empty': 'No reports yet.',
      'project.reviews.empty': 'No reviews yet.',

      // --- P04 reports ---
      'p04_period_label': 'Period',
      'p04_period_1m': '1 month',
      'p04_period_3m': '3 months',
      'p04_period_6m': '6 months',
      'p04_period_all': 'All',
      'p04_metrics_title': 'Condition summary',
      'p04_metric_waste_label': 'Estimated waste total',
      'p04_metric_area_label': 'Affected area total',
      'p04_metric_verified_label': 'Verified reports',
      'p04_metric_waste_value': '{value} kg',
      'p04_metric_area_value': '{value} m²',
      'p04_metric_count_value': '{value}',
      'p04_chart_title': 'Location condition trend',
      'p04_chart_subtitle': 'Average severity of verified reports',
      'p04_chart_hint': 'Lower is better',
      'p04_chart_empty': 'Not enough data to show a trend.',
      'p04_chart_tooltip': '{month} · score {value}\n{n} reports',
      'p04_severity_low': 'Low',
      'p04_severity_medium': 'Moderate',
      'p04_severity_high': 'Severe',
      'p04_status_submitted': 'Submitted',
      'p04_status_verified': 'Verified',
      'p04_status_followed_up': 'Followed up',
      'p04_status_completed': 'Completed',
      'p04_category_marine_debris': 'Marine debris',
      'p04_category_damaged_reef': 'Damaged reef',
      'p04_category_deforested_mangrove': 'Bare mangrove',
      'p04_category_destructive_fishing': 'Destructive fishing',
      'p04_category_affected_wildlife': 'Affected wildlife',
      'p04_reports_title': 'Citizen reports',
      'p04_reports_empty': 'No verified reports in this period.',
      'p04_reports_load_more': 'Load more',
      'p04_reports_error': 'Failed to load reports.',
      'p04_reports_count': '{n} reports',
      'p04_reports_count_one': '{n} report',
      'p04_report_view_detail': 'View details',
      'p04_detail_title': 'Report details',
      'p04_detail_close': 'Close',
      'p04_detail_reporter': 'Reporter',
      'p04_detail_location': 'Location',
      'p04_detail_time': 'Time',
      'p04_detail_category': 'Category',
      'p04_detail_severity': 'Severity',
      'p04_detail_status': 'Status',
      'p04_detail_metrics': 'Metrics',
      'p04_detail_waste': 'Waste',
      'p04_detail_area': 'Affected area',
      'p04_detail_description': 'Description',
      'p04_detail_verifier_note': 'Verifier note',
      'p04_detail_no_note': 'No verifier note yet.',
      'p04_detail_no_metrics': 'No quantitative metrics.',
      'p04_detail_not_found': 'Report not found.',
      'my_reports.filter_all': 'All',
      'my_reports.loading': 'Loading reports...',
      'my_reports.load_error':
          'Could not load reports. Check your connection and try again.',
      'my_reports.refresh_failed':
          'Could not refresh. The data shown may be out of date.',
      'my_reports.empty_title': 'No reports yet',
      'my_reports.empty':
          'Report what you find around you and help keep the sea healthy.',
      'my_reports.create': 'Create report',
      'my_reports.empty_filter': 'No reports with status {status} yet.',
      'my_reports.tracker': 'Report progress',
      'my_reports.verification_response': 'Verification response',
      'my_reports.verified_without_note':
          'This report was verified without an additional note.',
      'my_reports.verified_by': 'Verified by {name}',
      'my_reports.progress_step': 'Step {step} of {total} · {status}',
      'my_reports.progress_position': 'Step {step} of {total}',
      'my_reports.stage_submitted': 'Submitted',
      'my_reports.stage_verified': 'Verification',
      'my_reports.stage_followed_up': 'Follow-up',
      'my_reports.stage_completed': 'Completed',
      'my_reports.report_date': 'Report date',
      'my_reports.waiting_verification': "This report is still awaiting verification. The verifier's note will appear here.",
      'my_reports.no_verifier_note': 'The verifier added no note.',
      'my_reports.severity_chip': 'Severity: {level}',
      'my_reports.completed_step_date': 'Completed on {date}',
      'my_reports.tracker_step_current':
          'Step {step} of {total}: {status}, current status',
      'my_reports.tracker_step_reached':
          'Step {step} of {total}: {status}, reached',
      'my_reports.tracker_step_pending':
          'Step {step} of {total}: {status}, not reached yet',
      'my_reports.completion_proof': 'Completion proof',
      'my_reports.completion_proof_missing':
          'Completion proof has not been uploaded yet.',
      'my_reports.completion_photo_missing':
          'Completion proof photo is not available.',
      'my_reports.completion_proof_note': 'Completion note',
      'my_reports.completion_proof_photo_caption': 'Completion proof photo',
      'my_reports.completion_date': 'Completed on',
      'my_reports.completion_by': 'Completed by',
      'my_reports.completion_proof_available': 'View completion proof',
      'my_reports.card_photo_semantics': 'Report photo',
      'my_reports.open_detail': 'Open report details',
      'my_reports.reference': 'Report #{id}',
      'my_reports.evidence_photo': 'Evidence photo',
      'my_reports.coordinates': 'Coordinates',
      'my_reports.photo_provenance': 'Taken by {name}',
      'my_reports.photo_evidence_semantics':
          'Report evidence photo. Tap to enlarge.',
      'my_reports.photo_proof_semantics':
          'Completion evidence photo. Tap to enlarge.',
      'my_reports.location_map_semantics': 'Report location map: {place}',
      'my_reports.last_updated': 'Last updated {date}',
      'my_reports.next_step_submitted': 'Waiting for organization verification',
      'my_reports.next_step_verified': 'Waiting for field follow-up',
      'my_reports.next_step_followed_up': 'Follow-up in progress',
      'my_reports.next_step_completed': 'Completed with resolution proof',
      'my_reports.next_step_completed_no_proof':
          'Completed — proof has not been uploaded',
      'my_reports.expected_window': 'Status updates will appear on this page.',
      'my_reports.open_actions': 'View the action agenda',
      'my_reports.open_actions_hint':
          'Find conservation activities you can join.',
      'my_reports.count': '{n} reports',
      'my_reports.count_one': '1 report',
      'my_reports.filtered_count': '{status} · {n} reports',
      'my_reports.filtered_count_one': '{status} · 1 report',
      'my_reports.show_all': 'Show all',
      'my_reports.current_status': 'Current status',
      'p04_photo_error': 'Photo could not be loaded.',
      'p04_photo_counter': '{current}/{total}',
      'p04_photo_open': 'Zoom photo',
      'p04_photo_label': 'Report photo',
      'p04_photo_close': 'Close photo',
      'p04_zoom_hint': 'Pinch or double-tap to zoom',
      'p04_reviews_summary_title': 'Review summary',
      'p04_reviews_average': 'Average',
      'p04_reviews_count': '{n} reviews',
      'p04_reviews_count_one': '{n} review',
      'p04_reviews_sort_label': 'Sort by',
      'p04_reviews_sort_newest': 'Newest',
      'p04_reviews_sort_highest': 'Highest rating',
      'p04_reviews_sort_lowest': 'Lowest rating',
      'p04_reviews_load_more': 'Load more',
      'p04_reviews_read_more': 'Read more',
      'p04_reviews_read_less': 'Show less',
      'p04_reviews_empty': 'No reviews yet',
      'p04_reviews_error': 'Failed to load reviews.',

      // --- P04 disbursements (Disbursement) ---
      'p04_disbursement_title': 'Disbursement',
      'p04_disbursement_empty': 'No fund disbursements yet.',
      'p04_disbursement_error': 'Failed to load fund disbursements.',
      'p04_disbursement_collected': 'Funds raised',
      'p04_disbursement_disbursed': 'Funds disbursed',
      'p04_disbursement_pending': 'Not disbursed yet',
      'p04_disbursement_status_disbursed': 'Disbursed',
      'p04_disbursement_status_pending': 'Pending',
      'p04_disbursement_detail_title': 'Disbursement details',
      'p04_disbursement_detail_amount': 'Amount',
      'p04_disbursement_detail_executor': 'Execution',
      'p04_disbursement_detail_date': 'Date',
      'p04_field_conditions_title': 'Field Conditions',

      // --- Organization (P05) ---
      'org.verified': 'Verified',
      'org.stats.projects': 'Projects',
      'org.stats.disbursed': 'Funds disbursed',
      'org.stats.communities': 'Communities',
      'org.checklist.title': 'Verification checklist',
      'org.checklist.legal': 'Registered legal entity',
      'org.checklist.audit': 'Audit report available',
      'org.checklist.field': 'Field verification',
      'org.checklist.finance': 'Financial reporting',
      'org.established': 'Established {year}',
      'org.downloadAudit': 'Download audit report',
      'org.contact': 'Contact',
      'org.contact.email': 'Email',
      'org.contact.phone': 'Phone',
      'org.projects.title': 'Organization projects',
      'org.projects.empty': 'No projects from this organization yet.',
      'org.type.organization': 'Organization',
      'org.type.community': 'Community',
      'org.pendingVerification': 'Awaiting verification',
      'org.stats.locations': 'Locations monitored',
      'org.stats.reports': 'Verified reports',
      'org.stats.waste': 'Waste collected',
      'org.stats.wasteValue': '{value} kg',
      'org.stats.members': 'Members',
      'org.locations.title': 'Managed locations',
      'org.locations.empty': 'No managed locations yet.',
      'org.locations.unavailable': 'Location unavailable',
      'org.location.condition': 'Current condition',
      'org.location.noReports': 'No verified reports yet',
      'org.location.latestReport': 'Latest verified report: {date}',
      'common.copy': 'Copy',
      'common.copied': 'Copied',
      'org.verified.explanation': "Verified status with the organization's verification checklist below.",

      // --- Verification badge sheet ---
      'verify.sheet.title': 'About the Verified badge',
      'verify.sheet.body':
          'A Verified badge means the organization passed BlueTrack\'s '
          'documentation and field checks, so every donation can be traced to '
          'the project\'s activity reports.',

      // --- Donation (P06, amount step) ---
      'donate.title': 'Donate',
      'donate.step1': 'Amount',
      'donate.step2': 'Purpose',
      'donate.step3': 'Confirmation',
      'donate.step4': 'Result',
      'donate.quickAmount': 'Quick amount',
      'donate.customAmount': 'Custom amount',
      'donate.amountInvalid': 'Enter a donation amount',
      'donate.frequency': 'Frequency',
      'donate.once': 'One-time',
      'donate.monthly': 'Monthly',
      'donate.stepPending':
          'The next step will be available in the next subproject.',

      // --- Donation (P06, confirmation & result) ---
      'p06_confirm_title': 'Confirm Donation',
      'p06_confirm_donation_label': 'YOUR DONATION',
      'p06_confirm_project_badge': '100% GOES TO THE PROJECT',
      'p06_confirm_platform_badge': '100% GOES TO PLATFORM OPERATIONS',
      'p06_confirm_min_hint': 'Minimum donation {amount}',
      'p06_confirm_summary_title': 'Donation summary',
      'p06_confirm_amount': 'Amount',
      'p06_confirm_frequency': 'Frequency',
      'p06_confirm_frequency_once': 'One-time',
      'p06_confirm_frequency_monthly': 'Monthly',
      'p06_confirm_purpose': 'Purpose',
      'p06_confirm_purpose_project': 'Project · {name}',
      'p06_confirm_purpose_org': 'Organization · {name}',
      'p06_confirm_method': 'Payment method',
      'p06_confirm_method_va': 'VA transfer',
      'p06_confirm_method_ewallet': 'E-wallet',
      'p06_confirm_method_card': 'Card',
      'p06_confirm_method_empty': 'Not selected',
      'p06_confirm_method_required': 'Choose a payment method',
      'p06_confirm_show_name': 'Show my name in the annual report',
      'p06_confirm_pay_button': 'Pay Now',
      'p06_confirm_pay_error': "Payment couldn't be processed. Try again.",
      'p06_confirm_login_title': 'Sign in to continue',
      'p06_confirm_login_body':
          'Your donation details are saved. Sign in to complete the payment.',
      'p06_confirm_empty_title': 'Donation details not found',
      'p06_confirm_empty_body':
          'Go back to the amount step to start a donation.',
      'p06_confirm_back_to_amount': 'Back to amount',
      'p06_confirm_project_error':
          'Could not load the project. Check your connection and try again.',
      'p06_confirm_processing': 'Processing payment...',
      'p06_result_title': 'Payment Result',
      'p06_result_loading': 'Loading donation status...',
      'p06_result_not_found':
          'Donation not found. Check the link or try again.',
      'p06_result_load_error':
          'Could not load the donation status. Check your connection and try '
          'again.',
      'p06_result_success_title': 'Donation Successful',
      'p06_result_success_body':
          'Thank you. Your donation is recorded and 100% goes to the project.',
      'p06_result_failed_title': 'Payment Failed',
      'p06_result_failed_body':
          'Your donation details are safe. Try again without re-entering them.',
      'p06_result_pending_title': 'Awaiting Payment',
      'p06_result_pending_body':
          'Complete the payment as instructed. The status will update once '
          'confirmed.',
      'p06_result_still_pending': 'Status is still pending',
      'p06_result_summary_title': 'Donation summary',
      'p06_result_amount': 'Amount',
      'p06_result_project': 'Project',
      'p06_result_receipt': 'Donation number',
      'p06_result_view_trace': 'View Trace and E-Receipt',
      'p06_result_try_again': 'Try Again',
      'p06_result_check_status': 'Check Status',
      'p06_result_back_explore': 'Back to Explore',
      'p06_result_operational_title': 'Support Platform Operations',
      'p06_result_operational_body':
          'Operational donations cover platform costs without reducing '
          'project funds.',
      'p06_result_operational_cta': 'Support',
      'p06_operational_card_dismiss': 'Dismiss',
      'p06_result_success_semantics': 'Payment successful',
      'p06_result_failed_semantics': 'Payment failed',
      'p06_result_pending_semantics': 'Awaiting payment',
      'p06_failure_title': 'Why did the payment fail?',
      'p06_failure_solution_label': 'Solution',
      'p06_failure_mock_ending_one':
          'The donation amount ends in 1. Because the app still uses mock '
          'data, amounts like this are intentionally failed for testing.',
      'p06_failure_mock_ending_one_solution':
          'Use another amount that does not end in 1, for example {amount}, '
          'then try again.',
      'p06_failure_mock_generic':
          'The payment could not be processed. The app still uses mock data.',
      'p06_failure_mock_generic_solution':
          'Check the payment method, then try again.',

      // --- Donation trace (P08) ---
      'p08_title': 'Donation Trace',
      'p08_journey': 'Donation journey',
      'p08_donation_id': 'Donation number',
      'p08_step_received': 'Received',
      'p08_step_forwarded': 'Forwarded to the organizer',
      'p08_step_proof': 'Proof',
      'p08_step_field_update': 'Field update',
      'p08_not_found': 'Donation not found. Check the link or try again.',
      'p08_load_error':
          'Could not load the donation trace. Check your connection and try '
          'again.',
      'p08_loading': 'Loading donation trace...',
      'p08_proof_preview_title': 'Proof preview',
      'p08_proof_date': 'Date',
      'p08_proof_description': 'Description',
      'p08_proof_no_description': 'No description yet.',
      'p08_proof_close': 'Close',
      'p08_proof_photo_semantics': 'Proof photo',
      'p08_proof_photo_error': 'The proof photo could not be loaded.',
      'p08_receipt_title': 'E-Receipt',
      'p08_receipt_number': 'Receipt number',
      'p08_receipt_date': 'Date',
      'p08_receipt_amount': 'Amount',
      'p08_receipt_project': 'Project',
      'p08_receipt_organization': 'Organization',
      'p08_receipt_method': 'Payment method',
      'p08_receipt_status': 'Status',
      'p08_receipt_status_success': 'Successful',
      'p08_receipt_status_pending': 'Awaiting payment',
      'p08_receipt_status_failed': 'Failed',
      'p08_receipt_unavailable_title': 'E-Receipt not available yet',
      'p08_receipt_unavailable_body':
          'The E-Receipt becomes available once the support succeeds.',
      'p08_download_receipt': 'Download e-receipt',
      'p08_download_receipt_hint': 'Save this donation proof as a PDF.',
      'p08_download_receipt_soon': 'E-receipt download is coming soon.',

      // --- Legal (Privacy Policy / Terms) ---
      'legal.privacy.title': 'Privacy Policy',
      'legal.privacy.intro':
          'This policy explains how BlueTrack collects, uses, and protects '
          'your data while you use the app.',
      'legal.privacy.s1.title': 'Data We Collect',
      'legal.privacy.s1.body':
          'We collect the data you provide when signing up (email and phone '
          'number), the conservation interests chosen during onboarding, your '
          'donation history, and the projects you save. Payment card details '
          'are not stored in the app.',
      'legal.privacy.s2.title': 'How We Use Data',
      'legal.privacy.s2.body':
          'Data is used to verify your account via OTP code, show your '
          'donation history and impact, sort projects by your interests, and '
          'send donation-related notifications. Your data is not used for '
          'third-party advertising.',
      'legal.privacy.s3.title': 'Data Security',
      'legal.privacy.s3.body':
          'Auth tokens are stored in the device\'s secure storage, and saved '
          'project and report data remains accessible offline. We never store '
          'passwords in plain text.',
      'legal.privacy.s4.title': 'Sharing with Third Parties',
      'legal.privacy.s4.body':
          'We do not sell or rent your personal data. Donation information is '
          'only shown as listed on the Transparency page for public '
          'accountability. Sponsors have no access to conservation decisions '
          'or project priorities.',
      'legal.privacy.s5.title': 'Your Rights',
      'legal.privacy.s5.body':
          'You can remove saved data from your device via the Settings page '
          'and request account deletion at any time. For questions about '
          'personal data, contact: privasi@bluetrack.app.',
      'legal.terms.title': 'Terms & Conditions',
      'legal.terms.intro':
          'By using BlueTrack, you agree to the following terms. Please read '
          'them before continuing.',
      'legal.terms.s1.title': 'Acceptance of Terms',
      'legal.terms.s1.body':
          'These terms apply to all BlueTrack users. If you do not agree with '
          'any of them, please do not use this app.',
      'legal.terms.s2.title': 'Account and Verification',
      'legal.terms.s2.body':
          'You are responsible for the security of your device and account. '
          'Verification is done via a one-time code sent to your phone number, '
          'with an attempt limit to prevent abuse.',
      'legal.terms.s3.title': 'Donations and Use of Funds',
      'legal.terms.s3.body':
          'Program donations (Fund A) are passed 100% to conservation '
          'projects, while operational and sponsor donations (Fund B) cover '
          'platform operating costs. The two funds are never mixed. '
          'Disbursement details are shown on the Transparency page.',
      'legal.terms.s4.title': 'User Conduct',
      'legal.terms.s4.body':
          'You may not provide misleading information when submitting '
          'proposals, misuse platform features, or take actions that harm '
          'conservation projects and other users.',
      'legal.terms.s5.title': 'Changes to Terms',
      'legal.terms.s5.body':
          'These terms may be updated at any time, and significant changes '
          'will be announced in the app. Continued use after changes take '
          'effect means you accept the new terms.',

      // --- Placeholder tab pages ---
      'profile.guest.title': 'Sign in to see your contributions',
      'profile.guest.body': 'Sign in to your BlueTrack account to see your profile information and contribution activity.',
      'profile.account.fallbackName': 'BlueTrack User',
      'profile.account.loading': 'Loading account information',
      'profile.account.loadError':
          'Your account information could not be loaded. Please try again.',
      'profile.account.avatarLabel': '{name} profile picture',
      'profile.summary.support': 'Total support',
      'profile.summary.actions': 'Actions joined',
      'profile.summary.reports': 'Reports sent',
      'profile.summary.loading': 'Loading contribution summary',
      'profile.summary.loadError':
          'Your contribution summary could not be loaded. Please try again.',
      'profile.group.support': 'Financial support',
      'profile.group.actions': 'Environmental action',
      'profile.group.other': 'Other',
      'profile.support.viewImpact': 'See the impact of your support',
      'profile.shortcut.reports': 'My Reports',
      'profile.shortcut.actions': 'Action Agenda',
      'profile.shortcut.notifications': 'Notifications',
      'profile.shortcut.learn': 'Learn',
      'settings.title': 'Settings',
      'settings.menu.description': 'Manage your preferences and account',
      'settings.group.preferences': 'Preferences',
      'settings.group.notifications': 'Notifications',
      'settings.group.about': 'About the app',
      'settings.language': 'Language',
      'settings.language.choose': 'Choose language',
      'settings.language.indonesian': 'Bahasa Indonesia',
      'settings.language.english': 'English',
      'settings.interests': 'Interests',
      'settings.interests.description': 'Topics shown first in Explore',
      'settings.notification.actionReminders': 'Action reminders',
      'settings.notification.actionReminders.description':
          'Reminders for the actions you join.',
      'settings.notification.projectUpdates': 'Project updates',
      'settings.notification.projectUpdates.description':
          'News about changes and progress on projects you support.',
      'settings.notification.reportStatus': 'Report status',
      'settings.notification.reportStatus.description':
          'Status changes for the reports you send.',
      'settings.preferences.saveFailed':
          'Could not save your preference. Please try again.',
      'settings.about.version': 'App version',
      'settings.about.version.unavailable': 'Unavailable',
      'settings.about.privacy': 'Privacy Policy',
      'settings.about.terms': 'Terms of Use',
      'settings.logout': 'Sign out',
      'settings.logout.confirmTitle': 'Sign out of your account?',
      'settings.logout.confirmBody': 'You will be signed out of this account. You can sign in again anytime.',
      'settings.logout.confirm': 'Sign out',
      'settings.logout.failed': 'Could not sign out. Try again.',
      'settings.deleteAccount.link': 'Delete account',
      'settings.deleteAccount.title': 'Delete your account?',
      'settings.deleteAccount.body':
          'Your account will be deleted permanently and cannot be recovered. '
          'This also deletes:',
      'settings.deleteAccount.itemProfile': 'Your profile and sign-in details',
      'settings.deleteAccount.itemHistory':
          'The reports, actions and support linked to your account',
      'settings.deleteAccount.itemPreferences':
          'Your interests and preferences on this device',
      'settings.deleteAccount.understand':
          'I understand a deleted account cannot be recovered',
      'settings.deleteAccount.action': 'Delete account permanently',
      'settings.deleteAccount.done': 'Your account has been deleted.',
      'settings.deleteAccount.failed':
          'Could not delete the account. Try again.',
      'notifications.title': 'Notifications',
      'notifications.donationNews':
          'News about your donations will appear here.',

      // --- Report wizard (Lapor Temuan) ---
      'report_title': 'Report a Finding',
      'report_step_progress': 'Step {n} of 4',
      'report_type_body': 'Choose the closest finding type and severity.',
      'report_detail_section': 'Finding details',
      'report_step_photos': 'Photo',
      'report_step_location': 'Location',
      'report_step_type': 'Type',
      'report_step_review': 'Review',
      'report_photos_title': 'Photos of the finding',
      'report_photos_body': 'Add 1–3 photos of your finding.',
      'report_title_field': 'Report title',
      'report_title_hint':
          'For example: Turtle entangled in netting at Sukamade',
      'report_title_error': 'Add a report title.',
      'report_description_title': 'Finding description',
      'report_description_hint':
          'Describe what you observed and the context shown in the photos.',
      'report_description_error': 'Add a description of the finding.',
      'report_photo_counter': '{n}/{max} photos',
      'report_add_photo': 'Add Photo',
      'report_remove_photo': 'Remove photo',
      'report_photo_load_error': 'The photo could not be loaded.',
      'report_source_title': 'Choose a photo source',
      'report_source_camera': 'Camera',
      'report_source_gallery': 'Gallery',
      'report_max_photos': 'Maximum {max} photos.',
      'report_photos_truncated':
          'Only {n} photo(s) added because the limit is {max}.',
      'report_draft_banner': 'Draft saved automatically.',
      'report_resume_title': 'Resume draft?',
      'report_resume_body':
          'We found a Report a Finding draft you have not sent.',
      'report_resume_continue': 'Resume draft',
      'report_resume_new': 'Start new',
      'report_exit_title': 'Save the draft and leave?',
      'report_exit_body': 'The draft will be saved and you can continue later.',
      'report_exit_confirm': 'Leave',
      'report_back': 'Back',
      'report_coming_soon': 'Coming soon.',
      'report_permission_title': 'Permission required',
      'report_permission_camera':
          'Camera access was denied. Allow camera access in your device '
          'Settings, then try again.',
      'report_permission_gallery':
          'Gallery access was denied. Allow photo access in your device '
          'Settings, then try again.',
      'report_permission_settings_hint':
          'Open Settings > Apps > BlueTrack > Permissions.',
      'report_photo_error_title': 'Could not take photo',
      'report_photo_unavailable':
          'The photo source is not available on this device.',
      'report_photo_failed': 'The photo could not be taken. Try again.',
      'report_permission_dismiss': 'Got it',
      'report_location_title': 'Mark the finding location',
      'report_location_body':
          'Use your current location or tap the map to place a pin on the '
          'finding.',
      'report_location_hint': 'Drag the pin to the finding location',
      'report_location_gps': 'Use my location',
      'report_location_gps_short': 'My location',
      'report_location_gps_loading': 'Getting location...',
      'report_location_gps_loading_short': 'Locating...',
      'report_location_card_title': 'Finding coordinates',
      'report_location_latitude': 'Latitude',
      'report_location_longitude': 'Longitude',
      'report_location_detail_title': 'Nearby landmark or area (optional)',
      'report_location_detail_hint':
          'For example: near the north pier or coral reef.',
      'report_area_hint': 'Tap the button to name the area around the pin.',
      'report_area_empty_hint': 'Place the pin first to see the area name.',
      'report_area_offline': 'The area name needs an internet connection.',
      'report_area_empty': 'No area name found. Move the pin and try again.',
      'report_area_error':
          'The area name could not be loaded. Check your connection and try '
          'again.',
      'report_address_title': 'Search an address',
      'report_address_hint': 'For example: Sukamade Beach',
      'report_address_action': 'Search',
      'report_address_empty': 'No address found. Try different words.',
      'report_address_error':
          'Search failed. Check your connection and try again.',
      'report_geocoding_rate_limited':
          'Too many requests. Wait a moment and try again.',
      'report_geocoding_offline':
          'Location search needs an internet connection.',
      'report_osm_attribution': 'Data © OpenStreetMap contributors',
      'report_location_empty_hint':
          'Tap the map or use my location to fill in the coordinates.',
      'report_location_error_title': 'Location unavailable',
      'report_location_permission_denied':
          'Location permission was denied. You can still mark the location '
          'manually by tapping the map.',
      'report_location_permission_denied_forever':
          'Location permission is blocked. Open settings to allow it, or mark '
          'the location manually on the map.',
      'report_location_service_disabled':
          'Location services are off. Turn on GPS, or mark the location '
          'manually on the map.',
      'report_location_timeout':
          'GPS is not responding. Drag the pin manually on the map.',
      'report_location_unavailable':
          'The location could not be retrieved. Mark it manually on the map.',
      'report_location_manual': 'Mark manually',
      'report_location_open_settings': 'Open settings',
      'report_location_open_location_settings': 'Open location settings',
      'report_location_settings_failed': 'Settings could not be opened. Mark the location manually on the map.',
      'report_type_title': 'Finding type',
      'report_type_category_marine_debris': 'Debris',
      'report_type_category_marine_debris_desc':
          'Plastic or other waste around the site.',
      'report_type_category_damaged_reef': 'Damaged reef',
      'report_type_category_damaged_reef_desc':
          'Broken, bleached, or damaged coral.',
      'report_type_category_deforested_mangrove': 'Mangrove',
      'report_type_category_deforested_mangrove_desc':
          'Cleared or bare mangrove area.',
      'report_type_category_destructive_fishing': 'Destructive fishing',
      'report_type_category_destructive_fishing_desc':
          'Damaging gear or fishing method.',
      'report_type_category_affected_wildlife': 'Affected wildlife',
      'report_type_category_affected_wildlife_desc':
          'Injured or entangled marine wildlife.',
      'report_type_severity_title': 'Severity',
      'report_type_severity_low': 'Minor',
      'report_type_severity_low_desc':
          'Small damage that can recover on its own.',
      'report_type_severity_medium': 'Moderate',
      'report_type_severity_medium_desc':
          'Moderate damage that needs intervention.',
      'report_type_severity_high': 'Severe',
      'report_type_severity_high_desc':
          'Severe damage that needs urgent action.',
      'report_type_category_error': 'Choose a finding type first.',
      'report_type_severity_error': 'Choose a severity level first.',
      'report_review_title': 'Review report',
      'report_review_subtitle': 'Check your answers before sending.',
      'report_review_content_group': 'Photos and details',
      'report_review_classification': 'Type and severity',
      'report_review_edit_report_hint': 'Edit report',
      'report_review_edit_location_hint': 'Edit location',
      'report_review_edit_classification_hint': 'Edit type and severity',
      'report_review_photos': 'Photos',
      'report_review_description': 'Finding description',
      'report_review_area': 'Area name',
      'report_review_details': 'Show details',
      'report_review_more': 'Show more',
      'report_review_less': 'Show less',
      'report_review_hide_details': 'Hide details',
      'report_review_landmark_label': 'Nearby landmark or area',
      'report_review_location': 'Location',
      'report_review_type': 'Finding type',
      'report_review_severity': 'Damage severity',
      'report_review_time': 'Time',
      'report_review_edit': 'Edit',
      'report_review_empty_value': 'Not set',
      'report_review_photo_label': 'Enlarge photo {n}',
      'report_review_verification_note':
          'The report will be verified before it is published.',
      'report_review_login_title': 'Sign in to send the report',
      'report_review_login_body':
          'Your report is kept. Sign in first, then come back to this step.',
      'report_submit': 'Send Report',
      'report_submit_retry': 'Try again',
      'report_submit_error_title': 'Could not send the report',
      'report_submit_error_body':
          'Your report is still saved. Check your connection and try again.',
      'report_submit_offline_title': 'Internet connection required',
      'report_submit_offline_body':
          'Connect the device to the internet to send the report.',
      'report_submit_missing_photos': 'Add the finding photo first.',
      'report_submit_missing_title': 'Add a report title first.',
      'report_submit_missing_description':
          'Add a description before sending the report.',
      'report_submit_missing_location': 'Mark the finding location first.',
      'report_submit_missing_type':
          'Choose the finding type and severity first.',
      'report_submit.generated_title': '{category} report · {date} · {id}',
      'report_success_title': 'Report sent',
      'report_success_status_note': 'Awaiting verification',
      'report_success_coordinates': 'Coordinates',
      'report_success_number': 'Report number',
      'report_success_status': 'Status',
      'report_success_view_reports': 'View My Reports',
      'report_success_new_report': 'Create Another Report',
      'report_success_not_found':
          'This report is no longer available in this session.',
      'report_photo_viewer_counter': '{current}/{total}',
      'report_photo_viewer_close': 'Close',

      // --- Action Agenda (Aksi) ---
      'action.type.beach_cleanup': 'Beach Cleanup',
      'action.type.coral_restoration': 'Coral Restoration',
      'action.type.mangrove_planting': 'Mangrove Planting',
      'action.type.wildlife_monitoring': 'Wildlife Monitoring',
      'action.type.education': 'Marine Education',
      'action.quota': '{joined}/{total} participants',
      'action.quota.full': '{joined}/{total} participants · Fully booked',
      'action.status.open': 'Open',
      'action.status.full': 'Full',
      'action.status.ongoing': 'Ongoing',
      'action.status.ended': 'Ended',
      'action.status.registered': 'Registered',
      'action.card.quota': '{joined} of {total} · {remaining} left',
      'action.card.quotaFull': '{joined} of {total} · fully booked',
      'action.card.viewDetail': 'View details',
      'action.card.viewAndRegister': 'View & register',
      'action.empty': 'No actions available right now.',
      'action.unavailable': 'Actions could not be loaded.',
      'action.tab.agenda': 'Agenda',
      'action.tab.joined': 'Participate Action',
      'action.view.list': 'List',
      'action.view.calendar': 'Calendar',
      'action.calendar.previousMonth': 'Previous month',
      'action.calendar.nextMonth': 'Next month',
      'action.calendar.today': 'Today',
      'action.calendar.countOne': '1 action',
      'action.calendar.count': '{n} actions',
      'action.calendar.empty': 'No actions on this date.',
      'action.calendar.emptyMonth': 'No actions this month.',
      'action.calendar.filterAll': 'All',
      'action.calendar.selectDate': 'Select date',
      'action.calendar.agenda': 'Action agenda',
      'action.calendar.monthSummaryOne': '1 action this month',
      'action.calendar.monthSummary': '{n} actions this month',
      'action.calendar.clearTypeFilter': 'Show all types',
      'action.calendar.typeFilter': 'Action type',
      'action.calendar.pickMonth': 'Select month',
      'action.calendar.weekdays': 'Days of the week',
      'action.calendar.emptyHint': 'No actions. Tap again for details.',
      'action.calendar.registered': 'Registered',
      'action.calendar.legendMore': 'More actions',
      'action.calendar.legendTheme': 'One line per action, colored by theme',
      'action.calendar.legendJoined': 'Joined at least one',
      'action.calendar.joinedCount': '{n} joined',
      'action.calendar.upcoming': 'Upcoming actions',
      'action.calendar.upcomingCount': '{shown} of {total} actions',
      'action.calendar.upcomingEmpty': 'No upcoming actions.',
      'action.joined.empty':
          'You have not joined any actions yet. Actions from the Agenda tab '
          'will appear here.',
      'action.joined.viewAgenda': 'View Agenda',
      'action.detail.register': 'Register',
      'action.detail.registered': 'Registered',
      'action.detail.registrationClosed': 'Registration closed',
      'action.detail.description': 'Description',
      'action.detail.date': 'Date',
      'action.detail.time': 'Time',
      'action.detail.location': 'Location',
      'action.detail.meetingPoint': 'Meeting point',
      'action.detail.map': 'Location Map',
      'action.detail.equipment': 'Needed equipment',
      'action.detail.equipmentIntro':
          'Bring every item below on the day of the activity.',
      'action.detail.equipmentNone': 'No special equipment needed.',
      'action.detail.quotaRemaining': '{joined} of {total} · {remaining} left',
      'action.detail.quotaFull': '{joined} of {total} · fully booked',
      'action.detail.organizer': 'Organizer',
      'action.detail.viewOrganizer': 'View organizer profile',
      'action.detail.reminder': 'Reminder',
      'action.detail.reminderBody':
          'Remind me before the activity starts (simulation).',
      'action.detail.reminderEnabled': 'Reminder enabled (simulation).',
      'action.detail.reminderDisabled': 'Reminder disabled.',
      'action.detail.confirmTitle': 'Confirm Registration',
      'action.detail.confirmBody':
          'Please review the activity details before registering.',
      'action.detail.confirm': 'Confirm',
      'action.detail.registerSuccess':
          'Registration successful. See you at the location!',
      'action.detail.registerFailed': 'Registration failed. Please try again.',
      'action.detail.cancel': 'Cancel registration',
      'action.detail.cancelTitle': 'Cancel this registration?',
      'action.detail.cancelBody':
          'Your seat will be released and can be taken by someone else.',
      'action.detail.cancelConfirm': 'Yes, cancel it',
      'action.detail.cancelKeep': 'Keep my registration',
      'action.detail.cancelSuccess': 'Registration cancelled.',
      'action.detail.cancelFailed': 'Cancellation failed. Please try again.',

      // --- Registration wizard (Actions) ---
      'action.register.title': 'Register for Action',
      'action.register.step.equipment': 'Equipment',
      'action.register.step.participant': 'Participant',
      'action.register.step.review': 'Review',
      'action.register.step.success': 'Done',
      'action.register.summary': 'Activity summary',
      'action.register.equipmentIntro':
          'Make sure you can bring the following items.',
      'action.register.equipmentReady': 'I am ready to bring them',
      'action.register.equipmentRequired':
          'Tick the equipment statement to continue.',
      'action.register.participantTitle': 'Participant details',
      'action.register.participantName': 'Name',
      'action.register.participantNote':
          'This registration uses the account that is signed in.',
      'action.register.reviewTitle': 'Review registration',
      'action.register.change': 'Change',
      'action.register.confirm': 'Confirm registration',
      'action.register.next': 'Continue',
      'action.register.back': 'Back',
      'action.register.equipmentAcked': 'Equipment acknowledged',
      'action.register.equipmentNotAcked': 'Equipment not acknowledged',
      'action.register.successTitle': 'Registration complete',
      'action.register.successBody':
          'You are registered for this activity. The details and reminder live '
          'in My Actions.',
      'action.register.goToMyActions': 'Go to My Actions',
      'action.register.backToDetail': 'Back to details',
      'action.register.blockedFullTitle': 'This action is full',
      'action.register.blockedFullBody':
          'Nothing was sent because this activity has reached its quota.',
      'action.register.blockedClosedTitle': 'Registration closed',
      'action.register.blockedClosedBody':
          'This activity has started or finished, so registration is closed.',
      'action.register.failedTitle': 'Registration failed',
      'action.register.failedBody':
          'The registration was not saved. Check the quota and try again.',
      'action.register.loadFailed': 'Registration could not be loaded.',
      'action.detail.loadFailed': 'Action detail failed to load.',
      'action.detail.notFound': 'Action not found.',

      // --- Notifications (P13) ---
      // TODO(P13, minggu 12-13): the list, mark-read and delete flows are fed
      // by mock data only; copy may change once real triggers exist.
      'p13.title': 'Notifications',
      'p13.markAllRead': 'Mark all as read',
      'p13.group.today': 'Today',
      'p13.group.thisWeek': 'This week',
      'p13.group.older': 'Older',
      'p13.empty': 'No notifications yet.',
      'p13.errorBody': 'Notifications failed to load.',
      'p13.retry': 'Try again',
      'p13.type.reportStatus': 'Report status',
      'p13.type.actionReminder': 'Action reminder',
      'p13.type.locationUpdate': 'Location update',
      'p13.semanticUnread': 'Unread',
      'p13.delete': 'Delete',
      'p13.targetUnavailable':
          "This notification's target page is not available yet.",
      'p13.loginPrompt.title': 'Track personal notifications',
      'p13.loginPrompt.body': 'Sign in to see reports and actions linked to your account. Notifications stay visible without signing in.',

      // --- Marine Monitoring (P01) ---
      // TODO(monitoring): copy may change once the real monitoring API exists.
      'monitoring_title': 'Marine Monitoring',
      'monitoring_loading': 'Loading marine monitoring...',
      'monitoring_empty': 'No indicator data for this region yet.',
      'monitoring_error': 'Monitoring data failed to load.',
      'monitoring_retry': 'Try again',
      'monitoring_filterTitle': 'Filter',
      'monitoring_filterRegion': 'Region',
      'monitoring_filterPeriod': 'Period',
      'monitoring_freshness': 'Data updated {date}',
      'monitoring_sampleData': 'Sample data',
      'monitoring_range_3m': '3 mo',
      'monitoring_range_6m': '6 mo',
      'monitoring_range_12m': '12 mo',
      'monitoring_indicatorsTitle': 'Indicators',
      'monitoring_indicatorsSubtitle': 'Select to see trend',
      'monitoring_openInfo': 'Open monitoring information',
      'monitoring_selected': 'Selected',
      'monitoring_selectedSemantic': '{name} selected',
      'monitoring_status_baik': 'Good',
      'monitoring_status_waspada': 'Watch',
      'monitoring_status_kritis': 'Critical',
      'monitoring_statusSemantic': 'Status {status}',
      'monitoring_trend_up': 'up {value} over the last {months} months',
      'monitoring_trend_down': 'down {value} over the last {months} months',
      'monitoring_trend_flat': 'flat over the last {months} months',
      'monitoring_trendShortUp': 'Up {value} since {month}',
      'monitoring_trendShortDown': 'Down {value} since {month}',
      'monitoring_trendShortFlat': 'Steady since {month}',
      'monitoring_chart_title': 'Trend for {indicator}',
      'monitoring_chart_subtitle': 'Last {months} months · {region}',
      'monitoring_chart_unit': 'Unit: {unit}',
      'monitoring_chart_axisNote': 'Axis scale follows the data range.',
      'monitoring_chart_empty': 'Not enough data for a chart yet.',
      'monitoring_chart_semantics': 'Trend chart for {indicator} in {region}, last {months} months. Sample data.',
      'monitoring_chart_tooltip': '{month}: {value}',
      'monitoring_summary_up': '{indicator} is up {value} over the last {months} months in {region}.',
      'monitoring_summary_down': '{indicator} is down {value} over the last {months} months in {region}.',
      'monitoring_summary_flat': '{indicator} is roughly flat over the last {months} months in {region}.',
      'monitoring_summary_unavailable':
          '{indicator} does not have enough data to compare in {region} yet.',
      'monitoring_offlineLastUpdated': 'Last refreshed {date}.',
      'monitoring_sheet_title': 'Monitoring information',
      'monitoring_sheet_close': 'Close',
      'monitoring_sheet_stations': 'Monitoring stations',
      'monitoring_sheet_stationMeta': 'Updated {date}',
      'monitoring_sheet_method': 'How the data is collected',
      'monitoring_sheet_methodBody': 'The field team records five indicators from eight stations every month. Temperature comes from surface sensors and pH from water samples, while coral cover and bleaching are checked with underwater transects. Waste density is counted from debris in fixed beach plots. Each region’s numbers average the stations in that region.',
      'monitoring_sheet_terms': 'Terms',
      'monitoring_term_ph': 'Sea water pH measures how acidic the water is; a falling number means a more acidic ocean.',
      'monitoring_term_bleaching': 'Coral bleaching happens when corals lose their symbiotic algae as the sea warms.',
      'monitoring_term_coralCover':
          'Coral cover is the share of the sea floor covered by living coral.',
      'monitoring_term_wasteDensity':
          'Waste density is the weight of marine debris per area of beach.',
      'monitoring_indicator_sst': 'Sea surface temperature',
      'monitoring_indicator_bleaching': 'Coral bleaching risk',
      'monitoring_indicator_ph': 'Sea water pH',
      'monitoring_indicator_waste': 'Waste density',
      'monitoring_indicator_coral': 'Coral cover',
      'monitoring_valueUnknown': 'Not available',

      // --- Public Transparency (P07) & Fund B (/donate/platform) ---
      'profile.shortcut.transparency': 'Public Transparency',
      'transparency.title': 'Public Transparency',
      'transparency.subtitle': 'Open to everyone without signing in.',
      'transparency.tab.disbursements': 'Disbursements',
      'transparency.tab.fundA': 'Fund A',
      'transparency.tab.fundB': 'Fund B',
      'transparency.error': 'Failed to load transparency data.',
      'transparency.empty': 'No disbursement records yet.',
      'transparency.summaryCount': 'Disbursement total · {count}',
      'transparency.filter.all': 'All',
      'transparency.status.disbursed': 'Disbursed',
      'transparency.status.pending': 'Pending',
      'transparency.dueDate': 'Schedule: {date}',
      'transparency.viewProject': 'View Project',
      'transparency.detail': 'Disbursement Details',
      'transparency.notFound': 'Disbursement not found.',
      'transparency.executor': 'Implementing Organization',
      'transparency.infoTitle': 'Disbursement Information',
      'transparency.activityTitle': 'Activity Photo',
      'transparency.zoomActivity': 'Enlarge activity photo',
      'transparency.activityError': 'Could not load the activity photo.',
      'transparency.scheduleLabel': 'Scheduled Disbursement',
      'transparency.scheduled':
          'Funds are scheduled for transfer to the implementing organization.',
      'transparency.zoom': 'Enlarge proof photo',
      'transparency.proofTitle': 'Disbursement Proof',
      'transparency.pendingTitle': 'Disbursement Schedule',
      'transparency.illustration':
          'Illustrative photo, not proof of disbursement.',
      'transparency.proofError': 'Could not load the proof photo.',
      'transparency.noMatches': 'No disbursements match this status.',
      'transparency.proofEmpty': 'Proof photo has not been uploaded yet.',
      'transparency.fundA.badge': '100% directly to projects',
      'transparency.fundA.title': 'Fund A · Program Funds',
      'transparency.fundA.body': 'All program donations go into Fund A and are disbursed in full to conservation partners with zero platform fee.',
      'transparency.fundA.summaryTitle': 'Fund usage summary',
      'transparency.fundA.flowTitle': 'How funds flow',
      'transparency.fundA.flowDonate': 'Donations received',
      'transparency.fundA.flowDonateBody':
          'Donors contribute funds for conservation projects.',
      'transparency.fundA.flowHold': 'Added in full to Fund A',
      'transparency.fundA.flowHoldBody':
          'All program funds are recorded in Fund A with no platform fee.',
      'transparency.fundA.flowDisburse': 'Disbursed to implementers',
      'transparency.fundA.flowDisburseBody': 'Funds are disbursed to the organizations carrying out conservation work.',
      'transparency.fundA.flowProof': 'Proof can be checked',
      'transparency.fundA.flowProofBody': 'View status, schedules, and disbursement proof in the Disbursements tab.',
      'transparency.fundA.checkTitle': 'What you can check',
      'transparency.fundA.checkDisbursements': 'Disbursement list and status',
      'transparency.fundA.checkProof': 'Available disbursement proof',
      'transparency.fundA.checkSchedule': 'Upcoming disbursement schedules',
      'transparency.fundA.disbursed': 'Disbursed',
      'transparency.fundA.pending': 'Pending disbursement',
      'transparency.fundA.total': 'Total Fund A',
      'transparency.fundA.cta': 'Explore conservation projects',
      'transparency.fundB.badge': 'Separate from Fund A',
      'transparency.fundB.title': 'Fund B · Platform Operations',
      'transparency.fundB.body': 'Operational support and sponsors keep servers, field verification, and audits running without touching program funds.',
      'transparency.fundB.summaryTitle': 'Operational fund summary',
      'transparency.fundB.flowTitle': 'How Fund B is managed',
      'transparency.fundB.flowSupport': 'Operational support received',
      'transparency.fundB.flowSupportBody':
          'Operational support and sponsors are recorded in Fund B.',
      'transparency.fundB.flowUse': 'Used for operations',
      'transparency.fundB.flowUseBody':
          'Funds are used for platform operations and development.',
      'transparency.fundB.flowSeparate': 'Separate from project funds',
      'transparency.fundB.flowSeparateBody':
          'Fund B never mixes with program funds in Fund A.',
      'transparency.fundB.flowReserve': 'Remaining funds become reserve',
      'transparency.fundB.flowReserveBody':
          'Unused funds are shown as the reserve balance.',
      'transparency.fundB.checkTitle': 'What you can check',
      'transparency.fundB.checkCollected': 'Operational funds raised',
      'transparency.fundB.checkAllocated': 'Funds used and their percentage',
      'transparency.fundB.checkRemaining': 'Remaining reserve balance',
      'transparency.fundB.collected': 'Operational funds raised',
      'transparency.fundB.allocated': 'Used for operations',
      'transparency.fundB.remaining': 'Reserve balance',
      'transparency.fundB.cta': 'Support platform operations',
      'donatePlatform.title': 'Support Platform (Fund B)',
      'donatePlatform.bannerTitle': '100% for BlueTrack operations',
      'donatePlatform.bannerBody': 'This contribution goes to Fund B (systems, verification, and audits), completely separate from Fund A project donations.',
      'donatePlatform.amountLabel': 'Choose support amount',
      'donatePlatform.customHint': 'Custom amount',
      'donatePlatform.minimum': 'Minimum {min}',
      'donatePlatform.amountError': 'Enter a valid amount of at least {min}.',
      'donatePlatform.frequency.once': 'One-time',
      'donatePlatform.frequency.monthly': 'Monthly',
      'donatePlatform.cta': 'Send Fund B Support',
      'donatePlatform.successTitle': 'Thank you!',
      'donatePlatform.successBody': 'Your simulated support of {amount} ({frequency}) was added once to Fund B for this session.',
      'donatePlatform.backToTransparency': 'Back to Transparency',

      // --- Coastal Communities ---
      'community_title': 'Coastal Communities',
      'community_entry': 'Communities',
      'community_entry_tooltip': 'Open Coastal Communities',
      'community_intro':
          'Meet the communities that protect the sea and sustain Indonesia’s coasts.',
      'community_sample_badge': 'Sample data',
      'community_sample_semantics': 'Sample data. This community list is not from an official source yet.',
      'community_search_hint': 'Search name or region',
      'community_search_clear': 'Clear search',
      'community_filter_label': 'Activity focus',
      'community_filter_all': 'All',
      'community_focus_nelayan_kecil': 'Small-scale fishers',
      'community_focus_pengelola_mangrove': 'Mangrove stewards',
      'community_focus_budidaya_rumput_laut': 'Seaweed farming',
      'community_focus_ekowisata': 'Ecotourism',
      'community_results_loading': 'Loading communities…',
      'community_results_all': '{count} communities',
      'community_results_filtered': '{count} of {total} communities',
      'community_reset': 'Reset',
      'community_reset_all': 'Reset search & filter',
      'community_clear_focus': 'Clear focus filter only',
      'community_member_unit': 'members',
      'community_member_unit_one': 'member',
      'community_card_semantics':
          '{name}. Region {region}. Focus {focus}. {members} members.',
      'community_list_end': 'All communities are shown',
      'community_list_end_filtered': 'All matching communities are shown',
      'community_empty_title': 'No communities found',
      'community_empty_query': 'No community matches “{query}”. Try a regency, a province, or a shorter word.',
      'community_empty_focus': 'There is no {focus} community yet.',
      'community_empty_both': 'No {focus} community matches “{query}”.',
      'community_empty_data_title': 'No communities yet',
      'community_empty_data_body':
          'Coastal communities will appear here once they are available.',
      'community_error_body':
          'The community list could not be loaded. Try again in a moment.',
      'community_offline_title': 'You are offline',
      'community_offline_body': 'The community list is not stored on this device yet. Connect to the internet, then try again.',
      'community_offline_detail':
          'Communities stored on this device can still be browsed.',
      'community_card_open_hint': 'open community details',
      'community_detail_eyebrow': 'Community profile',
      'community_detail_close': 'Close community details',
      'community_detail_semantics': '{name} community details',
      'community_detail_fact_founded': 'year founded',
      'community_detail_fact_programs': 'active programs',
      'community_detail_about_title': 'Who they are',
      'community_detail_activities_title': 'What they do',
      'community_detail_why_title': 'Why it matters',
      'community_detail_programs_title': 'Programs under way',
      'community_detail_benefit_label': 'Benefit',
      'community_detail_program_semantics':
          'Program {index} of {count}: {name}. Benefit: {benefit}',
      'community_detail_needs_title': 'Support they need',
      'community_detail_needs_body':
          'What the community needs right now, for your information.',
      'community_detail_story_title': 'A voice from the coast',
      'community_detail_story_disclaimer':
          'Example narrative, not a real testimonial',
      'community_detail_offline':
          'You are offline. This profile can still be read from data on this device.',
      'community_detail_missing':
          'The full profile of this community is not available yet.',
      'community_detail_end': 'That is the whole profile of {name}.',
      'community_detail_back': 'Back to the community list',
      'community_need_relawan': 'Volunteers',
      'community_need_peralatan': 'Equipment',
      'community_need_pelatihan': 'Training',
      'community_need_bibit': 'Seedlings',
      'community_need_akses_pasar': 'Market access',
      'community_need_pendanaan': 'Funding',
      'community_need_promosi': 'Promotion',
      'community_need_kajian': 'Scientific study',
      'community_detail_jump': 'See partner & related projects',
      'community_detail_org_title': 'Accompanied by',
      'community_detail_org_open': 'View organization profile',
      'community_detail_org_semantics': 'Accompanied by {name}. {meta}.',
      'community_detail_projects_title': 'Related projects',
      'community_detail_projects_body':
          'BlueTrack projects that match this community’s work. Tap a project to see its details.',
      'community_detail_support_title': 'Lend your support',
      'community_detail_support_target':
          'The button below opens the donation for the first project above:',
      'community_support_fund_a': '100% of donations go to the program (Fund A)',
      'community_support_cta': 'Support related project',
      'community_support_cta_semantics':
          'Support related project: {project}. Opens the step to choose a donation amount.',
      'community_support_reassure':
          'You choose the amount in the next step. Nothing is paid until you confirm.',
      'community_links_loading': 'Loading partner and related projects',
      'community_links_error':
          'The partner and related projects could not be loaded.',
    },
  };
}

class _AppLocalizationsDelegate
    extends LocalizationsDelegate<AppLocalizations> {
  const _AppLocalizationsDelegate();

  @override
  bool isSupported(Locale locale) => ['id', 'en'].contains(locale.languageCode);

  @override
  Future<AppLocalizations> load(Locale locale) async =>
      AppLocalizations(locale);

  @override
  bool shouldReload(_AppLocalizationsDelegate old) => false;
}

extension L10n on BuildContext {
  String tr(String key, [Map<String, String> args = const {}]) =>
      AppLocalizations.of(this).text(key, args);
}
