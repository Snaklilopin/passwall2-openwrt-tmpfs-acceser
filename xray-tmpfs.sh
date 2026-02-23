#!/bin/sh

#CFG

GEOVIEW_BIN="/usr/bin/geoview"
SINGBOX_BIN="/usr/bin/sing-box"
XRAY_BIN="/usr/bin/xray"
HYSTERIA_BIN="/usr/bin/hysteria"

GEO_DIR="/usr/share/v2ray"

TMP_GEOVIEW="/tmp/geoview/geoview"
TMP_SINGBOX="/tmp/sing-box/sing-box"
TMP_XRAY="/tmp/xray/xray"
TMP_HYSTERIA="/tmp/hysteria/hysteria"

TMP_GEO_DIR="/tmp/v2ray"

 
file_age_days() {
    now=$(date +%s)
    file_time=$(date -r "$1" +%s 2>/dev/null)
    echo $(( (now - file_time) / 86400 ))
}

ask_move_binary() {
    NAME="$1"
    SRC="$2"
    DST="$3"

    if [ -f "$SRC" ]; then
        echo "$NAME found at $SRC"
        printf "Move $NAME to $DST ? [y/N]: "
        read ans
        if [ "$ans" = "y" ] || [ "$ans" = "Y" ]; then
            mkdir -p "$(dirname "$DST")"
            cp "$SRC" "$DST" && chmod +x "$DST"
            ACTIVE="$DST (TMPFS)"
            MOVED_ANY=1
        else
            ACTIVE="$SRC (ORIGINAL)"
        fi
    else
        echo "$NAME NOT FOUND at $SRC"
        printf "Create tmp location for $NAME anyway? [y/N]: "
        read ans
        if [ "$ans" = "y" ] || [ "$ans" = "Y" ]; then
            mkdir -p "$(dirname "$DST")"
            ACTIVE="$DST (EMPTY TMP LOCATION)"
            MOVED_ANY=1
        else
            ACTIVE="$SRC (NOT PRESENT)"
        fi
    fi

    echo "$NAME -> $ACTIVE"
    echo
}

echo "========== Checking binaries =========="

MOVED_ANY=0

ask_move_binary "geoview" "$GEOVIEW_BIN" "$TMP_GEOVIEW"
ask_move_binary "sing-box" "$SINGBOX_BIN" "$TMP_SINGBOX"
ask_move_binary "xray" "$XRAY_BIN" "$TMP_XRAY"
ask_move_binary "hysteria2" "$HYSTERIA_BIN" "$TMP_HYSTERIA"


echo "========== GEO STATUS =========="
echo "System time: $(date '+%Y-%m-%d %H:%M:%S')"
echo

GEOIP="$GEO_DIR/geoip.dat"
GEOSITE="$GEO_DIR/geosite.dat"

for f in "$GEOIP" "$GEOSITE"; do
    if [ -f "$f" ]; then
        echo "$(basename "$f"):"
        echo "  Last modified: $(date -r "$f" '+%Y-%m-%d %H:%M:%S')"
        echo "  Age: $(file_age_days "$f") days"
        echo "  Size: $(stat -c%s "$f") bytes"
        echo
    else
        echo "$(basename "$f") not found"
        echo
    fi
done

printf "Move GEO files to /tmp? [y/N]: "
read move_geo

if [ "$move_geo" = "y" ] || [ "$move_geo" = "Y" ]; then
    mkdir -p "$TMP_GEO_DIR"
    cp "$GEOIP" "$TMP_GEO_DIR/" 2>/dev/null
    cp "$GEOSITE" "$TMP_GEO_DIR/" 2>/dev/null
    ACTIVE_GEO="$TMP_GEO_DIR (TMPFS)"
    MOVED_ANY=1
else
    ACTIVE_GEO="$GEO_DIR (ORIGINAL)"
fi

echo

printf "Do you want to update GEO databases? [y/N]: "
read update_geo

if [ "$update_geo" = "y" ] || [ "$update_geo" = "Y" ]; then
    echo "Updating GEO..."
    wget -q -O "$GEO_DIR/geoip.dat" https://github.com/1andrevich/Re-filter-lists/latest/download/geoip.dat
    wget -q -O "$GEO_DIR/geosite.dat" https://github.com/1andrevich/Re-filter-lists/latest/download/geosite.dat
    echo "GEO updated."
else
    echo "GEO update skipped."
fi

#just set your geo man

echo
echo "========== ACTIVE PATHS =========="
echo "geoview   -> $TMP_GEOVIEW"
echo "sing-box  -> $TMP_SINGBOX"
echo "xray      -> $TMP_XRAY"
echo "hysteria2 -> $TMP_HYSTERIA"
echo
echo "GEO files -> $ACTIVE_GEO"
echo "=================================="

if [ "$MOVED_ANY" -eq 0 ]; then
    echo
    echo "You refused to move everything."
    echo "Why do you even need /tmp then?"
fi

echo
echo "Done."
