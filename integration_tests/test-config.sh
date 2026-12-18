#!/bin/bash

set -euo pipefail

REQUIRED_FILES=(
	/usr/lib/bootc/kargs.d/99-thinkpad-fan-control.toml
	/usr/lib/modprobe.d/t470s-i915.conf
	/usr/lib/dracut/dracut.conf.d/20-t470s-early-kms.conf
	/usr/lib/dracut/dracut.conf.d/20-t470s-bootc-ostree.conf
	/etc/greetd/config.toml
	/usr/share/factory/var/lib/noctalia-greeter/greeter.toml
	/usr/lib/tmpfiles.d/tlp.conf
	/usr/lib/tmpfiles.d/noctalia-greeter.conf
	/usr/lib/systemd/system/cjk-fonts-flatpak.service
	/usr/lib/systemd/system/setsebool-domain-kernel-load-modules.service
	/usr/libexec/gvfs-udisks2-volume-monitor
	/usr/share/xdg-desktop-portal/portals/luciole.portal
	/usr/share/dbus-1/services/dev.noctalia.luciole.FileManager1.service
	/usr/share/dbus-1/services/org.freedesktop.impl.portal.desktop.luciole.service
	/usr/share/applications/dev.noctalia.luciole.desktop
	/usr/share/applications/dev.noctalia.luciole-chooser.desktop
	/etc/xdg/autostart/udiskie.desktop
	/usr/share/cjk-fonts-flatpak/fonts.conf
	/etc/skel/.var/app/org.mozilla.firefox/config/fontconfig/fonts.conf
	'/usr/share/fonts/archivo/Archivo[wdth,wght].ttf'
	'/usr/share/fonts/archivo/Archivo-Italic[wdth,wght].ttf'
	/usr/share/fonts/archivo/OFL.txt
)

FORBIDDEN_FILES=(
	/usr/share/ublue-os/homebrew/preinstall.d/compass.Brewfile
	/usr/lib/systemd/user/compass.service
	/usr/lib/systemd/user-preset/01-compass.preset
	/etc/systemd/user/graphical-session.target.wants/compass.service
	/usr/share/glib-2.0/schemas/zz1-bluefin-compass.gschema.override
	/etc/dconf/db/distro.d/07-bluefin-compass
	/usr/share/dbus-1/services/org.freedesktop.FileManager1.service
	/usr/share/applications/org.gnome.Nautilus.desktop
)

FAILED=0

fail() {
	echo "FAIL: $1" >&2
	FAILED=$((FAILED + 1))
}

echo 'Checking required files...'
for FILE in "${REQUIRED_FILES[@]}"; do
	if [ -f "$FILE" ]; then
		echo "OK: ${FILE}"
	else
		fail "${FILE} does not exist"
	fi
done

echo 'Checking removed files...'
for FILE in "${FORBIDDEN_FILES[@]}"; do
	if [ -e "$FILE" ] || [ -L "$FILE" ]; then
		fail "${FILE} should have been removed"
	else
		echo "OK: absent ${FILE}"
	fi
done

echo 'Checking file contents...'
if grep -q 'thinkpad_acpi.fan_control=1' /usr/lib/bootc/kargs.d/99-thinkpad-fan-control.toml; then
	echo 'OK: kargs definition contains fan_control'
else
	fail 'kargs definition missing thinkpad_acpi.fan_control=1'
fi

for OPTION in enable_guc=2 enable_psr=1 enable_rc6=7; do
	if grep -q "$OPTION" /usr/lib/modprobe.d/t470s-i915.conf; then
		echo "OK: i915 option ${OPTION}"
	else
		fail "i915 option ${OPTION} missing from t470s-i915.conf"
	fi
done

if grep -qi 'noctalia' /etc/greetd/config.toml; then
	echo 'OK: greetd is configured for noctalia-greeter'
else
	fail 'greetd config does not reference noctalia-greeter'
fi

if fc-match -f '%{family}\n' Archivo 2>/dev/null | grep -q 'Archivo'; then
	echo 'OK: Archivo is available to fontconfig'
else
	fail 'fontconfig cannot resolve Archivo'
fi

if grep -q '^Interfaces=org.freedesktop.impl.portal.FileChooser' /usr/share/xdg-desktop-portal/portals/luciole.portal; then
	echo 'OK: Luciole portal provides FileChooser'
else
	fail 'Luciole portal does not provide FileChooser'
fi

if grep -q '^Name=org.freedesktop.FileManager1$' /usr/share/dbus-1/services/dev.noctalia.luciole.FileManager1.service; then
	echo 'OK: Luciole provides org.freedesktop.FileManager1'
else
	fail 'Luciole FileManager1 service is not configured correctly'
fi

if grep -q '^org.freedesktop.impl.portal.FileChooser=luciole;gtk$' /etc/xdg-desktop-portal/niri-portals.conf; then
	echo 'OK: portal config prefers Luciole FileChooser'
else
	fail 'portal config does not prefer Luciole FileChooser'
fi

if grep -q '^inode/directory=dev.noctalia.luciole.desktop$' /etc/xdg/mimeapps.list; then
	echo 'OK: Luciole is the default file manager'
else
	fail 'inode/directory does not default to Luciole'
fi

if grep -q '^Exec=udiskie ' /etc/xdg/autostart/udiskie.desktop; then
	echo 'OK: udiskie autostart entry is configured'
else
	fail 'udiskie autostart entry is not configured'
fi

if [ "$FAILED" -gt 0 ]; then
	echo "${FAILED} config check(s) failed" >&2
	exit 1
fi

echo 'All config checks passed.'
