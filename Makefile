.PHONY: help up down restart logs shell status password git-init git-status git-commit check-vuln fix-vuln clean

GREEN  := \033[0;32m
YELLOW := \033[0;33m
CYAN   := \033[0;36m
RED    := \033[0;31m
RESET  := \033[0m

help:
	@echo ""
	@echo "$(CYAN)Jenkins Study — команды:$(RESET)"
	@echo ""
	@echo "  $(GREEN)make up$(RESET)              Запустить Jenkins"
	@echo "  $(GREEN)make down$(RESET)            Остановить Jenkins"
	@echo "  $(GREEN)make restart$(RESET)         Перезапустить Jenkins"
	@echo "  $(GREEN)make logs$(RESET)            Логи в реальном времени"
	@echo "  $(GREEN)make status$(RESET)          Статус контейнеров"
	@echo "  $(GREEN)make shell$(RESET)           Войти внутрь контейнера"
	@echo "  $(GREEN)make password$(RESET)        Начальный пароль"
	@echo "  $(GREEN)make git-init$(RESET)        Инициализировать git-репо"
	@echo "  $(GREEN)make git-status$(RESET)      Статус репозитория"
	@echo "  $(GREEN)make git-commit MSG=...$(RESET) Закоммитить изменения"
	@echo "  $(GREEN)make check-vuln$(RESET)      Проверить уязвимость yaml"
	@echo "  $(GREEN)make fix-vuln$(RESET)        Исправить уязвимость"
	@echo "  $(GREEN)make clean$(RESET)           Полный сброс Jenkins"
	@echo ""

up:
	@echo "Запускаем Jenkins..."
	docker compose up -d
	@echo "Jenkins запущен → http://localhost:8080"

down:
	@echo "Останавливаем Jenkins..."
	docker compose down

restart:
	docker compose down
	docker compose up -d
	@echo "Jenkins перезапущен → http://localhost:8080"

logs:
	docker compose logs -f jenkins

status:
	docker compose ps

shell:
	docker compose exec jenkins bash

password:
	@docker compose exec jenkins cat /var/jenkins_home/secrets/initialAdminPassword 2>/dev/null || echo "Пароль не найден — Jenkins уже настроен"

git-init:
	@echo "Инициализируем репозиторий..."
	docker compose exec jenkins bash -c "cd /home/projects/go-security-demo && git config --global user.email test@test.com && git config --global user.name Test && git init && git add . && git commit -m initial"
	@echo "Готово"

git-status:
	@echo "Файлы:"
	@docker compose exec jenkins git -C /home/projects/go-security-demo ls-files 2>/dev/null || echo "Репозиторий не инициализирован. Выполни: make git-init"
	@echo ""
	@echo "Коммиты:"
	@docker compose exec jenkins git -C /home/projects/go-security-demo log --oneline -5 2>/dev/null || echo "Нет коммитов"

git-commit:
	@if [ -z "$(MSG)" ]; then echo "Укажи MSG: make git-commit MSG=описание"; exit 1; fi
	docker compose exec jenkins bash -c "cd /home/projects/go-security-demo && git add . && git commit -m '$(MSG)'"
	@echo "Закоммичено: $(MSG)"

check-vuln:
	@echo "Содержимое go.mod:"
	@docker compose exec jenkins cat /home/projects/go-security-demo/go.mod
	@echo ""
	@docker compose exec jenkins bash -c "grep -q 'yaml.v3 v3.0.1' /home/projects/go-security-demo/go.mod && echo УЯЗВИМОСТЬ: yaml.v3 v3.0.1 найдена. Исправь: make fix-vuln || echo OK: уязвимая версия не найдена"

fix-vuln:
	@echo "Исправляем уязвимость..."
	docker compose exec jenkins bash -c "sed -i 's|gopkg.in/yaml.v3 v3.0.1|gopkg.in/yaml.v3 v3.0.3|g' /home/projects/go-security-demo/go.mod"
	docker compose exec jenkins bash -c "cd /home/projects/go-security-demo && git add go.mod && git commit -m 'fix: upgrade yaml.v3 to v3.0.3'"
	@echo "Исправлено и закоммичено. Запусти pipeline в Jenkins"

clean:
	@echo "ВНИМАНИЕ: удалит все данные Jenkins!"
	@read -p "Введи yes для подтверждения: " c && [ "$$c" = "yes" ] || exit 1
	docker compose down
	rm -rf jenkins_home
	@echo "Данные удалены. Запусти make up для новой установки"
