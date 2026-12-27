# resides in root like ~/.make/vast.mk

REMOTE ?= vast-train
PROJECT_NAME ?= $(notdir $(CURDIR))
REMOTE_DIR ?= ~/workspace/$(PROJECT_NAME)
# TRAIN_CMD ?= python -m src.train --config configs/train.yaml

EXTRA_EXCLUDES ?=

EXCLUDES = --exclude '.git' \
           --exclude '.venv' \
           --exclude '__pycache__' \
           --exclude '.env' \
           --exclude 'outputs' \
           --exclude 'data' \
           $(EXTRA_EXCLUDES)

.PHONY: upload download checkpoints connect train

upload::
	rsync -azP $(EXCLUDES) ./ $(REMOTE):$(REMOTE_DIR)

setup::
	ssh $(REMOTE) "mkdir -p $(PROJECT)/outputs/{logs,checkpoints,metrics,reports,plots}"
	ssh $(REMOTE) "apt-get update && apt-get install -y rsync tmux python3-venv"
	ssh $(REMOTE) "python3 -m venv --system-site-packages $(VENV)"
	$(MAKE) upload
	ssh $(REMOTE) "cd $(PROJECT) && $(PYTHON) -m pip install -r requirements.txt"

download::
	mkdir -p vast_outputs
	rsync -azP --exclude 'checkpoints' $(REMOTE):$(REMOTE_DIR)/outputs/ outputs/

checkpoints::
	mkdir -p outputs/checkpoints
	rsync -avhP $(REMOTE):$(REMOTE_DIR)/outputs/checkpoints/ outputs/checkpoints/

connect::
	ssh $(REMOTE)

