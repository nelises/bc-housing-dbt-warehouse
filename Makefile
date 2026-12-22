.PHONY: install up down build test docs clean

DBT := .venv/bin/dbt
export DBT_PROFILES_DIR := $(CURDIR)

install:
	python3 -m venv .venv
	.venv/bin/pip install --upgrade pip
	.venv/bin/pip install dbt-core dbt-postgres

up:
	docker compose up -d

down:
	docker compose down

build:
	$(DBT) deps || true
	$(DBT) build

test:
	$(DBT) test

docs:
	$(DBT) docs generate

clean:
	$(DBT) clean
