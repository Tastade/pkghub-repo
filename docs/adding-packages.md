# Добавление пакетов в зеркало

Каждый пакет — это каталог в `packages/`. Файлы с расширением `.in`
рендерятся при сборке: плейсхолдеры вида `@REPO_URL@`, `@VERSION@`,
`@TERMUX_PREFIX@` подставляются из `repo.conf`.

```
packages/mytool/
├── control.in                 # поля control (обязательно)
├── files/                     # содержимое $PREFIX
│   ├── bin/mytool.in
│   └── share/mytool/data.txt
├── postinst.in                # опционально
└── prerm.in                   # опционально
```

`files/` монтируется в `$PREFIX` Termux, то есть `files/bin/mytool`
установится как `/data/data/com.termux/files/usr/bin/mytool`.
Файлы в `files/bin/` автоматически получают права `0755`.

## Архитектуры

В `control.in` укажите одну из архитектур Termux: `all`, `aarch64`, `arm`,
`i686`, `x86_64`. Пакеты `all` попадают в индекс каждой архитектуры.

## Сборка и проверка

```bash
scripts/build-deb.sh mytool   # собрать один пакет
make test                     # пересобрать всё и проверить архив
```

## Публикация

Достаточно смержить изменения в `main`: workflow `publish.yml` пересоберёт
`dist/` и выложит зеркало на GitHub Pages.

## Готовые `.deb` от третьих лиц

Если пакет уже собран, положите файл в `dist/pool/main/` перед запуском
`scripts/build-repo.sh` — метаданные будут построены по всему содержимому
пула. Для воспроизводимости лучше держать исходники пакета в `packages/`.
