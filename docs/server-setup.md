# Конфигурация виртуальной машины devops-vm

## 1. Параметры машины
VirtualBox 7.1.6 на Windows 10 Pro. Ubuntu Server 24.04 LTS amd64, 2 виртуальных CPU, 2048 МБ ОЗУ, динамический VDI 25 ГиБ. Диск хранится на D:. Для первого запуска использован носитель NoCloud.

## 2. Сетевые интерфейсы
NAT получает настройки по DHCP для выхода в интернет. Host-only имеет адреса 192.168.56.58/24 и 169.254.97.58/16 для подключения с Windows. Второй адрес соответствует имеющемуся адаптеру 169.254.97.32/16. Псевдонимы devops.local и stats.devops.local относятся к виртуальной машине.

## 3. Проброс портов
Исходное правило SSH направляет 127.0.0.1:2222 Windows на порт 22 гостя. При смене порта службы назначение правила нужно заменить на 2222. При подключении с Mac переходным узлом служит Windows. Открывать порт на внешнем интерфейсе Windows не требуется.

## 4. Учётные записи
student — первоначальный локальный администратор, группа sudo. devops — деплой и обслуживание, группа sudo, ключ Ed25519. У каталога .ssh режим 700, у authorized_keys — 600. Закрытые ключи остаются на Mac.

## 5. Служба SSH
В /etc/ssh/sshd_config.d/00-devops.conf задать Port 2222, PermitRootLogin no, PasswordAuthentication no, KbdInteractiveAuthentication no, PubkeyAuthentication yes, PermitEmptyPasswords no, MaxAuthTries 3, LoginGraceTime 30, AllowUsers devops, X11Forwarding no, ClientAliveInterval 300 и ClientAliveCountMax 2. Проверить sshd -t и sshd -T, использовать ssh.service вместо ssh.socket. До проверки нового соединения держать открытой исходную сессию.

## 6. Правила межсетевого экрана
UFW блокирует входящие и разрешает исходящие соединения по умолчанию. Настроить limit для 2222/tcp и allow для 80/tcp и 443/tcp. Уровень журналирования medium. Порты контейнеров не должны принимать запросы из внешней сети.

## 7. План снимков
- 01-clean-install — после установки и обновлений.
- 02-keys-configured — после проверки доступа devops по ключу.
- 03-ssh-hardened — после ограничения входа.
- 04-nginx-https — после проверки TLS.
- 05-docker-compose — после проверки тома PostgreSQL.
- 06-before-kr2 — перед контрольной работой.
- 07-kr2 — после успешного аудита КР2.

## 8. Веб-сервер
Пакет nginx, ресурс /etc/nginx/sites-available/devops-site и ссылка в sites-enabled. Каталог /var/www/devops-site принадлежит devops, каталоги 755, файлы 644. Рабочие процессы www-data могут читать файлы. Самоподписанный сертификат создаётся на 365 дней.

```bash
sudo openssl req -x509 -newkey rsa:2048 -nodes -days 365 -subj /CN=devops.local -addext subjectAltName=DNS:devops.local -keyout /etc/ssl/private/devops.key -out /etc/ssl/certs/devops.crt
sudo chmod 600 /etc/ssl/private/devops.key
sudo chmod 644 /etc/ssl/certs/devops.crt
sudo nginx -t && sudo systemctl reload nginx
```

Скопировать только публичный сертификат на клиент в ~/devops.crt. Сценарий scripts/deploy.sh --dry-run показывает план, без параметров выполняет доставку и проверяет HTTPS.

## 9. Контейнеризация
Docker Engine и плагин Compose из официального apt-репозитория Docker для Ubuntu. Уточнить версию командой docker version. Членство в группе docker даёт привилегии уровня root, доступ предназначен для администратора devops. Проект /home/devops/app, секреты в /home/devops/app/.env с режимом 600. Сервис db использует PostgreSQL 16 и том db_data, доступен только в сети backend. Gunicorn публикуется на 127.0.0.1:5000. Nginx передаёт /app/ на http://127.0.0.1:5000/ с удалением префикса.
