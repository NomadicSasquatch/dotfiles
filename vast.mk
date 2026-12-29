# resides in root like ~/.make/vast.mk

# include this file in the repo's makefile and overwrite these
REMOTE ?= vast-train
# strip full directory path, returns only final component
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

DIFF_FILE ?= .local-vast.diff

define run-training
	ssh $(REMOTE) \
		'tmux has-session -t "=$(1)" 2>/dev/null || \
		tmux new-session -d -s $(1) -c "$(REMOTE_DIR)" \
		"$(2); exec bash"'
endef

# for the train target to run after the run-training call 
define attach-session
	ssh -t $(REMOTE) 'tmux attach-session -t $(1)'
endef

.PHONY: preview push setup pull checkpoints connect teardown preview-verbose

# TODO:Feels like every repo needs to have something like a .rsyncignore file to be loaded into EXTRA_INCLUDES? Maybe there is a better way?

# c flag only checks content diff by checksums, so no timestamp changes etc,
# L means exists only locally, M is modified, V is exists only on the vast instance 
preview:
	@rsync -rcni --delete \
		$(EXCLUDES) \
		./ $(REMOTE):$(REMOTE_DIR)/ \
		| awk ' \
			/^[<>]f\+\+/ {print "L  " substr($$0, 13); next} \
			/^[<>]f/     {print "M  " substr($$0, 13); next} \
			/^\*deleting/ {print "V  " substr($$0, 13)} \
		'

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

teardown:: pull
	ssh $(REMOTE) "printf '\nCheck for running processes {ps aux | grep python} \n\n'"
	ssh $(REMOTE) "cd $(REMOTE_DIR) && rm -rf ~/.cache/huggingface/token ~/.netrc"
	ssh $(REMOTE) "cd $(REMOTE_DIR) && rm -f ~/.ssh/id_*"
	ssh $(REMOTE) "cd $(REMOTE_DIR) && history -c && rm -f ~/.bash_history"

preview-verbose:
	@set -e; \
	TMP_DIR=$$(mktemp -d); \
	trap 'rm -rf "$$TMP_DIR"' EXIT; \
	echo "Preparing local source..."; \
	rsync -rl $(EXCLUDES) \
		--exclude='$(DIFF_FILE)' \
		./ "$$TMP_DIR/local/"; \
	echo "Fetching remote source..."; \
	rsync -rlz $(EXCLUDES) \
		--exclude='$(DIFF_FILE)' \
		$(REMOTE):$(REMOTE_DIR)/ "$$TMP_DIR/vast/"; \
	echo "Generating diff..."; \
	(cd "$$TMP_DIR" && \
		git diff --no-index --no-color --no-prefix \
			vast/ local/) > $(DIFF_FILE) \
		|| [ $$? -eq 1 ]; \
	if [ -s "$(DIFF_FILE)" ]; then \
		echo "Diff saved to $(DIFF_FILE)"; \
	else \
		echo "No differences found."; \
	fi
