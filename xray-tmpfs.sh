#!/bin/sh

# user confs

# original 
GEOVIEW_BIN="/usr/bin/geoview"
SINGBOX_BIN="/usr/bin/sing-box"
XRAY_BIN="/usr/bin/xray"
HYSTERIA_BIN="/usr/bin/hysteria"

# separate TMP binary paths (edit as you like)
GEOVIEW_TMP_BIN="/tmp/geoview/geoview"
SINGBOX_TMP_BIN="/tmp/sing-box/sing-box"
XRAY_TMP_BIN="/tmp/xray/xray"
HYSTERIA_TMP_BIN="/tmp/hysteria/hysteria"

# geo paths 
GEO_DIR="/usr/share/v2ray"
TMP_GEO_DIR="/tmp/v2ray"

# geo url
GEOIP_URL="https://github.com/1andrevich/Re-filter-lists/releases/latest/download/geoip.dat"
GEOSITE_URL="https://github.com/1andrevich/Re-filter-lists/releases/latest/download/geosite.dat"

MIN_SIZE=102400

# ETO TIPO POMOSHNIKI

say() {
    echo "$1"
    logger -t proxy-manager "$1" 2>/dev/null
}

exists_bin() {
    [ -x "$1" ]
}

exists_file() {
    [ -s "$1" ]
}

file_age_days() {
    FILE="$1"
    NOW=$(date +%s)
    MOD=$(date -r "$FILE" +%s 2>/dev/null)
    [ -z "$MOD" ] && echo "unknown" && return
    echo $(( (NOW - MOD) / 86400 ))
}

move_bin() {
    SRC="$1"
    DST="$2"

    mkdir -p "$(dirname "$DST")"
    cp "$SRC" "$DST" && chmod 755 "$DST" && \
    say "Moved to $DST"
}

