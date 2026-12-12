#!/usr/bin/env bash
# Executar somente em macOS com Xcode e ambiente de assinatura autorizado.
set -euo pipefail
cd "$(dirname "$0")"
if [[ $(uname -s) != Darwin ]] || ! command -v xcodebuild >/dev/null; then
  echo 'BLOQUEADO: macOS com Xcode necessário.' >&2; exit 2
fi
OUT="$PWD/build-output/$(date +%Y%m%d-%H%M%S)-$$"; mkdir -p "$OUT"
exec > >(tee "$OUT/build.log") 2>&1
xcodebuild -version
xcodebuild -showsdks
xcodebuild -list -project Edit_IPA.xcodeproj
EDIT_IPA_TEST_EXPORT="$OUT/export-test.zip" swift test
python3 scripts/validate.py "$OUT/export-test.zip"
# O UUID de simulador é opcional; nunca apaga simuladores ou dados existentes.
if [[ -n ${SIMULATOR_UDID:-} ]]; then
  xcodebuild -project Edit_IPA.xcodeproj -scheme Edit_IPA -configuration Debug -destination "id=$SIMULATOR_UDID" -derivedDataPath "$OUT/sim" CODE_SIGNING_ALLOWED=NO build
  xcrun simctl boot "$SIMULATOR_UDID" || true
  xcrun simctl bootstatus "$SIMULATOR_UDID" -b
  APP="$OUT/sim/Build/Products/Debug-iphonesimulator/Edit_IPA.app"
  xcrun simctl install "$SIMULATOR_UDID" "$APP"
  xcrun simctl launch "$SIMULATOR_UDID" local.edit-ipa.pilot
  sleep 3
  xcrun simctl io "$SIMULATOR_UDID" screenshot "$OUT/simulator-start.png"
  echo 'Simulador: abertura e captura executadas. Não equivale a teste funcional da interface.'
else
  xcodebuild -project Edit_IPA.xcodeproj -scheme Edit_IPA -configuration Debug -destination 'generic/platform=iOS Simulator' -derivedDataPath "$OUT/sim" CODE_SIGNING_ALLOWED=NO build
  echo 'Simulador: compilado; execução pendente (SIMULATOR_UDID não indicado).'
fi
# Nunca fabrica IPA sem assinatura, e não instala em dispositivo sem ação separada.
if [[ -z ${DEVELOPMENT_TEAM:-} ]]; then
  echo 'BLOQUEADO para IPA instalável: DEVELOPMENT_TEAM não indicado.'; exit 3
fi
DEST='generic/platform=iOS'
if [[ -n ${DEVICE_UDID:-} ]]; then DEST="id=$DEVICE_UDID"; fi
# Permite provisionamento apenas quando solicitado expressamente pelo operador.
PROVISION=()
if [[ ${ALLOW_PROVISIONING_UPDATES:-0} == 1 ]]; then PROVISION=(-allowProvisioningUpdates); fi
if [[ ${#PROVISION[@]} -gt 0 ]]; then
  xcodebuild -project Edit_IPA.xcodeproj -scheme Edit_IPA -configuration Debug -destination "$DEST" -derivedDataPath "$OUT/device" DEVELOPMENT_TEAM="$DEVELOPMENT_TEAM" "${PROVISION[@]}" build
else
  xcodebuild -project Edit_IPA.xcodeproj -scheme Edit_IPA -configuration Debug -destination "$DEST" -derivedDataPath "$OUT/device" DEVELOPMENT_TEAM="$DEVELOPMENT_TEAM" build
fi
APP="$OUT/device/Build/Products/Debug-iphoneos/Edit_IPA.app"
test -d "$APP"; test -s "$APP/embedded.mobileprovision"
codesign --verify --deep --strict "$APP"
mkdir -p "$OUT/package/Payload"; ditto "$APP" "$OUT/package/Payload/Edit_IPA.app"
(cd "$OUT/package" && /usr/bin/zip -qry "$OUT/Edit_IPA-test.ipa" Payload)
/usr/bin/unzip -t "$OUT/Edit_IPA-test.ipa"
shasum -a 256 "$OUT/Edit_IPA-test.ipa" > "$OUT/Edit_IPA-test.ipa.sha256"
echo "IPA assinado e empacotado: $OUT/Edit_IPA-test.ipa. Instalação e homologação funcional pendentes."
