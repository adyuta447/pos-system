# Perintah harian. Jalankan dari folder mobile/: `make check`, `make apk`, `make install`.
PACKAGES := packages/pos_core packages/pos_data packages/pos_printer packages/pos_ui apps/kasir
ADB := /opt/homebrew/share/android-commandlinetools/platform-tools/adb
APK_OUT := apps/kasir/build/app/outputs/flutter-apk

.PHONY: check analyze test format apk install

## Format + analyze + test semua paket.
check: format analyze test

format:
	dart format $(addsuffix /lib,$(PACKAGES)) $(addsuffix /test,$(PACKAGES))

analyze:
	@for p in $(PACKAGES); do echo "== $$p"; (cd $$p && dart analyze) || exit 1; done

test:
	@for p in $(PACKAGES); do echo "== $$p"; (cd $$p && flutter test) || exit 1; done

## Build APK release (arm & arm64) lalu salin ke root repo.
apk:
	cd apps/kasir && flutter build apk --release --split-per-abi --target-platform android-arm,android-arm64
	cp $(APK_OUT)/app-arm64-v8a-release.apk ../bayarin-arm64.apk
	cp $(APK_OUT)/app-armeabi-v7a-release.apk ../bayarin-armv7.apk

## Pasang ke tablet tanpa menghapus data (-r). Jangan pakai `flutter run`: bisa uninstall.
install:
	$(ADB) install -r ../bayarin-arm64.apk
