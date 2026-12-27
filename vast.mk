# resides in root like ~/.make/vast.mk

REMOTE ?= vast-train
PROJECT_NAME ?= $(notdir $(CURDIR))
REMOTE_DIR ?= ~/workspace/$(PROJECT_NAME)
TRAIN_CMD ?= python -m src.train --config configs/train.yaml

EXTRA_EXCLUDES ?=

EXCLUDES = --exclude '.git' \
           --exclude '.venv' \
           --exclude '__pycache__' \
           --exclude '.env' \
           --exclude 'outputs' \
           --exclude 'data' \
           $(EXTRA_EXCLUDES)

.PHONY: upload download checkpoints connect train

upload:
	rsync -azP $(EXCLUDES) ./ $(REMOTE):$(REMOTE_DIR)

download:
	mkdir -p outputs
	rsync -azP --exclude 'checkpoints' $(REMOTE):$(REMOTE_DIR)/outputs/ outputs/

checkpoints:
	mkdir -p outputs/checkpoints
	rsync -avhP $(REMOTE):$(REMOTE_DIR)/outputs/checkpoints/ outputs/checkpoints/

connect:
	ssh $(REMOTE)

train: upload
	ssh -t $(REMOTE) "cd $(REMOTE_DIR) && $(TRAIN_CMD)"
