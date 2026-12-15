# Aturan R8/ProGuard tambahan untuk build release.
# Flutter sudah menyertakan consumer rules untuk engine/plugin; file ini
# menjaga kelas entry point aplikasi agar tidak dihapus oleh shrinker.
-keep class id.polinema.jti.secure_campus_notes.MainActivity { *; }
