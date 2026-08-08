# Подпись архива

Без ключа архив публикуется неподписанным, и apt-источник получает опцию
`[trusted=yes]`. Это работает, но правильное зеркало должно быть подписано —
тогда конфигуратор ставит ключ в
`$PREFIX/share/pkghub/pkghub-archive-keyring.gpg`, а источник использует
`[signed-by=...]`.

## 1. Создать ключ

```bash
gpg --batch --quick-generate-key "PkgHub Archive <you@example.com>" rsa4096 sign never
gpg --list-secret-keys --with-colons | awk -F: '/^fpr/{print $10; exit}'   # KEY_ID
```

## 2. Добавить приватный ключ в секреты репозитория

```bash
gpg --armor --export-secret-keys <KEY_ID>
```

Вывод целиком (вместе со строками `-----BEGIN/END PGP PRIVATE KEY BLOCK-----`)
положить в *Settings → Secrets and variables → Actions → New repository secret*
с именем `GPG_PRIVATE_KEY`. Ключ создавайте без пароля — иначе `gpg` в CI не
сможет подписать неинтерактивно.

Приватный ключ **никогда** не коммитится в репозиторий.

## 3. Собрать локально с подписью

```bash
GPG_KEY_ID=<KEY_ID> make all
```

Скрипты сами экспортируют публичный ключ в `dist/pkghub.asc` и
`dist/pkghub-archive-keyring.gpg`, вкладывают его в пакет `pkghub-repo` и
создают `InRelease` + `Release.gpg`.

## 4. Смена ключа

Соберите и опубликуйте новую версию `pkghub-repo` (увеличьте
`CONFIGURATOR_VERSION` в `repo.conf`) — она принесёт пользователям новый
keyring через обычный `apt upgrade`.
