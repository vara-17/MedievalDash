#!/bin/sh
# Compila los plugins de Android y copia cada .aar a su addon de Godot.
# Uso: sh tools/build_android_plugin.sh [google_sign_in|rewarded_ads]   (sin nada, los dos)
set -e
ROOT="$(cd "$(dirname "$0")/.." && pwd)"
# Los dos usan el mismo Gradle.
GRADLEW="$ROOT/plugins/google_sign_in_android/gradlew"

export ANDROID_HOME="${ANDROID_HOME:-$HOME/Library/Android/sdk}"
if [ -z "$JAVA_HOME" ] && [ -d /Library/Java/JavaVirtualMachines/temurin-17.jdk ]; then
	export JAVA_HOME=/Library/Java/JavaVirtualMachines/temurin-17.jdk/Contents/Home
fi

# build <carpeta del addon> <nombre del plugin>
build() {
	SRC="$ROOT/plugins/$1_android"
	DEST="$ROOT/addons/$1/bin"
	"$GRADLEW" -p "$SRC" --no-daemon assembleRelease
	mkdir -p "$DEST"
	cp "$SRC/build/outputs/aar/$2-release.aar" "$DEST/$2.aar"
	echo "Plugin copiado a $DEST/$2.aar"
}

case "${1:-todos}" in
	google_sign_in) build google_sign_in GoogleSignIn ;;
	rewarded_ads) build rewarded_ads RewardedAds ;;
	todos)
		build google_sign_in GoogleSignIn
		build rewarded_ads RewardedAds
		;;
	*)
		echo "Plugin desconocido: $1" >&2
		exit 1
		;;
esac