move_geo() {
    mkdir -p "$TMP_GEO_DIR"
    cp "$GEO_DIR"/*.dat "$TMP_GEO_DIR"/ 2>/dev/null
    say "Geo files copied to $TMP_GEO_DIR"
}

update_geo() {
    NAME="$1"
    URL="$2"

    TARGET="$GEO_DIR/$NAME"
    [ -f "$TMP_GEO_DIR/$NAME" ] && TARGET="$TMP_GEO_DIR/$NAME"

    OLD_TIME=$(date -r "$TARGET" "+%Y-%m-%d %H:%M:%S" 2>/dev/null)

    wget -q -T 30 -O "$NAME.new" "$URL" || {
        say "$NAME download failed"
        return
    }

    SIZE=$(wc -c < "$NAME.new")

    if [ "$SIZE" -lt "$MIN_SIZE" ]; then
        say "$NAME too small"
        rm -f "$NAME.new"
        return
    fi

    if ! cmp -s "$NAME.new" "$TARGET" 2>/dev/null; then
        mv "$NAME.new" "$TARGET"
        NEW_TIME=$(date -r "$TARGET" "+%Y-%m-%d %H:%M:%S")
        echo
        echo "$NAME updated"
        echo "Old time: ${OLD_TIME:-none}"
        echo "New time: $NEW_TIME"
        echo "Size: $SIZE bytes"
    else
        rm -f "$NAME.new"
        say "$NAME already up-to-date"
    fi
}

get_active_bin_path() {
    ORIG="$1"
    TMP="$2"

    if [ -x "$TMP" ]; then
        echo "$TMP (TMPFS)"
    else
        echo "$ORIG (ORIGINAL)"
    fi
}

get_active_geo_path() {
    FILE="$1"
    if [ -f "$TMP_GEO_DIR/$FILE" ]; then
        echo "$TMP_GEO_DIR/$FILE (TMPFS)"
    else
        echo "$GEO_DIR/$FILE (ORIGINAL)"
    fi
}

show_geo_info() {

    echo
    echo "========== GEO STATUS =========="
    echo "System time: $(date "+%Y-%m-%d %H:%M:%S")"
    echo

    for FILE in geoip.dat geosite.dat; do

        TARGET="$GEO_DIR/$FILE"
        [ -f "$TMP_GEO_DIR/$FILE" ] && TARGET="$TMP_GEO_DIR/$FILE"

        if exists_file "$TARGET"; then
            TIME=$(date -r "$TARGET" "+%Y-%m-%d %H:%M:%S")
            SIZE=$(wc -c < "$TARGET")
            AGE=$(file_age_days "$TARGET")

            echo "$FILE:"
            echo "  Last modified: $TIME"
            echo "  Age: $AGE days"
            echo "  Size: $SIZE bytes"
        else
            echo "$FILE: NOT FOUND"
        fi
        echo
    done

    echo "================================"
}

# Check binares

echo "========== Checking binaries =========="

exists_bin "$GEOVIEW_BIN"   && say "geoview: OK"   || say "geoview: NOT FOUND"
exists_bin "$SINGBOX_BIN"   && say "sing-box: OK"  || say "sing-box: NOT FOUND"
exists_bin "$XRAY_BIN"      && say "xray: OK"      || say "xray: NOT FOUND"
exists_bin "$HYSTERIA_BIN"  && say "hysteria2: OK" || say "hysteria2: NOT FOUND"

echo "======================================="

ACTION_DONE=0

# Move binares

echo
echo "Move binaries to /tmp? [y/N]"
read MOVE_BIN

if [ "$MOVE_BIN" = "y" ] || [ "$MOVE_BIN" = "Y" ]; then

    exists_bin "$GEOVIEW_BIN"   && move_bin "$GEOVIEW_BIN"   "$GEOVIEW_TMP_BIN"
    exists_bin "$SINGBOX_BIN"   && move_bin "$SINGBOX_BIN"   "$SINGBOX_TMP_BIN"
    exists_bin "$XRAY_BIN"      && move_bin "$XRAY_BIN"      "$XRAY_TMP_BIN"
    exists_bin "$HYSTERIA_BIN"  && move_bin "$HYSTERIA_BIN"  "$HYSTERIA_TMP_BIN"

    ACTION_DONE=1
fi

# Move geo

echo
echo "Move GEO files to /tmp? [y/N]"
read MOVE_GEO

if [ "$MOVE_GEO" = "y" ] || [ "$MOVE_GEO" = "Y" ]; then
    move_geo
    ACTION_DONE=1
fi

# Geo Information

show_geo_info

# Update it if u dont like it for sure

echo "Do you want to update GEO databases? [y/N]"
read UPDATE_GEO

if [ "$UPDATE_GEO" = "y" ] || [ "$UPDATE_GEO" = "Y" ]; then
    update_geo geoip.dat "$GEOIP_URL"
    update_geo geosite.dat "$GEOSITE_URL"
    ACTION_DONE=1
else
    say "GEO update skipped"
fi

# Active path info

echo
echo "========== ACTIVE PATHS =========="

echo "geoview  -> $(get_active_bin_path "$GEOVIEW_BIN" "$GEOVIEW_TMP_BIN")"
echo "sing-box -> $(get_active_bin_path "$SINGBOX_BIN" "$SINGBOX_TMP_BIN")"
echo "xray     -> $(get_active_bin_path "$XRAY_BIN" "$XRAY_TMP_BIN")"
echo "hysteria -> $(get_active_bin_path "$HYSTERIA_BIN" "$HYSTERIA_TMP_BIN")"

echo
echo "geoip.dat   -> $(get_active_geo_path geoip.dat)"
echo "geosite.dat -> $(get_active_geo_path geosite.dat)"

echo "=================================="

# Bullet-proof

if [ "$ACTION_DONE" -eq 0 ]; then
    echo
    echo "Then why do you even need to put anything into /tmp in the first place?"
fi

echo
echo "Done."
exit 0