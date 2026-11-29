export ANSIBLE_CONFIG := $(CURDIR)/ansible/ansible.cfg

PLAYBOOK_DIR := ansible/playbooks
ANSIBLE      := ansible-playbook

JOB   ?=
FULL  ?= false
WAIT  ?= true
LIMIT ?= 20

# File-level restore
SRC         ?=
DST         ?=
PATHS       ?=
TARGET_PATH ?=
BROWSE_PATH ?= /
BEFORE      ?=
MODE        ?= Keep

comma := ,
quote := "
PATHS_JSON = [$(subst $(comma),$(quote)$(comma)$(quote),$(quote)$(PATHS)$(quote))]

.PHONY: help deps server-info list-jobs start-job stop-job enable-job disable-job list-sessions list-repositories list-restore-points browse-files restore-files check

help:
	@echo "Targets:"
	@echo "  deps                         Install Ansible collections"
	@echo "  server-info                  Check API access, show VBR build"
	@echo "  list-jobs [JOB=filter]       List jobs and their state"
	@echo "  start-job JOB=name [FULL=true] [WAIT=false]"
	@echo "  stop-job JOB=name"
	@echo "  enable-job JOB=name"
	@echo "  disable-job JOB=name"
	@echo "  list-sessions [LIMIT=20]     Show recent sessions"
	@echo "  list-repositories            Show repositories and free space"
	@echo "  list-restore-points SRC=srv [BEFORE=iso-date]"
	@echo "  browse-files SRC=srv BROWSE_PATH=/etc [BEFORE=iso-date]"
	@echo "  restore-files SRC=srv DST=srv PATHS=/a,/b TARGET_PATH=/tmp/restore [MODE=Keep|Overwrite] [BEFORE=iso-date]"
	@echo "  check                        Syntax-check all playbooks"
	@echo ""
	@echo "Credentials: read from Vault, export VAULT_ADDR and VAULT_TOKEN first."

deps:
	ansible-galaxy collection install --no-deps -r requirements.yaml

server-info:
	$(ANSIBLE) $(PLAYBOOK_DIR)/server_info.yaml

list-jobs:
	$(ANSIBLE) $(PLAYBOOK_DIR)/list_jobs.yaml -e '{"veeam_job_name": "$(JOB)"}'

start-job:
	$(ANSIBLE) $(PLAYBOOK_DIR)/start_job.yaml \
		-e '{"veeam_job_name": "$(JOB)", "veeam_active_full": $(FULL), "veeam_wait_for_session": $(WAIT)}'

stop-job:
	$(ANSIBLE) $(PLAYBOOK_DIR)/stop_job.yaml -e '{"veeam_job_name": "$(JOB)"}'

enable-job:
	$(ANSIBLE) $(PLAYBOOK_DIR)/toggle_job.yaml -e '{"veeam_job_name": "$(JOB)", "veeam_job_state": "enabled"}'

disable-job:
	$(ANSIBLE) $(PLAYBOOK_DIR)/toggle_job.yaml -e '{"veeam_job_name": "$(JOB)", "veeam_job_state": "disabled"}'

list-sessions:
	$(ANSIBLE) $(PLAYBOOK_DIR)/list_sessions.yaml -e '{"veeam_session_limit": $(LIMIT)}'

list-repositories:
	$(ANSIBLE) $(PLAYBOOK_DIR)/list_repositories.yaml

list-restore-points:
	$(ANSIBLE) $(PLAYBOOK_DIR)/list_restore_points.yaml \
		-e '{"veeam_source_machine": "$(SRC)", "veeam_restore_before": "$(BEFORE)"}'

browse-files:
	$(ANSIBLE) $(PLAYBOOK_DIR)/browse_files.yaml \
		-e '{"veeam_source_machine": "$(SRC)", "veeam_browse_path": "$(BROWSE_PATH)", "veeam_restore_before": "$(BEFORE)"}'

restore-files:
	$(ANSIBLE) $(PLAYBOOK_DIR)/restore_files.yaml \
		-e '{"veeam_source_machine": "$(SRC)", "veeam_target_machine": "$(DST)", "veeam_source_paths": $(PATHS_JSON), "veeam_target_path": "$(TARGET_PATH)", "veeam_flr_restore_type": "$(MODE)", "veeam_restore_before": "$(BEFORE)"}'

check:
	@for p in $(PLAYBOOK_DIR)/*.yaml; do $(ANSIBLE) --syntax-check $$p || exit 1; done
