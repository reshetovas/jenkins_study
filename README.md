# Jenkins Study 🚀

Учебный проект для изучения Jenkins и CI/CD на практике.

Поднимает локальный Jenkins через Docker Compose и демонстрирует работу security-проверок в pipeline — на примере реальной уязвимости в библиотеке `gopkg.in/yaml.v3 v3.0.1` (небезопасная десериализация, DoS).

***

## Структура проекта

```
jenkins_study/
├── docker-compose.yml              # Конфигурация Jenkins
├── Makefile                        # Удобные команды управления
├── README.md                       # Этот файл
├── jenkins_home/                   # Данные Jenkins (создаётся автоматически)
└── projects/
    └── go-security-demo/           # Тестовый Go-проект
        ├── main.go                 # Простое Go-приложение
        ├── go.mod                  # Зависимости (здесь живёт уязвимость)
        ├── go.sum
        └── Jenkinsfile             # Описание pipeline
```

***

## Что можно пощупать

- Запустить Jenkins локально за 2 минуты
- Создать Pipeline-джобу с параметрами (как на реальных проектах)
- Запустить pipeline и увидеть как он **находит уязвимость** в зависимостях (стадия SCA)
- Исправить уязвимость и убедиться что **pipeline стал зелёным**
- Читать и понимать логи Jenkins (Console Output, Stage View)

***

## Требования

Перед началом убедись что установлено:

| Инструмент | Версия | Как проверить |
|------------|--------|---------------|
| Docker Desktop | 24.x+ | `docker --version` |
| Git | любая | `git --version` |
| make | любая | `make --version` |

Docker Desktop должен быть **запущен** (иконка в трее).

***

## Установка и первый запуск

### Шаг 1. Клонируй репозиторий

```bash
git clone <url-репозитория>
cd jenkins_study
```

### Шаг 2. Запусти Jenkins

```bash
make up
```

Что происходит: Docker скачивает образ `jenkins/jenkins:lts` и запускает контейнер. Jenkins стартует внутри — займёт 20-40 секунд.

Открой браузер: **http://localhost:8080**

### Шаг 3. Получи начальный пароль

При первом входе Jenkins покажет форму с полем для пароля. Получи его:

```bash
make password
```

Скопируй пароль из терминала → вставь в браузере → нажми **Continue**.

### Шаг 4. Установи плагины

На экране "Customize Jenkins" нажми **"Install suggested plugins"**.

Подожди 2-3 минуты. Прогресс-бар покажет установку плагинов.

### Шаг 5. Создай пользователя

Заполни форму:
- Username: любой (например `admin`)
- Password: любой (запомни!)
- Full name: любой
- Email: любой

Нажми **"Save and Continue"** → **"Save and Finish"** → **"Start using Jenkins"**.

### Шаг 6. Установи дополнительные плагины

Перейди: **Manage Jenkins → Plugins → Available plugins**

Найди и установи (ставь галочки, потом нажми Install):

| Плагин | Зачем нужен |
|--------|-------------|
| **Pipeline** | Даёт тип "Pipeline" при создании джобы |
| **Pipeline: Stage View** | Stage View — визуальный просмотр стадий |
| **Git** | Подключение Git-репозитория как источника кода |

После установки перезапусти Jenkins:

```bash
make restart
```

***

## Создаём Pipeline-джобу

### Шаг 1. Инициализируй git-репозиторий

Jenkins читает код из git. Инициализируй репозиторий внутри контейнера:

```bash
make git-init
```

Проверь что всё получилось:

```bash
make git-status
```

Должны появиться три файла: `Jenkinsfile`, `go.mod`, `main.go`

### Шаг 2. Создай джобу

1. На главной странице Jenkins нажми **"New Item"** (левое меню)
2. Введи имя: `go-security-pipeline`
3. Выбери тип: **Pipeline**
4. Нажми **OK**

### Шаг 3. Настрой параметры

На странице настроек джобы:

**Секция "General":**
- Поставь галочку **"This project is parameterized"**
- Нажми **"Add Parameter"** → **"String Parameter"**:
    - Name: `REPO_NAME`
    - Default Value: `go-security-demo`
    - Description: `Имя сервиса`

