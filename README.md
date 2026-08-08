# PkgHub — APT-зеркало для Termux

Полноценный APT-репозиторий для Termux и пакет-конфигуратор `pkghub-repo`,
который при установке сам прописывает зеркало, ставит ключ подписи и обновляет
индекс пакетов.

```
curl -fsSL https://tastade.github.io/pkghub-repo/install.sh | bash
```

После установки:

```
$ pkghub status
Mirror      https://tastade.github.io/pkghub-repo
Suite       termux
Components  main
State       enabled (/data/data/com.termux/files/usr/etc/apt/sources.list.d/pkghub.list)

$ pkg install hello-pkghub
```

## Что внутри

| Путь | Назначение |
| --- | --- |
| `repo.conf` | единая точка настройки: URL зеркала, suite, компоненты, архитектуры, ключ |
| `packages/pkghub-repo/` | пакет-конфигуратор: `pkghub` CLI + maintainer-скрипты |
| `packages/hello-pkghub/` | тестовый пакет для проверки зеркала «от и до» |
| `scripts/` | сборка `.deb`, генерация метаданных, подпись, лендинг, тесты |
| `site/` | лендинг зеркала и `install.sh` |
| `.github/workflows/publish.yml` | сборка и публикация зеркала на GitHub Pages |

Опубликованное зеркало имеет стандартную структуру Debian-архива:

```
/                              index.html          лендинг
/install.sh                                        установщик в одну строку
/pkghub-repo-latest.deb                            конфигуратор (стабильная ссылка)
/pkghub.asc                                        публичный ключ архива
/dists/termux/InRelease                            подписанный индекс suite
/dists/termux/main/binary-aarch64/Packages{,.gz,.xz}
/pool/main/*.deb
```

Архитектуры: `all`, `aarch64`, `arm`, `i686`, `x86_64` (имена Termux).

## Команда `pkghub`

| Команда | Действие |
| --- | --- |
| `pkghub enable` | добавить зеркало в apt-источники |
| `pkghub disable` | убрать зеркало |
| `pkghub update` | обновить индекс только этого зеркала |
| `pkghub status` | показать текущую конфигурацию |
| `pkghub mirror <url>` | переключиться на другое зеркало |
| `pkghub packages` | список пакетов зеркала |
| `pkghub doctor` | диагностика конфигурации и доступности |

Пользовательские переопределения хранятся в `$PREFIX/etc/pkghub/pkghub.conf`,
значения по умолчанию — в `$PREFIX/share/pkghub/pkghub.env`.

## Сборка локально

```bash
make all     # собрать пакеты, метаданные и лендинг в dist/
make test    # собрать и проверить архив временным экземпляром apt
make serve   # отдать dist/ на http://localhost:8080
make lint    # проверка shell-скриптов
```

`make test` поднимает изолированный apt (свои `Dir::State`, `Dir::Cache`),
подключает `file://dist` как источник и убеждается, что `apt-get update`
проходит, а оба пакета разрешаются и содержат ожидаемые файлы.

## Публикация

Пуш в `main` запускает `publish.yml`: сборка архива и деплой `dist/` на GitHub
Pages. Один раз нужно включить Pages в настройках репозитория
(*Settings → Pages → Source: GitHub Actions*).

Подпись архива включается секретом `GPG_PRIVATE_KEY` — см.
[docs/signing.md](docs/signing.md). Без него архив публикуется неподписанным,
и apt-источник автоматически получает опцию `[trusted=yes]`.

## Добавление своих пакетов

См. [docs/adding-packages.md](docs/adding-packages.md).

## Лицензия

[MIT](LICENSE)
