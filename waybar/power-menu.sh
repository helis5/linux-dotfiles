#!/usr/bin/env bash
# Меню питания через wofi: блокировка, сон, перезагрузка, выключение, выход из sway.
# Положить в ~/.config/waybar/power-menu.sh

pick() {
    wofi --dmenu --prompt "$1" --width 320 --height 300 \
        --cache-file /dev/null --sort-order=default
}

# Подтверждение: "Нет" стоит первым, чтобы случайный Enter ничего не выключил
confirm() {
    [ "$(printf 'Нет\nДа\n' | pick "$1")" = "Да" ]
}

choice=$(printf '%s\n' \
    "🔒 Блокировка" \
    "💤 Сон" \
    "🔄 Перезагрузка" \
    "🔌 Выключение" \
    "🚪 Выйти из sway" | pick "Питание") || exit 0

case "$choice" in
    *Блокировка*)   swaylock -f -c 1c211d ;;
    *Сон*)          systemctl suspend ;;
    *Перезагрузка*) confirm "Перезагрузить?" && systemctl reboot ;;
    *Выключение*)   confirm "Выключить?"     && systemctl poweroff ;;
    *Выйти*)        confirm "Выйти из sway?" && swaymsg exit ;;
esac