**Секция "Pipeline":**
- Definition: `Pipeline script from SCM`
- SCM: `Git`
- Repository URL: `file:///home/projects/go-security-demo`
- Branch Specifier: `*/master`
- Script Path: `Jenkinsfile` (оставь по умолчанию)

Нажми **"Save"**.

### Шаг 4. Запусти pipeline

На странице джобы нажми **"Build with Parameters"** → **"Build"**.

В разделе **"Build History"** (левый нижний угол) появится запуск `#1`.

Нажми на номер запуска → **"Console Output"** — здесь полный лог выполнения.

***

## Что произойдёт в pipeline

Pipeline выполнит 4 стадии:

### Init

```
=== Init ===
Сервис: go-security-demo
Workspace: /var/jenkins_home/workspace/go-security-pipeline
```

Jenkins клонировал репозиторий во временную рабочую папку и вывел информацию о запуске. ✅

### Build

```
=== Build ===
+ cat go.mod
module jenkins_study
go 1.25.3
require gopkg.in/yaml.v3 v3.0.1 // indirect
Сборка прошла успешно (эмуляция)
```

Jenkins прочитал `go.mod` — видно зависимость `yaml.v3 v3.0.1`. ✅

### SCA (Security Check)

```
=== SCA: проверка зависимостей ===
WARNING: ⚠️  УЯЗВИМОСТЬ: gopkg.in/yaml.v3 v3.0.1 — небезопасная десериализация
```

SCA нашла уязвимую версию и выставила статус `UNSTABLE`. ⚠️

### Semgrep

```
=== Semgrep: статический анализ ===
Semgrep passed
```

Статический анализ кода прошёл без замечаний. ✅

### Итог

```
Finished: UNSTABLE
```

Pipeline завершился со статусом **UNSTABLE** — есть уязвимости, но pipeline дошёл до конца.

| Статус | Значение | Цвет в UI |
|--------|----------|-----------|
| SUCCESS | Всё проверки пройдены | 🟢 Зелёный |
| UNSTABLE | Есть предупреждения, но pipeline завершился | 🟡 Жёлтый |
| FAILURE | Pipeline сломался на одном из шагов | 🔴 Красный |

***

## Исправляем уязвимость

### Что за уязвимость

`gopkg.in/yaml.v3 v3.0.1` — уязвимость в функции `Unmarshal`. При разборе специально сформированного YAML-документа возможен бесконечный рекурсивный вызов, что приводит к отказу в обслуживании (DoS). Исправлено в версии `v3.0.3`.

### Способ 1: автоматически через make

```bash
make fix-vuln
```

Команда сама заменит версию в `go.mod` и создаст коммит.

### Способ 2: вручную

Открой файл `projects/go-security-demo/go.mod` в редакторе и замени:

```
# Было:
require gopkg.in/yaml.v3 v3.0.1

# Стало:
require gopkg.in/yaml.v3 v3.0.3
```

Закоммить изменение:

```bash
make git-commit MSG="fix: upgrade yaml.v3 to v3.0.3 to fix CVE"
```

### Проверяем результат

Снова нажми **"Build with Parameters"** → **"Build"** в Jenkins.

Теперь в Console Output стадия SCA выведет:

```
✅ Уязвимых зависимостей не найдено
```

Итог: `Finished: SUCCESS` ✅

***

## Все команды Makefile

