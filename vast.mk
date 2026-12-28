# resides in root like ~/.make/vast.mk

# include this file in the repo's makefile and overwrite these
REMOTE ?= vast-train
PROJECT_NAME ?= $(notdir $(CURDIR))
REMOTE_DIR ?= /workspace/$(PROJECT_NAME)
# name it as root dir, like mlfs
SESSION ?= 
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

define run-training
	ssh -t $(REMOTE) \
		'tmux new-session -A -s $(1) -c "$(REMOTE_DIR)" \
		"$(2); exec bash"'
endef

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

attach::
teardown:: pull
	ssh $(REMOTE) "printf '\nCheck for running processes {ps aux | grep python} \n\n'"
	ssh $(REMOTE) "cd $(REMOTE_DIR) && rm -rf ~/.cache/huggingface/token ~/.netrc"
	ssh $(REMOTE) "cd $(REMOTE_DIR) && rm -f ~/.ssh/id_*"
	ssh $(REMOTE) "cd $(REMOTE_DIR) && history -c && rm -f ~/.bash_history"
