Taruh ikon kategori di folder ini, satu file per kategori:

  penyu.png
  karang.png
  mangrove.png
  mamalia_laut.png
  lamun.png
  semua.png        (opsional, ikon "Semua")

Format PNG persegi (mis. 96x96), latar transparan.
Selama file belum ada, aplikasi memakai ikon Material bawaan.

## coral.svg

Ikon karang untuk indikator "Tutupan karang". Dipakai di dua tempat: kartu
indikator pada halaman Pemantauan Laut dan baris "Tutupan karang" di bottom
sheet Informasi pemantauan. Keduanya memakai `CoralIcon`
(`lib/shared/widgets/coral_icon.dart`), yang mewarnai ulang SVG ini dengan
`AppColors.oceanDeep` (#075985) supaya setara dengan ikon Material di
sebelahnya. Berkas SVG-nya bisa diedit langsung di Figma atau Illustrator.
