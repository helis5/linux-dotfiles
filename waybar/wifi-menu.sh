#!/usr/bin/env bash
# Меню выбора Wi-Fi через wofi (без терминала).
# Положить в ~/.config/waybar/wifi-menu.sh и сделать исполняемым: chmod +x
# Зависимости: wofi, nmcli (network-manager), zenity (окно ввода пароля), notify-send

NL=$'\n'

pick() {
    wofi --dmenu --prompt "$1" --cache-file /dev/null --sort-order=default
}

ask_password() {
    zenity --entry --hide-text --title "Wi-Fi" \
        --text "Пароль для сети «$1»:" --width 360 2>/dev/null
}

# Если Wi-Fi выключен — включаем
if [ "$(nmcli radio wifi)" != "enabled" ]; then
    nmcli radio wifi on
    sleep 2
fi

nmcli device wifi rescan >/dev/null 2>&1

lines=$(nmcli -t --escape no -f IN-USE,SIGNAL,SECURITY,SSID device wifi list |
    awk -F: '
        {
            ssid = $4
            for (i = 5; i <= NF; i++) ssid = ssid ":" $i
            if (ssid == "" || seen[ssid]++) next
            mark = ($1 == "*") ? "●" : " "
            lock = ($3 == "" || $3 == "--") ? "  " : "🔒"
            printf "%s %3s%%  %s  ›  %s\n", mark, $2, lock, ssid
        }')

choice=$(printf '%s\n%s\n' "$lines" "⚙  Настройки сетей…" | pick "Wi-Fi") || exit 0
[ -z "$choice" ] && exit 0

if [[ "$choice" == "⚙"* ]]; then
    exec nm-connection-editor
fi

prefix=${choice%%›*}
ssid=${choice#*›}
ssid=${ssid#"${ssid%%[![:space:]]*}"}      # убрать пробелы в начале
ssid=${ssid%"${ssid##*[![:space:]]}"}      # и в конце

if [[ "$prefix" == "●"* ]]; then
    notify-send "Wi-Fi" "Уже подключено: $ssid"
    exit 0
fi

was_saved=0
if nmcli -g NAME connection show | grep -Fxq -- "$ssid"; then
    # Сеть уже сохранена — пароль не нужен
    was_saved=1
    cmd=(nmcli connection up id "$ssid")
elif [[ "$prefix" == *"🔒"* ]]; then
    pass=$(ask_password "$ssid") || exit 0
    [ -z "$pass" ] && exit 0
    cmd=(nmcli device wifi connect "$ssid" password "$pass")
else
    cmd=(nmcli device wifi connect "$ssid")
fi

notify-send -t 2000 "Wi-Fi" "Подключаюсь к $ssid…"
if out=$("${cmd[@]}" 2>&1); then
    notify-send "Wi-Fi" "Подключено: $ssid"
else
    # Неудачная попытка оставляет сохранённый профиль с неверным паролем.
    # Удаляем его, чтобы в следующий раз пароль спросили заново.
    if [ "$was_saved" -eq 0 ]; then
        nmcli connection delete id "$ssid" >/dev/null 2>&1
    fi
    notify-send -u critical "Wi-Fi" "Не удалось подключиться к $ssid:${NL}$out"
fi