```bash
# ── Jenkins ────────────────────────────────────────────

make up
# Запустить Jenkins в фоне.
# После запуска открой: http://localhost:8080

make down
# Остановить Jenkins.
# Данные (джобы, плагины, настройки) сохраняются в ./jenkins_home

make restart
# Остановить и запустить снова.
# Нужно после изменений в docker-compose.yml (например добавили JAVA_OPTS)

make logs
# Смотреть логи Jenkins в реальном времени.
# Полезно если Jenkins не стартует или ведёт себя странно.
# Выход: Ctrl+C

make status
# Показать статус контейнеров.
# Должно быть: jenkins   Up   0.0.0.0:8080->8080/tcp

make shell
# Зайти внутрь контейнера Jenkins как root.
# Полезно для отладки: посмотреть файлы, запустить команды.
# Выход: exit

make password
# Показать начальный пароль администратора.
# Нужен только при первом входе в Jenkins.
# После создания пользователя файл с паролем становится неактуальным.


# ── Git репозиторий ────────────────────────────────────

make git-init
# Инициализировать git-репозиторий внутри контейнера Jenkins.
# Нужно выполнить один раз перед созданием Pipeline-джобы.
# Создаёт .git, добавляет все файлы и делает первый коммит.

make git-status
# Показать:
#   - список закоммиченных файлов
#   - последние 5 коммитов
#   - незакоммиченные изменения

make git-commit MSG="описание изменений"
# Закоммитить все текущие изменения в репозитории.
# После коммита Jenkins при следующем запуске джобы возьмёт новый код.
#
# Примеры:
#   make git-commit MSG="fix: upgrade yaml.v3 to v3.0.3"
#   make git-commit MSG="feat: add new stage to pipeline"


# ── Уязвимости ─────────────────────────────────────────

make check-vuln
# Проверить наличие уязвимой версии yaml.v3 v3.0.1 в go.mod.
# Выведет содержимое go.mod и скажет есть ли проблема.

make fix-vuln
# Автоматически исправить уязвимость:
#   1. Заменяет yaml.v3 v3.0.1 → v3.0.3 в go.mod
#   2. Коммитит изменение с сообщением "fix: upgrade yaml.v3 to v3.0.3 to fix CVE"
# После этого запусти pipeline в Jenkins — SCA станет зелёным.


# ── Прочее ─────────────────────────────────────────────

make clean
# ОПАСНО! Полностью удалить данные Jenkins.
# Удаляет папку jenkins_home — все плагины, джобы, пользователи, история сборок.
# Спросит подтверждение: нужно ввести 'yes'.
# После этого make up запустит Jenkins как новый — придётся настраивать с нуля.
```

***

## Устранение проблем

**Jenkins не открывается в браузере**

Подожди 30-60 секунд после `make up` — Jenkins стартует не мгновенно. Проверь логи:
```bash
make logs
```
Жди строку: `Jenkins is fully up and running`

***

**Тип "Pipeline" не появляется при создании джобы**

Не установлен плагин. Перейди:
**Manage Jenkins → Plugins → Available plugins** → найди **Pipeline** → установи → `make restart`

***

**SCM: нет опции Git**

Не установлен плагин. Там же найди **Git** → установи → `make restart`

***

**Ошибка: "does not appear to be a git repository"**

Git не инициализирован внутри контейнера:
```bash
make git-init
```

***

**Ошибка: "references a local directory, which may be insecure"**

В `docker-compose.yml` в `JAVA_OPTS` должен быть флаг:
```yaml
environment:
  - JAVA_OPTS=-Duser.timezone=Europe/Moscow -Dhudson.plugins.git.GitSCM.ALLOW_LOCAL_CHECKOUT=true
```
После добавления:
```bash
make restart
```

***

**Pipeline берёт старый код, не видит мои изменения**

Изменения должны быть закоммичены в git. Jenkins читает только то, что есть в коммитах:
```bash
make git-status      # проверь что изменения не закоммичены
make git-commit MSG="описание"  # закоммить
```

***

## Как это соотносится с реальным проектом

| Локально (этот проект) | На работе (Bitbucket + Jenkins) |
|------------------------|----------------------------------|
| `file:///home/projects/go-security-demo` | HTTPS URL репозитория в Bitbucket |
| Запуск вручную кнопкой "Build with Parameters" | Автозапуск через Webhook при `git push` |
| Один контейнер (master выполняет джобы сам) | Master + отдельные агенты-воркеры |
| Плагины устанавливаем вручную | Уже настроено администратором |
| `Jenkinsfile` в локальном git | `Jenkinsfile` в Bitbucket-репозитории сервиса |

Jenkinsfile — одинаковый и там, и тут. Научившись читать его локально, ты читаешь и рабочие pipeline.

***

## Полезные ссылки

- [Документация Jenkins](https://www.jenkins.io/doc/)
- [Pipeline Syntax](https://www.jenkins.io/doc/book/pipeline/syntax/)
- [Jenkinsfile примеры](https://www.jenkins.io/doc/pipeline/examples/)
- [CVE gopkg.in/yaml.v3](https://pkg.go.dev/vuln/GO-2022-0956)