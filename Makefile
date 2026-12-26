.PHONY: install up down build test verify-gates docs clean

DBT := .venv/bin/dbt
export DBT_PROFILES_DIR := $(CURDIR)

install:
	python3 -m venv .venv
	.venv/bin/pip install --upgrade pip
	.venv/bin/pip install -r requirements.txt

up:
	docker compose up -d --wait

down:
	docker compose down

build:
	$(DBT) build

test:
	$(DBT) test

# Plants known faults in throwaway schemas and checks each one is caught.
verify-gates:
	.venv/bin/python scripts/verify_gates.py

docs:
	$(DBT) docs generate

clean:
	$(DBT) clean
