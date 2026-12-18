#!/usr/bin/env bash
set -uo pipefail
export LC_ALL=C
PASS=0 FAIL=0
check() {
    if [[ "$2" == "$3" ]]; then
        echo "[OK] $1"; ((++PASS))
    else
        echo "[FAIL] $1 (ожидалось $2, получено $3)"; ((++FAIL))
    fi
}
echo "Аудит $(hostname -f) $(date '+%F %R')"
echo '[1] Служба SSH'
config=$(sudo sshd -T) || exit 1
option() { awk -v key="$1" '$1==key {print $2}' <<< "$config"; }
check 'Вход root' no "$(option permitrootlogin)"
check 'Вход по паролю' no "$(option passwordauthentication)"
check 'Порт SSH изменён' yes "$(option port | awk '$1==22 {bad=1} END{print NR && !bad?"yes":"no"}')"
check MaxAuthTries 3 "$(option maxauthtries)"
echo '[2] Межсетевой экран'
rules=$(sudo env LC_ALL=C ufw status verbose) || exit 1
check UFW active "$(awk '/^Status:/{print $2}' <<< "$rules")"
check 'Входящий трафик' deny "$(awk '/^Default:/{print $2}' <<< "$rules")"
echo '[3] Учётные записи'
awk -F: '$3>=1000 && $3<65534 {print $1, $3}' /etc/passwd
echo '[4] Веб-сервер'
check Nginx active "$(systemctl is-active nginx)"
sudo nginx -t
check 'Синтаксис Nginx' 0 "$?"
openssl x509 -in /etc/ssl/certs/devops.crt -noout -checkend "$((30*86400))"
check 'Срок действия сертификата' 0 "$?"
unsafe=$(find /var/www/devops-site -perm -o+w -print -quit) || unsafe=error
check 'Права сайта и ключа TLS' 600 "$unsafe$(sudo stat -c %a /etc/ssl/private/devops.key)"
echo '[5] Контейнеризация'
check Docker active "$(systemctl is-active docker)"
check PostgreSQL healthy "$(docker inspect -f '{{.State.Health.Status}}' app-db-1)"
ports=$(ss -H -ltn | awk '$4~/:(5000|5432)$/ && $4!~/^127[.]0[.]0[.]1:/ {print $4}') || ports=error
check 'Нет внешних портов приложения и БД' '' "$ports"
check 'Права .env' 600 "$(stat -c %a "$HOME/app/.env")"
echo "Пройдено: $PASS, не пройдено: $FAIL"
[[ $FAIL -eq 0 ]]
