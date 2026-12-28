# Авторство и лицензии

Rapture’s Fall — неофициальный фанатский проект. BioShock, названия и элементы исходной вселенной принадлежат соответствующим правообладателям. Проект не аффилирован с издателем или разработчиками серии. Лицензия MIT в файле LICENSE относится к собственному коду проекта.

## Внешние компоненты

- [Godot Engine](https://godotengine.org/license/) 4.7.2 распространяется по MIT. Список уведомлений движка и его зависимостей включается в сборку как Godot-Licenses.txt из API Engine.
- [Jost](https://github.com/google/fonts/tree/main/ofl/jost) — The Jost Project Authors, [SIL Open Font License 1.1](assets/fonts/jost-OFL.txt).
- [Poiret One](https://github.com/google/fonts/tree/main/ofl/poiretone) — The Poiret One Project Authors, [SIL Open Font License 1.1](assets/fonts/poiretone-OFL.txt).

## Модели и материалы

Форма головы, шеи, кистей и предплечий получена из частей [базовой сетки MakeHuman](https://raw.githubusercontent.com/makehumancommunity/makehuman/master/makehuman/data/3dobjs/base.obj). В заголовке файла указаны CC0, сентябрь 2020 года, Data Collection AB, Joel Palmius и Jonas Hauquier. Для проекта адаптированы масштаб, швы, цвет вершин и веса костей. Скрипт `tooling/palms.py` использует координаты суставов для хвата и двух поз левой кисти. Тела, одежда, снаряжение и анимации создаются кодом проекта. Исходная сетка целиком в комплект не входит.

Текстуры цвета, нормалей и шероховатости в `assets/surfaces` получены с [Poly Haven](https://polyhaven.com/license) по лицензии [CC0 1.0](https://creativecommons.org/publicdomain/zero/1.0/). Страницы исходных наборов

- [Blue Plaster Weathered](https://polyhaven.com/a/blue_plaster_weathered)
- [Damaged Plaster](https://polyhaven.com/a/damaged_plaster)
- [Dark Brick Wall](https://polyhaven.com/a/dark_brick_wall)
- [Decrepit Wallpaper](https://polyhaven.com/a/decrepit_wallpaper)
- [Denim Fabric 04](https://polyhaven.com/a/denim_fabric_04)
- [Dirty Tiles](https://polyhaven.com/a/dirty_tiles)
- [Fabric Leather 01](https://polyhaven.com/a/fabric_leather_01)
- [Green Metal Rust](https://polyhaven.com/a/green_metal_rust)
- [Herringbone Parquet](https://polyhaven.com/a/herringbone_parquet)
- [Marble Tiles](https://polyhaven.com/a/marble_tiles)
- [Metal Plate 02](https://polyhaven.com/a/metal_plate_02)

Фоны, английские афиши, вымышленные портреты, оформление автомата и экрана загрузки в `assets/art` созданы для проекта с помощью OpenAI Image Generation. Композиция интерфейса и оформление панелей адаптированы по скриншотам, предоставленным автором проекта. Изображения в `assets/places` сняты в игровых сценах Rapture’s Fall. Ранние иллюстрации и часть старых материалов остаются в исходниках. Для вида из окон используются геометрия, анимированные объекты и шейдер воды. Часть поверхностей получена из математических узоров и шума.

## Звук

Для S2.2 в OpenAI Sound созданы оригинальный вальс механического пианино (`assets/score/lyre.ogg`), щелчок курка и звук подачи патрона (`assets/sound/hammer.ogg` и `assets/sound/shell.ogg`). Моменты нажатия клавиш подобраны по записи вальса. Для хвата и подачи патрона в `assets/people/support.res` использована та же сетка кисти MakeHuman CC0, что и у бойца. Скрипты `tooling/palms.py` и `tooling/palms.gd` воспроизводят обе позы.

Эффекты в `assets/audio` синтезированы специально для проекта. Для `assets/sound` с помощью OpenAI Sound созданы шумы записей, скрип корпуса, сирена, течи, звуки замков и механизмов, ход спасательного автомата, гул буксира и сигналы появления противников. Для `assets/score` в OpenAI Sound созданы две оригинальные инструментальные композиции и шумовая сцена порта. Материалы подготовлены в Ogg Vorbis. Голоса в шуме порта служат фоном. Для версии 0.4.0 добавлены звонок, свисток и кашель в трубке. Для дневников Нины Холл в `assets/nina` создан один вымышленный русскоязычный голос в OpenAI Sound. Восемь записей обработаны фильтрами и смешаны с шумами магнитофона. Остальные диалоги представлены текстом.

Для 0.4.0-S1 тем же вымышленным голосом Нины Холл озвучены шесть сообщений типографии и четыре реплики истории миссис Дин. Записи в assets/nina имеют имена wire0–wire5 и finch0–finch3. Для граммофона подготовлен зацикленный звук канарейки с шумом пластинки. Исходные звуки созданы с помощью OpenAI Sound. Сцены больницы и зимнего сада, флаконы аптеки, детали скафандров, экипировка и движения собраны средствами Godot.

Скриншоты пользователя использованы как визуальные ориентиры. Модели, текстуры, интерфейсы и звуковые файлы из оригинальных игр не извлекались.

В 0.4.0-S2 добавлены девять оригинальных эффектов OpenAI Sound. В папке `assets/sound` файлы `rasp`, `shriek`, `clank`, `whine`, `sputter` используются для противников, а `hullcreak`, `porcelain`, `station` и `valve` для окружения. Записи подготовлены для пространственного микширования в Godot, сохранены в моно Ogg Vorbis, 44,1 кГц. Новые детали формы, маски, щита, снаряжения и механизмов собраны в проекте.
