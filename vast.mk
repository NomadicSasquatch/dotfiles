# resides in root like ~/.make/vast.mk

# include this file in the repo's makefile and overwrite these
REMOTE ?= vast-train
PROJECT_NAME ?= $(notdir $(CURDIR))
REMOTE_DIR ?= /workspace/$(PROJECT_NAME)
# TRAIN_CMD ?= python -m src.train --config configs/train.yaml
CHECKPOINT_DIR ?=
REPORTS_DIR ?= 

EXTRA_EXCLUDES ?=

EXCLUDES = --exclude '.git' \
           --exclude '.venv' \
           --exclude '__pycache__' \
           --exclude '.env' \
           --exclude 'outputs' \
           --exclude 'data' \
           $(EXTRA_EXCLUDES)

.PHONY: upload download checkpoints connect train

push::
	ssh $(REMOTE) "printf '%s\n' '$(PROJECT_NAME)'"
	rsync -azvP $(EXCLUDES) ./ $(REMOTE):$(REMOTE_DIR)

setup::
	ssh $(REMOTE) "mkdir -p $(REMOTE_DIR)"
	$(MAKE) push
	ssh $(REMOTE) "mkdir -p $(REMOTE_DIR)/vast_outputs/{logs,checkpoints,metrics,reports,plots}"
	ssh $(REMOTE) "apt-get update && apt-get install"
	ssh $(REMOTE) "cd $(REMOTE_DIR) && uv init && uv sync"

pull::
	mkdir -p vast_outputs
	rsync -azP --exclude 'checkpoints' $(REMOTE):$(REMOTE_DIR)/vast_outputs/ vast_outputs/

checkpoints::
	mkdir -p vast_outputs/checkpoints
	rsync -avhP $(REMOTE):$(REMOTE_DIR)/vast_outputs/checkpoints/ vast_outputs/checkpoints/

connect::
	ssh $(REMOTE)

