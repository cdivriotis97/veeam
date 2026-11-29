export ANSIBLE_CONFIG := $(CURDIR)/ansible/ansible.cfg

PLAYBOOK_DIR := ansible/playbooks
ANSIBLE      := ansible-playbook

JOB   ?=
FULL  ?= false
WAIT  ?= true
LIMIT ?= 20

.PHONY: help deps server-info list-jobs start-job stop-job enable-job disable-job list-sessions list-repositories check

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
	@echo "  check                        Syntax-check all playbooks"
	@echo ""
	@echo "Credentials: export VEEAM_USERNAME and VEEAM_PASSWORD first."

deps:
	ansible-galaxy collection install -r requirements.yaml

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

check:
	@for p in $(PLAYBOOK_DIR)/*.yaml; do $(ANSIBLE) --syntax-check $$p || exit 1; done
